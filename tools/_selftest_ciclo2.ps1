$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: autoteste fonte ciclo 2 (argumento unico) em perfil isolado."
$out = "$p\build\VisualContinuous\testes\selftest_ciclo2.json"
& $Godot --path $p -- "--self-test=$out" *> "$p\build\VisualContinuous\testes\selftest_ciclo2.log"
"SELFTEST_SRC exit=$LASTEXITCODE"
if (Test-Path $out) { $j = Get-Content $out -Raw | ConvertFrom-Json; "passed=$($j.passed) total=$($j.total) failed=$($j.failed)" }
Select-String -Path "$p\build\VisualContinuous\testes\selftest_ciclo2.log" -Pattern "SCRIPT ERROR|Parse Error" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Line)" }
