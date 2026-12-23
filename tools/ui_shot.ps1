# Pipeline de captura + regioes + auditoria numa passada.
# Uso: powershell -File tools/ui_shot.ps1 <nome> [flags extras] [-Alvo act2|boss|boss2|elite|shop|event|summary|town|map]
# O alvo e o prefixo aceito por MainMenu._handle_cli_automation; "battle" e o padrao.
param(
	[string]$Nome = "shot",
	[string]$Extra = "",
	[string]$Alvo = "battle"
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root
$godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
# Nao matar Godot de terceiros: este script encerrava o jogo aberto do usuario.
$shots = Join-Path $root "tools\shots"
if (-not (Test-Path $shots)) { New-Item -ItemType Directory -Path $shots | Out-Null }
$png = Join-Path $root "tools\shots\$Nome.png"
$log = Join-Path $root "tools\shots\$Nome.log"
$err = Join-Path $root "tools\shots\$Nome.err"
if (Test-Path $png) { Remove-Item $png -Force }
$args = @("--path", $root, "--ui-dump", "--qa-profile")
if ($Extra) { $args += $Extra.Split(" ") }
$args += @("--screenshot", "${Alvo}:$png")
$p = Start-Process -FilePath $godot -ArgumentList $args -PassThru -NoNewWindow -RedirectStandardOutput $log -RedirectStandardError $err
$p | Wait-Process -Timeout 90 -ErrorAction SilentlyContinue
if (-not $p.HasExited) { $p.Kill() }
$erros = Select-String -Path $log, $err -Pattern 'SCRIPT ERROR|Parse Error' | Select-Object -First 6
foreach ($e in $erros) { $e.Line.Trim() }
if (-not (Test-Path $png)) { Write-Output "FALHOU: sem png"; exit 1 }
$linha = (Select-String -Path $log -Pattern 'UIDUMP' | Select-Object -First 1).Line
if (-not $linha) { Write-Output "SEM DUMP (tela sem layout de batalha): $png"; exit 0 }
$dump = $linha -replace '^.*UIDUMP ', ''
Set-Content -Path (Join-Path $root "tools\shots\$Nome.dump.txt") -Value $dump -Encoding ASCII
python tools/_ui_dump_to_regions.py (Join-Path $root "tools\shots\$Nome.dump.txt") tools/ui_regions_after.json $png
python tools/ui_audit.py --image $png --regions tools/ui_regions_after.json --source . --label $Nome
