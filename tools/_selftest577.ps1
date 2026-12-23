$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$env:APPDATA="$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA=$env:APPDATA
$te="$p\build\VisualContinuous\testes"
& $godot --path $p --resolution 1280x720 -- "--self-test=$te\selftest577_fonte.json" *> "$te\selftest577_fonte.log"
Write-Output "SELFTEST577 exit=$LASTEXITCODE"
Select-String -Path "$te\selftest577_fonte.log" -Pattern '"all_passed":true' | Select-Object -First 1 | ForEach-Object { Write-Output "FONTE577 all_passed=true" }
Select-String -Path "$te\selftest577_fonte.log" -Pattern 'SCRIPT ERROR|Parse Error|ObjectDB' | Select-Object -First 5 | ForEach-Object { Write-Output "LOGERR $($_.Line)" }
