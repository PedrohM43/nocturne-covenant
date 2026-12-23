$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF = "C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$ov = "$p\override.cfg"
if (Test-Path $ov) { "OVERRIDE_JA_EXISTE_ABORT"; exit 1 }
[IO.File]::WriteAllText($ov, "[display]`nwindow/stretch/aspect=`"keep`"`n")
try {
  $avi = "$p\build\VisualContinuous\videos\_probe_keep.avi"
  & $Godot --path $p --resolution 1920x1080 --write-movie $avi --fixed-fps 60 --quit-after 240 -- --qa59=attacks --squad=rinne,kaelen,sera *> "$p\build\VisualContinuous\testes\probe_keep.log"
  "RECORD exit=$LASTEXITCODE"
  if (Test-Path $avi) {
    & $FF -i $avi 2>&1 | Select-String "Video:" | ForEach-Object { "PROBE $($_.Line.Trim())" }
    & $FF -y -v error -i $avi -vf "fps=2,scale=480:270,tile=4x2" -frames:v 1 "$p\build\VisualContinuous\screenshots\_sheet_probe_keep.jpg"
    Remove-Item $avi -Force
  }
} finally { Remove-Item $ov -Force -ErrorAction SilentlyContinue; "OVERRIDE_REMOVIDO=" + (-not (Test-Path $ov)) }
