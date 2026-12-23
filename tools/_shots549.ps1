param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.49 re-auditoria dialogos/formacao/pilhas/guia/resolucoes ($Tag), perfil isolado."
$shots = @(
  @("dialogo","charview:dialogo:","1280x720",""),
  @("encontro","charview:encontro:","1280x720",""),
  @("formacao","town4:","1280x720",""),
  @("pilha_draw","battle:","1280x720","--open-pile=draw"),
  @("pilha_discard","battle:","1280x720","--open-pile=discard"),
  @("guia","","1280x720","--menu-help"),
  @("dialogo1600","charview:dialogo:","1600x900",""),
  @("formacao1920","town4:","1920x1080",""),
  @("combate1080x720","battle:","1080x720",""),
  @("cidade1600","town:","1600x900",""),
  @("cidade1080x720","town:","1080x720","")
)
foreach ($s in $shots) {
  $out = "$sc\rev549_$($s[0])_${Tag}_$($s[2]).png"
  $args = @("--path", $p, "--resolution", $s[2], "--quit-after", "9000")
  if ($s[3] -ne "") { $args += $s[3] }
  $args += @("--", "--screenshot=$($s[1])$out")
  & $Godot @args *> "$te\shot549_$($s[0])_$Tag.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot549_*_$Tag.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
