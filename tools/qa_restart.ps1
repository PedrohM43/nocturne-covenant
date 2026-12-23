# QA de persistencia com reinicio real da engine.
#
# Cada passo roda em um processo novo da Godot com APPDATA redirecionado para
# um perfil descartavel. Entre os passos o driver corrompe/remove arquivos do
# save para provar recuperacao. O save do jogador (APPDATA real) nunca e lido
# nem escrito: o script recusa um perfil fora da pasta temporaria.

param(
	[string]$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe",
	[string]$Project = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path,
	[string]$ProfileDir = "C:\Users\King\AppData\Local\Temp\opencode\nc_qa_profile"
)

$ErrorActionPreference = "Stop"
$utf8 = New-Object System.Text.UTF8Encoding($false)
$realAppData = [Environment]::GetFolderPath("ApplicationData")

if (-not (Test-Path $Godot)) { throw "Godot console ausente: $Godot" }
if (-not (Test-Path (Join-Path $Project "project.godot"))) { throw "Projeto invalido: $Project" }

$profileFull = [IO.Path]::GetFullPath($ProfileDir)
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
if (-not $profileFull.ToLower().StartsWith($tempRoot.ToLower())) {
	throw "Perfil de QA precisa ficar em $tempRoot (recebido: $profileFull)"
}
if ($profileFull.ToLower() -eq [IO.Path]::GetFullPath($realAppData).ToLower()) {
	throw "Perfil de QA nao pode ser o APPDATA real"
}

if (Test-Path $profileFull) { Remove-Item $profileFull -Recurse -Force }
$outDir = Join-Path $profileFull "out"
$logDir = Join-Path $profileFull "logs"
New-Item -ItemType Directory -Path $outDir -Force | Out-Null
New-Item -ItemType Directory -Path $logDir -Force | Out-Null

$userDir = Join-Path $profileFull "Godot\app_userdata\Nocturne Covenant"
$saveDir = Join-Path $userDir "qa"
New-Item -ItemType Directory -Path $saveDir -Force | Out-Null
$save = Join-Path $saveDir "save.json"
$bak = "$save.bak"
$tmp = "$save.tmp"

$env:APPDATA = $profileFull
$env:NC_QA_HOME = $profileFull

$script:results = @()

function Write-Utf8([string]$path, [string]$text) {
	[IO.File]::WriteAllText($path, $text, $utf8)
}

function Run-Step([string]$name) {
	$out = Join-Path $outDir "$name.json"
	$log = Join-Path $logDir "$name.log"
	if (Test-Path $out) { Remove-Item $out -Force }
	$prevEap = $ErrorActionPreference
	# push_warning/push_error da Godot vao para stderr; com Stop o console do
	# PowerShell transformaria um aviso esperado em interrupcao do driver.
	$ErrorActionPreference = "Continue"
	& $Godot --headless --path $Project --qa-step $name --qa-out $out 2>&1 |
		Out-File -FilePath $log -Encoding utf8
	$code = $LASTEXITCODE
	$ErrorActionPreference = $prevEap
	$passed = $false
	$checks = 0
	$fail = ""
	$user = ""
	if (Test-Path $out) {
		try {
			$j = Get-Content $out -Raw | ConvertFrom-Json
			$passed = [bool]$j.all_passed
			$user = [string]$j.user_dir
			$checks = @($j.checks).Count
			$bad = @($j.checks | Where-Object { -not $_.ok } | ForEach-Object { $_.check })
			if ($bad.Count -gt 0) { $fail = ($bad -join ",") }
		} catch {
			$fail = "json de evidencia ilegivel"
		}
	} else {
		$fail = "sem JSON de evidencia"
	}
	$userNorm = $user.Replace("\", "/").ToLower()
	$homeNorm = $profileFull.Replace("\", "/").ToLower()
	if ($user -ne "" -and -not $userNorm.StartsWith($homeNorm)) {
		throw "PERFIL ERRADO no passo ${name}: user:// = $user"
	}
	$script:results += [pscustomobject]@{
		Step = $name
		Exit = $code
		Passed = $passed
		Checks = $checks
		Fail = $fail
		UserDir = $user
	}
	Write-Host ("{0,-18} exit={1} pass={2,-5} checks={3,-3} {4}" -f $name, $code, $passed, $checks, $fail)
}

# --- opcoes nao podem apagar a retomada ------------------------------------
Run-Step "newgame"
Run-Step "run_start"
Run-Step "options_save"
Run-Step "reopen_resume"
Run-Step "reopen_again"

# --- backup, temporario e checkpoint parcial -------------------------------
Run-Step "backup_prepare"
Write-Utf8 $save "{}"
Run-Step "backup_recover"

if (-not (Test-Path $save)) { throw "backup_recover nao devolveu o save principal" }
$valid = Get-Content $save -Raw
Write-Utf8 $tmp $valid
Remove-Item $save -Force
if (Test-Path $bak) { Remove-Item $bak -Force }
Run-Step "backup_tmp"

if (-not (Test-Path $save)) { throw "backup_tmp nao promoveu o temporario" }
$d = Get-Content $save -Raw | ConvertFrom-Json
# Forma aceita pela validacao da campanha, mas impossivel de restaurar como
# expedicao: linha de mapa nao e array e deck sem id/nome.
$d.run.map = @(,@{ id = "x"; type = "combat"; next = @() })
$d.run.deck = @(,@{})
$d.run.node = "x"
$d.run.available = @()
Write-Utf8 $save ($d | ConvertTo-Json -Depth 40)
Run-Step "run_partial"

Run-Step "backup_promote_fail"

# --- evento no Ato 2 -------------------------------------------------------
Run-Step "events"
Run-Step "events_verify"
Run-Step "pending_verify"

# --- recompensa Elite interrompida antes da escolha ------------------------
Run-Step "reward_interrupt"
Run-Step "reward_verify"
Run-Step "reward_complete"
Run-Step "reward_after"

# --- loja e fogueira -------------------------------------------------------
Run-Step "shop_interrupt"
Run-Step "shop_verify"
Run-Step "shop_after"
Run-Step "campfire_interrupt"
Run-Step "campfire_verify"

# --- chefe do Ato 2 --------------------------------------------------------
Run-Step "boss2_interrupt"
Run-Step "boss2_after"

# --- encerramentos ---------------------------------------------------------
Run-Step "retreat"
Run-Step "retreat_verify"
Run-Step "defeat"
Run-Step "defeat_verify"

# --- previa x execucao -----------------------------------------------------
Run-Step "preview_iron"

$summaryPath = Join-Path $outDir "_summary.json"
$script:results | ConvertTo-Json -Depth 8 | Set-Content -Path $summaryPath -Encoding utf8

$failed = @($script:results | Where-Object { -not $_.Passed -or $_.Exit -ne 0 })
Write-Host ""
Write-Host ("Passos: {0} / falhas: {1}" -f $script:results.Count, $failed.Count)
Write-Host ("Perfil: {0}" -f $profileFull)
Write-Host ("Resumo: {0}" -f $summaryPath)
if ($failed.Count -gt 0) {
	$failed | Format-Table Step, Exit, Passed, Fail -AutoSize | Out-String | Write-Host
	exit 1
}
exit 0
