param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.39 ($Tag) menu/personagens/praca/construir/expedicao em 720p, perfil isolado."
$shots = @(
 @("menu",""), @("personagens","town1:"), @("praca","town2:"), @("construir","town3:"), @("expedicao","town4:")
)
foreach ($s in $shots) {
  $name = $s[0]; $prefix = $s[1]
  $out = "$sc\rev539_${name}_${Tag}_1280x720.png"
  & $Godot --path $p --resolution 1280x720 --quit-after 6000 -- "--screenshot=$prefix$out" *> "$te\shot539_${name}_$Tag.log"
  "SHOT $name $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot539_*_$Tag.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
