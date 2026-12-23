param([string]$Tag = "depois")
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.40 interiores taverna/jardim/praca/forja/farol/muralhas ($Tag) 720p, perfil isolado."
foreach ($d in @("ash_tavern","veil_garden","plaza_bonds","memory_forge","beacon_tower","city_walls")) {
  $out = "$sc\rev540_interior_${d}_${Tag}_1280x720.png"
  & $Godot --path $p --resolution 1280x720 --quit-after 6000 -- "--screenshot=interior:${d}:$out" *> "$te\shot540_$d.log"
  "SHOT $d exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
Select-String -Path "$te\shot540_*.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
