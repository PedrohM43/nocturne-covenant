$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF = "C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: teste curto de gravacao 1080p via override.cfg temporario (removido ao fim)."
$ov = "$p\override.cfg"
if (Test-Path $ov) { "OVERRIDE_JA_EXISTE_ABORT"; exit 1 }
[IO.File]::WriteAllText($ov, "[display]`nwindow/size/viewport_width=1920`nwindow/size/viewport_height=1080`n")
try {
  $avi = "$p\build\VisualContinuous\videos\_probe1080.avi"
  & $Godot --path $p --resolution 1920x1080 --write-movie $avi --fixed-fps 60 --quit-after 240 -- --qa59=attacks --squad=rinne,kaelen,sera *> "$p\build\VisualContinuous\testes\probe1080.log"
  "RECORD exit=$LASTEXITCODE"
  if (Test-Path $avi) {
    & $FF -i $avi 2>&1 | Select-String "Video:" | ForEach-Object { "PROBE $($_.Line.Trim())" }
    Remove-Item $avi -Force
  }
} finally {
  Remove-Item $ov -Force -ErrorAction SilentlyContinue
  "OVERRIDE_REMOVIDO=" + (-not (Test-Path $ov))
}
