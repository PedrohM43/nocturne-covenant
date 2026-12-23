param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.43 modais menu/personagens/interiores ambientais ($Tag) 720p, perfil isolado."
$shots = @(
  @("menu_opcoes", "--menu-options", ""),
  @("menu_ajuda", "--menu-help", ""),
  @("menu_confirmar", "--menu-confirm", ""),
  @("personagens", "", "town1:")
)
foreach ($d in @("cathedral","order_archive","watcher_room","city_council","infirmary","night_market","forgotten_museum","lower_docks","east_cistern","iron_docks")) {
  $shots += ,@("int_$d", "", "interior:${d}:")
}
foreach ($s in $shots) {
  $out = "$sc\rev543_$($s[0])_${Tag}_1280x720.png"
  $args = @("--path", $p, "--resolution", "1280x720", "--quit-after", "6000")
  if ($s[1] -ne "") { $args += $s[1] }
  $args += @("--", "--screenshot=$($s[2])$out")
  & $Godot @args *> "$te\shot543_$($s[0])_$Tag.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot543_*_$Tag.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
