param([string]$Name="combate_592",[string]$Scenario="attacks",[int]$Frames=540,[string]$Squad="rinne,kaelen,sera")
$p="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF="C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$Profile="$p\build\Fase592\profile592"
$env:APPDATA=$Profile; $env:LOCALAPPDATA=$Profile
$Vid="$p\build\Fase592\videos"; $Te="$p\build\Fase592\testes"; $Sc="$p\build\Fase592\depois"
foreach($d in @($Vid,$Te,$Sc)){ New-Item -ItemType Directory -Force $d | Out-Null }
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC (5.92): gravacao de combate 1280x720 real (Movie Maker, sem override FullHD) para build\Fase592\videos, perfil isolado conferido alto/sem reduzido."
Get-ChildItem -Path $Profile -Recurse -Include 'save.json','settings.json','save_qa.json' -File -ErrorAction SilentlyContinue | ForEach-Object {
  $c = Get-Content -Raw $_.FullName
  $q = if ($c -match '"city_quality"\s*:\s*"([^"]+)"') { $Matches[1] } else { '?' }
  $r = if ($c -match '"reduced_motion"\s*:\s*(true|false)') { $Matches[1] } else { '?' }
  "PERFIL_ANTES $($_.Name) quality=$q reduced=$r"
}
$avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
& $Godot --path $p --resolution 1280x720 --write-movie $avi --fixed-fps 60 --quit-after $Frames -- --qa59=$Scenario --squad=$Squad *> "$Te\record_$Name.log"
"RECORD exit=$LASTEXITCODE"
if(Test-Path $avi){
  & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\$Name.mp4"
  & $FF -y -v error -i $avi -vf "fps=2,scale=480:270,tile=4x4" -frames:v 1 "$Sc\sheet_$Name.jpg"
  $probe=& $FF -i "$Vid\$Name.mp4" 2>&1 | Select-String "Video:|Duration"
  $probe | ForEach-Object { "PROBE $($_.Line.Trim())" }
  Remove-Item $avi -Force
}
"MP4_BYTES="+(Get-Item "$Vid\$Name.mp4" -ErrorAction SilentlyContinue).Length
Select-String -Path "$Te\record_$Name.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Line)" }
Get-ChildItem -Path $Profile -Recurse -Include 'save.json','settings.json','save_qa.json' -File -ErrorAction SilentlyContinue | ForEach-Object {
  $c = Get-Content -Raw $_.FullName
  $q = if ($c -match '"city_quality"\s*:\s*"([^"]+)"') { $Matches[1] } else { '?' }
  $r = if ($c -match '"reduced_motion"\s*:\s*(true|false)') { $Matches[1] } else { '?' }
  "PERFIL_DEPOIS $($_.Name) quality=$q reduced=$r"
}
