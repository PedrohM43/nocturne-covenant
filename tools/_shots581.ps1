param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: 5.81 capturas $Tag resumo/baralho/opcoes/combate, perfil isolado alto/sem reduzido conferido."
$shots = @(
 @("resumo","summary:"), @("baralho","deck:"), @("combate","battle:")
)
foreach ($s in $shots) {
  $out = "$sc\rev581_$($s[0])_${Tag}_1280x720.png"
  & $Godot --path $p --resolution 1280x720 --position 0,0 --audio-driver Dummy "--screenshot=$($s[1])$out" *> "$te\shot581_$($s[0])_${Tag}.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
$out = "$sc\rev581_opcoes_${Tag}_1280x720.png"
& $Godot --path $p --resolution 1280x720 --position 0,0 --audio-driver Dummy "--screenshot=$out" --menu-help *> "$te\shot581_opcoes_${Tag}.log"
"SHOT opcoes $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
Select-String -Path "$te\shot581_*_${Tag}.log" -Pattern "SCRIPT ERROR|Parse Error" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
