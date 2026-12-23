$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: 5.34 presenca de chefe/elite (backlight/halo por tier, poco reduzido no chefe), recaptura chefe+combate e autoteste, perfil isolado."
python "$p\tools\_patch534.py"
foreach ($s in @(@("chefe","boss:"),@("combate","battle:"),@("elite","elite:"))) {
  $out = "$sc\rev534_$($s[0])_depois_1280x720.png"
  & $Godot --path $p --resolution 1280x720 --quit-after 900 -- "--screenshot=$($s[1])$out" *> "$te\shot534_$($s[0]).log"
  "SHOT $($s[0]) exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
& $Godot --headless --path $p --quit-after 200000 -- "--self-test=$te\selftest534.json" *> "$te\selftest534.log"
"SELFTEST exit=$LASTEXITCODE all_passed=" + ((Get-Content "$te\selftest534.json" -Raw | ConvertFrom-Json).all_passed)
Select-String -Path "$te\shot534_*.log","$te\selftest534.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Line)" }
