param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.55 re-auditoria interiores restantes/abas/resumo/ato2 ($Tag), perfil isolado alto/sem reduzido conferido."
$shots = @(
  @("int_catedral","interior:cathedral:","1280x720"),@("int_arquivo","interior:order_archive:","1280x720"),
  @("int_conselho","interior:city_council:","1280x720"),@("int_mercado","interior:night_market:","1280x720"),
  @("int_museu","interior:forgotten_museum:","1280x720"),@("int_enfermaria","interior:infirmary:","1280x720"),
  @("int_cisterna","interior:east_cistern:","1280x720"),@("int_muralhas","interior:city_walls:","1280x720"),
  @("int_ferro","interior:iron_docks:","1280x720"),@("int_vigia","interior:watcher_room:","1280x720"),
  @("town4","town4:","1280x720"),@("act2","act2:","1280x720")
)
foreach ($s in $shots) {
  $out = "$sc\rev555_$($s[0])_${Tag}_$($s[2]).png"
  $args = @("--path", $p, "--resolution", $s[2], "--quit-after", "9000", "--", "--screenshot=$($s[1])$out")
  & $Godot @args *> "$te\shot555_$($s[0])_$Tag.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot555_*_$Tag.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
