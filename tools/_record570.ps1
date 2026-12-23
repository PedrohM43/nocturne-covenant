$ErrorActionPreference='Continue'
$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$FF='C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe'
$env:APPDATA="$p\build\VisualContinuous\perfil_isolado"; $env:LOCALAPPDATA="$p\build\VisualContinuous\perfil_isolado_local"
$vid="$p\build\VisualContinuous\videos"; $sc="$p\build\VisualContinuous\screenshots"; $te="$p\build\VisualContinuous\testes"
foreach($job in @(@('rev570_menu','res://scenes/MainMenu.tscn'),@('rev570_cidade','res://scenes/TownScene.tscn'))){
  $name=$job[0]; $avi="$vid\_raw_$name.avi"; if(Test-Path $avi){Remove-Item $avi -Force}
  & $godot --path $p --resolution 1280x720 --position 0,0 --write-movie $avi --fixed-fps 60 --quit-after 600 $job[1] *> "$te\record_$name.log"
  "RECORD $name exit=$LASTEXITCODE"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$vid\$name.mp4"
    & $FF -y -v error -i $avi -vf "fps=1,scale=480:270,tile=4x3" -frames:v 1 "$sc\_sheet_$name.jpg"
    $probe=& $FF -i "$vid\$name.mp4" 2>&1 | Select-String "Video:"
    "PROBE $name $probe"
    Remove-Item $avi -Force
  }
  "MP4 $name bytes="+(Get-Item "$vid\$name.mp4" -ErrorAction SilentlyContinue).Length
  Select-String -Path "$te\record_$name.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" -ErrorAction SilentlyContinue | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Line)" }
}
