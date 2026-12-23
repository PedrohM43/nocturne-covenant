param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
$shots = @(
 @("baralho","deck:","1280x720"), @("ato2","act2:","1280x720"),
 @("baralho960","deck:","960x540"), @("ato2ultra","act2:","2340x1080")
)
foreach ($s in $shots) {
  $out = "$sc\rev585_$($s[0])_${Tag}_$($s[2]).png"
  & $Godot --path $p --resolution $s[2] --position 0,0 --audio-driver Dummy "--screenshot=$($s[1])$out" *> "$te\shot585_$($s[0])_${Tag}.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot585_*_${Tag}.log" -Pattern "SCRIPT ERROR|Parse Error" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
