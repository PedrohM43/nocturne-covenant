$ErrorActionPreference='Continue'
$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$out="$p\build\VisualContinuous\screenshots"; New-Item -ItemType Directory -Force $out | Out-Null
$env:APPDATA="$p\build\VisualContinuous\perfil_isolado"; $env:LOCALAPPDATA="$p\build\VisualContinuous\perfil_isolado_local"
$phase=$args[0]
$shots=@(
 @('sumwin','summary:','1280x720'), @('sumdef','summary-defeat:','1280x720'),
 @('sumwin960','summary:','960x540'), @('sumdef960','summary-defeat:','960x540'),
 @('sumwinultra','summary:','2340x1080'), @('sumdefultra','summary-defeat:','2340x1080'),
 @('sumret','summary-retreat:','1280x720'),
 @('defeatashes','battle:','1280x720')
)
foreach($s in $shots){
 $name="rev561_$($s[0])_$phase`_$($s[2]).png"; $path="$out\$name"
 $target="$($s[1])$path"
 $extra=@(); if($s[0] -eq 'defeatashes'){ $extra=@('--defeat-qa') }
 & $godot --path $p --resolution $s[2] --position 0,0 --audio-driver Dummy "--screenshot=$target" @extra 2>&1 | Out-Null
 $ok=Test-Path $path; $bytes=if($ok){(Get-Item $path).Length}else{0}
 Write-Output "$name exit=$LASTEXITCODE ok=$ok bytes=$bytes"
}
