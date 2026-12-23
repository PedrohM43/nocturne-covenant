$ErrorActionPreference="Continue"
$b="C:\Users\King\Downloads\Nocturne Covenant"
$p="$b\01 Atual\p1_CITY_522"
$FF="C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$antes="$p\build\City522\evidencias\antes"
$depois="$p\build\City522\evidencias\depois"
$comp="$p\build\City522\evidencias\comparativos"
foreach($d in @($antes,$comp,"$p\build\City522\manifest","$p\build\City522\relatorios")){ New-Item -ItemType Directory -Force $d | Out-Null }
# Antes: evidências da auditoria 5.21.1
Copy-Item "$b\04 Auditorias\City5211_1797477361546\960x540.png" "$antes\antes_960x540.png" -Force -ErrorAction SilentlyContinue
Copy-Item "$b\04 Auditorias\City5211_1797477361546\2340x1080.png" "$antes\antes_2340x1080.png" -Force -ErrorAction SilentlyContinue
Copy-Item "$b\04 Auditorias\City5211_1797477361546\revisao_visual.jpg" "$antes\antes_revisao_visual.jpg" -Force -ErrorAction SilentlyContinue
# Comparativos lado a lado (antes 5.21.1 x depois 5.22 ciclo3)
& $FF -y -v error -i "$antes\antes_960x540.png" -i "$depois\ciclo3_geral_960x540.png" -filter_complex "[0:v]scale=960:540[a];[1:v]scale=960:540[b];[a][b]hstack=inputs=2" "$comp\comparativo_960x540.jpg"
& $FF -y -v error -i "$antes\antes_2340x1080.png" -i "$depois\ciclo3_geral_2340x1080.png" -filter_complex "[0:v]scale=1170:540[a];[1:v]scale=1170:540[b];[a][b]hstack=inputs=2" "$comp\comparativo_2340x1080.jpg"
# Manifesto consumido + hotspots
Copy-Item "$p\assets\city\city_manifest.json" "$p\build\City522\manifest\city_manifest.json" -Force -ErrorAction SilentlyContinue
Copy-Item "$p\assets\city\city_hotspots.json" "$p\build\City522\manifest\city_hotspots.json" -Force -ErrorAction SilentlyContinue
# Relatórios
Copy-Item "$p\docs\CITY522_*.md" "$p\build\City522\relatorios\" -Force -ErrorAction SilentlyContinue
Copy-Item "$p\docs\PROGRESSO_CITY522.md" "$p\build\City522\relatorios\" -Force -ErrorAction SilentlyContinue
"antes="+(Get-ChildItem $antes -File).Count
"depois="+(Get-ChildItem $depois -File).Count
"comparativos="+(Get-ChildItem $comp -File).Count
"relatorios="+(Get-ChildItem "$p\build\City522\relatorios" -File).Count
"videos="+(Get-ChildItem "$p\build\City522\videos" -Filter *.mp4 -ErrorAction SilentlyContinue).Count
Get-ChildItem "$p\build\City522\videos" -Filter *.mp4 -ErrorAction SilentlyContinue | Select-Object Name,Length
"C_FREE_GB="+[math]::Round((Get-PSDrive C).Free/1GB,2)
