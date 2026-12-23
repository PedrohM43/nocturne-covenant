param([string]$Name="combate_523",[string]$Scenario="attacks",[int]$Frames=540,[string]$Squad="rinne,kaelen,sera",[switch]$FullHD)
$p="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF="C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA="$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA=$env:APPDATA
$Vid="$p\build\VisualContinuous\videos"; $Te="$p\build\VisualContinuous\testes"; $Sc="$p\build\VisualContinuous\screenshots"
foreach($d in @($Vid,$Te,$Sc)){ New-Item -ItemType Directory -Force $d | Out-Null }
$avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
# Grava combate real (cenario QA deterministico). Viewport do projeto e
# 1280x720: --resolution nao muda o Movie Maker. -FullHD usa override.cfg
# temporario (viewport 1920x1080, removido ao fim) = 1080p real via probe.
$ov="$p\override.cfg"; $ovCriado=$false
if($FullHD){
  if(Test-Path $ov){ "OVERRIDE_JA_EXISTE_ABORT"; exit 1 }
  [IO.File]::WriteAllText($ov,"[display]`nwindow/size/viewport_width=1920`nwindow/size/viewport_height=1080`n")
  $ovCriado=$true
}
try{
  & $Godot --path $p --resolution 1920x1080 --write-movie $avi --fixed-fps 60 --quit-after $Frames -- --qa59=$Scenario --squad=$Squad *> "$Te\record_$Name.log"
} finally {
  if($ovCriado){ Remove-Item $ov -Force -ErrorAction SilentlyContinue }
}
"RECORD exit=$LASTEXITCODE"
if(Test-Path $avi){
  & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\$Name.mp4"
  & $FF -y -v error -i $avi -vf "fps=2,scale=480:270,tile=4x4" -frames:v 1 "$Sc\_sheet_$Name.jpg"
  & $FF -v error -i "$Vid\$Name.mp4" -f null - 2>&1 | Out-Null
  $probe=& $FF -i "$Vid\$Name.mp4" 2>&1 | Select-String "Video:"
  "PROBE $probe"
  Remove-Item $avi -Force
}
"MP4_BYTES="+(Get-Item "$Vid\$Name.mp4" -ErrorAction SilentlyContinue).Length
Select-String -Path "$Te\record_$Name.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Line)" }
