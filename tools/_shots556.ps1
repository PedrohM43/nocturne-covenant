param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.56 re-auditoria eventos/estados de combate e carta ($Tag), perfil isolado alto/sem reduzido conferido."
$shots = @(
  @("evento3","event3:","1280x720","",""),
  @("evento7","event7:","1280x720","",""),
  @("evento11","event11:","1280x720","",""),
  @("hover","battle:","1280x720","","--hover-card=2"),
  @("mao8","battle:","1280x720","--hand8-qa",""),
  @("status","battle:","1280x720","","--enemy-status"),
  @("windup","battle:","1280x720","","--wind-up"),
  @("epifania","battle:","1280x720","--epiphany-qa",""),
  @("hover960","battle:","960x540","","--hover-card=2"),
  @("mao8_2340","battle:","2340x1080","--hand8-qa",""),
  @("evento7_960","event7:","960x540","",""),
  @("evento11_2340","event11:","2340x1080","","")
)
foreach ($s in $shots) {
  $out = "$sc\rev556_$($s[0])_${Tag}_$($s[2]).png"
  $args = @("--path", $p, "--resolution", $s[2], "--quit-after", "9000")
  if ($s[3] -ne "") { $args += $s[3] }
  $args += @("--", "--screenshot=$($s[1])$out")
  if ($s[4] -ne "") { $args += $s[4] }
  & $Godot @args *> "$te\shot556_$($s[0])_$Tag.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot556_*_$Tag.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
