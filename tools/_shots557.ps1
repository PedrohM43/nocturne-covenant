param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.57 re-auditoria abas/extremos/modais ($Tag), perfil isolado alto/sem reduzido conferido."
$shots = @(
  @("town1_960","town1:","960x540",""),
  @("town2_960","town2:","960x540",""),
  @("town3_960","town3:","960x540",""),
  @("town4_960","town4:","960x540",""),
  @("shop2340","shop:","2340x1080",""),
  @("camp960","camp:","960x540",""),
  @("map960","map:","960x540",""),
  @("summary2340","summary:","2340x1080",""),
  @("reward960","battle:","960x540","--show-reward"),
  @("opcoes960","","960x540","--menu-options"),
  @("ajuda2340","","2340x1080","--menu-help"),
  @("guia960","battle:","960x540","--help-qa"),
  @("pilha2340","battle:","2340x1080","--open-pile=draw")
)
foreach ($s in $shots) {
  $out = "$sc\rev557_$($s[0])_${Tag}_$($s[2]).png"
  $args = @("--path", $p, "--resolution", $s[2], "--quit-after", "9000")
  if ($s[3] -ne "") { $args += $s[3] }
  $args += @("--", "--screenshot=$($s[1])$out")
  & $Godot @args *> "$te\shot557_$($s[0])_$Tag.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot557_*_$Tag.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
