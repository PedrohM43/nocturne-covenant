$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: autoteste fonte pos-5.83 no perfil isolado."
& $Godot --path $p --resolution 1280x720 -- "--self-test=$te\selftest583_fonte.json" *> "$te\selftest583_fonte.log"
"SELFTEST exit=$LASTEXITCODE"
Select-String -Path "$te\selftest583_fonte.log" -Pattern '"all_passed":true|SCRIPT ERROR|Parse Error' | Select-Object -First 5 | ForEach-Object { $_.Line }
