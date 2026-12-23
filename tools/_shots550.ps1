param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.50 reduzido/qualidade baixa/subpaineis/opcoes ($Tag), perfil isolado."
$shots = @(
  @("cidade_reduzido","town:","--reduced-motion"),
  @("combate_reduzido","battle:","--reduced-motion"),
  @("cidade_baixa","town:","--city-quality=baixo"),
  @("cidade_media","town:","--city-quality=medio"),
  @("potencial","charview:potencial:",""),
  @("cartas","charview:cartas:",""),
  @("opcoes","","--menu-options"),
  @("confirmar","","--menu-confirm")
)
foreach ($s in $shots) {
  $out = "$sc\rev550_$($s[0])_${Tag}_1280x720.png"
  $args = @("--path", $p, "--resolution", "1280x720", "--quit-after", "9000")
  if ($s[2] -ne "") { $args += $s[2] }
  $args += @("--", "--screenshot=$($s[1])$out")
  & $Godot @args *> "$te\shot550_$($s[0])_$Tag.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot550_*_$Tag.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
