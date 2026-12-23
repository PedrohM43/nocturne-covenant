$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
$tag = $args[0]
foreach ($s in @(@("formacao","town4:","1280x720"),@("formacao960","town4:","960x540"))) {
  $out = "$sc\rev590_$($s[0])_${tag}_$($s[2]).png"
  & $Godot --path $p --resolution $s[2] --position 0,0 --audio-driver Dummy "--screenshot=$($s[1])$out" *> "$te\shot590_$($s[0])_$tag.log"
  "SHOT $($s[0]) exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot590_formacao*_$tag.log" -Pattern "SCRIPT ERROR|Parse Error" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
