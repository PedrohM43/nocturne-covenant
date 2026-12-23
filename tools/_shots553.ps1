param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.53 re-auditoria combate/chefe/elite/fogueira/loja/evento/personagem/mapa ($Tag), perfil isolado alto/sem reduzido conferido."
$shots = @(
  @("battle","battle:","1280x720"),@("boss2","boss2:","1280x720"),
  @("elite","elite:","1280x720"),@("camp","camp:","1280x720"),
  @("shop","shop:","1280x720"),@("event","event:","1280x720"),
  @("town1","town1:","1280x720"),@("map","map:","1280x720"),
  @("battle960","battle:","960x540"),@("boss2340","boss:","2340x1080")
)
foreach ($s in $shots) {
  $out = "$sc\rev553_$($s[0])_${Tag}_$($s[2]).png"
  $args = @("--path", $p, "--resolution", $s[2], "--quit-after", "9000", "--", "--screenshot=$($s[1])$out")
  & $Godot @args *> "$te\shot553_$($s[0])_$Tag.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot553_*_$Tag.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
