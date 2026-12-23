$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
foreach ($s in @(@("loja","shop:","1280x720"),@("loja960","shop:","960x540"),@("chefe","boss:","1280x720"))) {
  $out = "$sc\rev586_$($s[0])_depois_$($s[2]).png"
  & $Godot --path $p --resolution $s[2] --position 0,0 --audio-driver Dummy "--screenshot=$($s[1])$out" *> "$te\shot586_$($s[0]).log"
  "SHOT $($s[0]) exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot586_*.log" -Pattern "SCRIPT ERROR|Parse Error" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
