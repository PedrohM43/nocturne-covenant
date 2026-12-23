$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
$prof = "$p\build\VisualContinuous\testes\profile523\Godot\app_userdata\Nocturne Covenant"
foreach ($f in @("save.json","settings.json")) {
  $j = Get-Content (Join-Path $prof $f) -Raw -Encoding UTF8 | ConvertFrom-Json
  "PROFILE $f city_quality=$($j.city_quality) reduced_motion=$($j.reduced_motion)"
}
$tag = $args[0]
$out = "$sc\rev589_ajuda_${tag}_1280x720.png"
& $Godot --path $p --resolution 1280x720 --position 0,0 --audio-driver Dummy --menu-help "--screenshot=$out" *> "$te\shot589_ajuda_$tag.log"
"SHOT ajuda exit=$LASTEXITCODE ok=" + (Test-Path $out)
$out2 = "$sc\rev589_guia_${tag}_1280x720.png"
& $Godot --path $p --resolution 1280x720 --position 0,0 --audio-driver Dummy --help-qa "--screenshot=battle:$out2" *> "$te\shot589_guia_$tag.log"
"SHOT guia exit=$LASTEXITCODE ok=" + (Test-Path $out2)
Select-String -Path "$te\shot589_*_$tag.log" -Pattern "SCRIPT ERROR|Parse Error" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
