#requires -Version 5.1
<#
PowerShell | tools/idle_chat_ping.ps1 | monitor de ociosidade do chat (skill idle-chat-ping)

Premissa: o app OpenCode guarda URL e senha do servidor local em
%USERPROFILE%\.local\state\opencode\service.json. Este script le esse arquivo a
cada execucao (nao fixa porta nem senha), confirma que a sessao esta ociosa ha
pelo menos $IdleSeconds, sem execucao em andamento, sem permissao/form pendente
e sem mensagem na inbox, e so entao publica uma mensagem synthetic rotulada.
A mensagem e identificada como automatica pelo tipo synthetic + description.
#>
[CmdletBinding()]
param(
    [string]$SessionID = 'ses_d9ab7d146ffe1YIZgcx7EJ2aln',
    [int]$IdleSeconds = 60,
    [string]$StatePath = (Join-Path $env:LOCALAPPDATA 'Temp\opencode\p1-idle-chat-ping-state.json'),
    [string]$LogPath = (Join-Path $env:LOCALAPPDATA 'Temp\opencode\p1-idle-chat-ping.log'),
    [switch]$SelfTest
)

$ErrorActionPreference = 'Stop'

# Texto em base64 para nao depender da codificacao do arquivo no PowerShell 5.1.
$Text = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String(
    'Y29udGludWUgYSBwcm9kdcOnw6NvICwgcXVhbmRvIHRlcm1pbmFyICwgbGlzdGUgb3MgcHJveGltb3MgcGFzc29zICwgY2FzbyBwcmVjaXNlIHVzZSBvIG11c2UgYWkgcGFyYSBhIHByb2R1w6fDo28gZGUgYXNzZXRz'
))
$Description = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String(
    'cGluZyBhdXRvbWF0aWNvIGRlIG9jaW9zaWRhZGUgKGlkbGUtY2hhdC1waW5nKQ=='
))

function Write-RunLog([string]$Message) {
    try {
        if ((Test-Path -LiteralPath $LogPath) -and ((Get-Item -LiteralPath $LogPath).Length -gt 262144)) {
            Remove-Item -LiteralPath $LogPath -Force
        }
        Add-Content -LiteralPath $LogPath -Value ('{0} {1}' -f (Get-Date -Format 'yyyy-MM-ddTHH:mm:ssK'), $Message) -Encoding UTF8
    } catch { }
}

function Stop-Monitor([string]$Reason) {
    Write-RunLog ('skip: ' + $Reason)
    exit 0
}

function Resolve-Service {
    $candidates = @(
        (Join-Path $env:USERPROFILE '.local\state\opencode\service.json'),
        (Join-Path $env:USERPROFILE '.config\opencode\service.json'),
        (Join-Path $env:USERPROFILE '.local\state\opencode\service-prod.json')
    )
    foreach ($path in $candidates) {
        if (-not (Test-Path -LiteralPath $path)) { continue }
        try { $info = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json } catch { continue }
        if (-not $info.url -or -not $info.password) { continue }
        $base = $info.url.TrimEnd('/')
        $headers = @{ Authorization = 'Basic ' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes('opencode:' + $info.password)) }
        try {
            $probe = Invoke-RestMethod -Uri ($base + '/api/session/' + $SessionID) -Headers $headers -TimeoutSec 10
        } catch { continue }
        if ($probe -and $probe.data -and $probe.data.id -eq $SessionID) {
            return @{ Base = $base; Headers = $headers }
        }
    }
    throw 'servidor local com a sessao alvo nao encontrado'
}

try {
    $service = Resolve-Service
    $base = $service.Base
    $headers = $service.Headers
    $now = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()

    if ($SelfTest) {
        $body = @{ text = $Text; description = $Description; resume = $false; delivery = 'queue' } | ConvertTo-Json -Compress
        $response = Invoke-RestMethod -Uri ($base + '/api/session/' + $SessionID + '/synthetic') -Headers $headers -Method Post -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($body)) -TimeoutSec 15
        $items = @((Invoke-RestMethod -Uri ($base + '/api/session/' + $SessionID + '/inbox') -Headers $headers -TimeoutSec 10).data)
        $match = @($items | Where-Object { $_.id -eq $response.data.id })
        if ($match.Count -ne 1) { throw 'selftest: mensagem nao apareceu na inbox' }
        Invoke-RestMethod -Uri ($base + '/api/session/' + $SessionID + '/inbox/' + $response.data.id) -Headers $headers -Method Delete -TimeoutSec 10 | Out-Null
        Write-RunLog 'selftest ok: synthetic criada e cancelada'
        exit 0
    }

    $active = $null
    try { $active = (Invoke-RestMethod -Uri ($base + '/api/session/active') -Headers $headers -TimeoutSec 10).data } catch { }
    if ($active) {
        $entry = $active.PSObject.Properties[$SessionID]
        if ($entry -and $entry.Value -and $entry.Value.type -eq 'running') {
            Stop-Monitor 'sessao em execucao'
        }
    }

    $session = (Invoke-RestMethod -Uri ($base + '/api/session/' + $SessionID) -Headers $headers -TimeoutSec 10).data
    $lastActivity = [int64]$session.time.updated
    if ([int64]$session.time.idle -gt $lastActivity) { $lastActivity = [int64]$session.time.idle }
    if ([int64]$session.time.busy -gt $lastActivity) { $lastActivity = [int64]$session.time.busy }
    $idleMs = $now - $lastActivity
    if ($idleMs -lt ($IdleSeconds * 1000)) {
        Stop-Monitor ('atividade ha {0}s' -f [Math]::Floor($idleMs / 1000))
    }

    $permissions = @((Invoke-RestMethod -Uri ($base + '/api/session/' + $SessionID + '/permission') -Headers $headers -TimeoutSec 10).data)
    if ($permissions.Count -gt 0) { Stop-Monitor 'aguardando resposta de permissao' }

    $location = $session.location.directory
    if ($location) {
        $formUri = $base + '/api/form?location%5Bdirectory%5D=' + [Uri]::EscapeDataString($location)
        try {
            $forms = @((Invoke-RestMethod -Uri $formUri -Headers $headers -TimeoutSec 10).data)
            if ($forms.Count -gt 0) { Stop-Monitor 'aguardando resposta de formulario' }
        } catch { }
    }

    $inbox = @((Invoke-RestMethod -Uri ($base + '/api/session/' + $SessionID + '/inbox') -Headers $headers -TimeoutSec 10).data)
    if ($inbox.Count -gt 0) { Stop-Monitor 'mensagem pendente na inbox' }

    $messages = @((Invoke-RestMethod -Uri ($base + '/api/session/' + $SessionID + '/message?limit=1&order=desc') -Headers $headers -TimeoutSec 10).data)
    if ($messages.Count -gt 0 -and $messages[0].type -eq 'synthetic' -and $messages[0].payload.description -eq $Description) {
        Stop-Monitor 'ping anterior ainda sem resposta'
    }

    if (Test-Path -LiteralPath $StatePath) {
        try {
            $state = Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json
            if ($state.last_ping_ms -and ($now - [int64]$state.last_ping_ms) -lt ($IdleSeconds * 1000)) {
                Stop-Monitor ('ping recente ha {0}s' -f [Math]::Floor(($now - [int64]$state.last_ping_ms) / 1000))
            }
        } catch { }
    }

    $body = @{
        text        = $Text
        description = $Description
        resume      = $true
        delivery    = 'queue'
    } | ConvertTo-Json -Compress
    $payload = [Text.Encoding]::UTF8.GetBytes($body)
    $response = Invoke-RestMethod -Uri ($base + '/api/session/' + $SessionID + '/synthetic') -Headers $headers -Method Post -ContentType 'application/json; charset=utf-8' -Body $payload -TimeoutSec 15

    @{ last_ping_ms = $now; message_id = $response.data.id } | ConvertTo-Json -Compress | Set-Content -LiteralPath $StatePath -Encoding UTF8
    Write-RunLog ('ping enviado: ' + $response.data.id + ' apos ' + [Math]::Floor($idleMs / 1000) + 's ocioso')
    exit 0
} catch {
    Write-RunLog ('erro: ' + $_.Exception.Message)
    exit 1
}
