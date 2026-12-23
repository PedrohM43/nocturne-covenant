param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.47 re-auditoria eventos/elites/derrota/interiores funcionais ($Tag) 720p, perfil isolado."
$shots = @(
  @("evento1","event1:",""),@("evento5","event5:",""),@("evento9","event9:",""),@("evento13","event13:",""),
  @("elite","elite:",""),@("elite2","elite2:",""),@("derrota","battle:","--defeat-qa"),
  @("int_farol","interior:beacon_tower:",""),@("int_taverna","interior:ash_tavern:",""),
  @("int_forja","interior:memory_forge:",""),@("int_jardim","interior:veil_garden:",""),
  @("int_praca","interior:plaza_bonds:",""),@("int_muralhas","interior:city_walls:","")
)
foreach ($s in $shots) {
  $out = "$sc\rev547_$($s[0])_${Tag}_1280x720.png"
  $args = @("--path", $p, "--resolution", "1280x720", "--quit-after", "9000")
  if ($s[2] -ne "") { $args += $s[2] }
  $args += @("--", "--screenshot=$($s[1])$out")
  & $Godot @args *> "$te\shot547_$($s[0])_$Tag.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot547_*_$Tag.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
