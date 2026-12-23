param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
foreach ($res in @("1280x720","960x540")) {
  $out = "$sc\rev579_pilha_${Tag}_$res.png"
  & $Godot --path $p --resolution $res --position 0,0 --audio-driver Dummy "--screenshot=battle:$out" --open-pile=draw *> "$te\shot579_pilha_${Tag}_$res.log"
  "SHOT pilha $Tag $res exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot579_*_$Tag*.log" -Pattern "SCRIPT ERROR|Parse Error" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
