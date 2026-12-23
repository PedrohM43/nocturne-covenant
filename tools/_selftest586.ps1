$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$te = "$p\build\VisualContinuous\testes"
& $Godot --path $p --resolution 1280x720 -- "--self-test=$te\selftest586_fonte.json" *> "$te\selftest586_fonte.log"
"SELFTEST_FONTE exit=$LASTEXITCODE"
Select-String -Path "$te\selftest586_fonte.log" -Pattern '"all_passed":true' | Select-Object -First 1 | ForEach-Object { "FONTE all_passed=true" }
Select-String -Path "$te\selftest586_fonte.log" -Pattern "SCRIPT ERROR|Parse Error" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Line)" }
