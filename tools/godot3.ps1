# godot3.ps1 — roda o Godot com a janela na tela 3 (DISPLAY3).
# Headless roda direto (sem janela, stdout preservado); com janela, abre e move via Win32.
# Ex.: tools\godot3.ps1 --path . --screenshot "event4:C:\Temp\e4.png"
#      tools\godot3.ps1 --headless --path . --self-test C:\Temp\st.json
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$GodotArgs
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\display3.ps1"

$godot = 'C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
if (-not (Test-Path $godot)) { Write-Error "Godot nao encontrado em $godot"; exit 1 }

if ($GodotArgs -contains '--headless') {
    & $godot @GodotArgs
    exit $LASTEXITCODE
}

$projectDir = (Get-Location).Path
$proc = Start-OnDisplay3 -FilePath $godot -ArgumentList $GodotArgs -WorkingDirectory $projectDir -Wait -Width 1280 -Height 720
exit $proc.ExitCode
