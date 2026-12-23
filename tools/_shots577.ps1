param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Get-ChildItem "$env:APPDATA" -Recurse -Filter "save.json" | ForEach-Object { "SAVE $($_.FullName)"; Get-Content $_.FullName -Raw | Select-String -Pattern "city_quality|reduced_motion" }
Get-ChildItem "$env:APPDATA" -Recurse -Filter "settings.json" | ForEach-Object { "SETTINGS $($_.FullName)"; Get-Content $_.FullName -Raw }
foreach ($res in @("1280x720","960x540","2340x1080")) {
  $out = "$sc\rev577_potencial_${Tag}_$res.png"
  & $Godot --path $p --resolution $res --quit-after 6000 -- "--screenshot=charview:potencial:$out" *> "$te\shot577_potencial_${Tag}_$res.log"
  "SHOT potencial $Tag $res exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
$out = "$sc\rev577_ajuda_${Tag}_1280x720.png"
& $Godot --path $p --resolution 1280x720 --position 0,0 --audio-driver Dummy "--screenshot=$out" --menu-help *> "$te\shot577_ajuda_$Tag.log"
"SHOT ajuda $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
Select-String -Path "$te\shot577_*_$Tag*.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
