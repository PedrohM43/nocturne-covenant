param([string]$Tag = "antes")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.42 loja/evento/fogueira/mapa/combate ($Tag) 720p, perfil isolado."
$shots = @(@("loja","shop:"),@("evento","event1:"),@("fogueira","camp:"),@("mapa","map:"),@("combate","battle:"))
foreach ($s in $shots) {
  $out = "$sc\rev542_$($s[0])_${Tag}_1280x720.png"
  & $Godot --path $p --resolution 1280x720 --quit-after 6000 -- "--screenshot=$($s[1])$out" *> "$te\shot542_$($s[0])_$Tag.log"
  "SHOT $($s[0]) $Tag exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot542_*_$Tag.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
