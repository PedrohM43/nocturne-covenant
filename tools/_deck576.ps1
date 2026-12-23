$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$env:APPDATA="$p\build\VisualContinuous\perfil_isolado"; $env:LOCALAPPDATA="$p\build\VisualContinuous\perfil_isolado_local"
$phase=$args[0]
$path="$p\build\VisualContinuous\screenshots\rev576_baralho_$phase`_1280x720.png"
& $godot --path $p --resolution 1280x720 --position 0,0 --audio-driver Dummy "--screenshot=deck:$path" 2>&1 | Out-Null
Write-Output "deck $phase exit=$LASTEXITCODE ok=$(Test-Path $path) bytes=$((Get-Item $path).Length)"
