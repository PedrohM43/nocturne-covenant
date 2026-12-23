$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: autoteste no EXE exportado (argumento unico), perfil isolado."
$out = "$p\build\VisualContinuous\testes\selftest_exe_ciclo2.json"
& "$p\build\VisualContinuous\Windows\NocturneCovenant.exe" "--self-test=$out" *> "$p\build\VisualContinuous\testes\selftest_exe_ciclo2.log"
"SELFTEST_EXE exit=$LASTEXITCODE json=" + (Test-Path $out)
if (Test-Path $out) { $j = Get-Content $out -Raw | ConvertFrom-Json; "all_passed=$($j.all_passed) steps=$($j.steps.Count)" }
Select-String -Path "$p\build\VisualContinuous\testes\selftest_exe_ciclo2.log" -Pattern "SCRIPT ERROR|Parse Error" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Line)" }
