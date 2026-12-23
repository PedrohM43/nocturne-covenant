# cmd3.ps1 — abre um cmd interativo na tela 3 (DISPLAY3).
# Ex.: tools\cmd3.ps1            -> cmd em C:\Users\King\Downloads\p1
#      tools\cmd3.ps1 -Dir C:\   -> cmd em C:\
param([string]$Dir = (Split-Path -Parent $PSScriptRoot))

. "$PSScriptRoot\display3.ps1"

$proc = Start-Process -FilePath 'cmd.exe' -ArgumentList '/k', "cd /d `"$Dir`"" -WorkingDirectory $Dir -PassThru
$null = Move-WindowToDisplay3 -Process $proc -Width 1000 -Height 640
Write-Output "cmd PID $($proc.Id) aberto na tela 3 em $Dir"
