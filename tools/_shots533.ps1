$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF = "C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: capturas 5.33 de todas as telas (menu/cidade/abas/mapa/combate/chefe/elite/fogueira/loja/evento/resumo/recompensa) em 720p + menu/combate/mapa em 960x540 e 2340x1080, perfil isolado."
$shots = @(
 @("menu",""), @("cidade","town:"), @("aba2","town2:"), @("aba3","town3:"), @("aba4","town4:"),
 @("mapa","map:"), @("combate","battle:"), @("chefe","boss:"), @("elite","elite:"),
 @("fogueira","camp:"), @("loja","shop:"), @("evento","event1:"), @("resumo","summary:")
)
foreach ($s in $shots) {
  $name = $s[0]; $prefix = $s[1]
  $out = "$sc\rev533_${name}_1280x720.png"
  & $Godot --path $p --resolution 1280x720 --quit-after 900 -- "--screenshot=$prefix$out" *> "$te\shot533_$name.log"
  "SHOT $name exit=$LASTEXITCODE ok=" + (Test-Path $out)
}
$out = "$sc\rev533_recompensa_1280x720.png"
& $Godot --path $p --resolution 1280x720 --quit-after 1200 -- "--screenshot=battle:$out" --show-reward *> "$te\shot533_recompensa.log"
"SHOT recompensa exit=$LASTEXITCODE ok=" + (Test-Path $out)
foreach ($res in @("960x540","2340x1080")) {
  foreach ($s in @(@("menu",""),@("combate","battle:"),@("mapa","map:"))) {
    $out = "$sc\rev533_$($s[0])_$res.png"
    & $Godot --path $p --resolution $res --quit-after 900 -- "--screenshot=$($s[1])$out" *> "$te\shot533_$($s[0])_$res.log"
    "SHOT $($s[0]) $res exit=$LASTEXITCODE ok=" + (Test-Path $out)
  }
}
$files = Get-ChildItem "$sc\rev533_*_1280x720.png" | Sort-Object Name
$inputs = @(); $labels = @()
foreach ($f in $files) { $inputs += @("-i", $f.FullName) }
$n = $files.Count; $cols = 4; $rows = [math]::Ceiling($n / $cols)
$fc = ""
for ($i=0; $i -lt $n; $i++) { $fc += "[$i`:v]scale=480:270[s$i];" }
$layout = ""
for ($i=0; $i -lt $n; $i++) { $layout += "$(($i % $cols) * 480)_$([math]::Floor($i / $cols) * 270)|" }
$layout = $layout.TrimEnd("|")
$stackIn = (0..($n-1) | ForEach-Object { "[s$_]" }) -join ""
$fc += "$stackIn`xstack=inputs=$n`:layout=$layout"
& $FF -y -v error @inputs -filter_complex $fc "$sc\_sheet_533_telas.jpg"
"SHEET533=" + (Test-Path "$sc\_sheet_533_telas.jpg") + " n=$n"
$files | ForEach-Object { "FILE " + $_.Name }
Select-String -Path "$te\shot533_*.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 8 | ForEach-Object { "LOGERR $($_.Filename): $($_.Line)" }
