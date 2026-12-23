param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.52 re-auditoria praca/construir/menu/interiores/resumo ($Tag), perfil isolado alto/sem reduzido."
$shots = @(
  @("praca","town2:","1280x720"),@("construir","town3:","1280x720"),
  @("menu","","1280x720"),@("resumo","summary:","1280x720"),
  @("praca960","town2:","960x540"),@("construir2340","town3:","2340x1080"),
  @("int_taverna960","interior:ash_tavern:","960x540"),
  @("int_forja2340","interior:memory_forge:","2340x1080")
)
foreach ($s in $shots) {
  $out = "$sc\rev552_$($s[0])_${Tag}_$($s[2]).png"
  $args = @("--path", $p, "--resolution", $s[2], "--quit-after", "9000", "--", "--screenshot=$($s[1])$out")
  & $Godot @args *> "$te\shot552_$($s[0])_$Tag.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot552_*_$Tag.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
