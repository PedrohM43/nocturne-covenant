$ErrorActionPreference='Continue'
$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$out="$p\build\VisualContinuous\screenshots"; New-Item -ItemType Directory -Force $out | Out-Null
$env:APPDATA="$p\build\VisualContinuous\perfil_isolado"; $env:LOCALAPPDATA="$p\build\VisualContinuous\perfil_isolado_local"
$phase=$args[0]
foreach($res in @('1280x720','960x540','2340x1080')){
 $name="rev574_opcoes_$phase`_$res.png"; $path="$out\$name"
 & $godot --path $p --resolution $res --position 0,0 --audio-driver Dummy "--screenshot=$path" --menu-options 2>&1 | Out-Null
 $ok=Test-Path $path; $bytes=if($ok){(Get-Item $path).Length}else{0}
 Write-Output "$name exit=$LASTEXITCODE ok=$ok bytes=$bytes"
}
