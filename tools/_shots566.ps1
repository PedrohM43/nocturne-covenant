$ErrorActionPreference='Continue'
$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$out="$p\build\VisualContinuous\screenshots"; New-Item -ItemType Directory -Force $out | Out-Null
$env:APPDATA="$p\build\VisualContinuous\perfil_isolado"; $env:LOCALAPPDATA="$p\build\VisualContinuous\perfil_isolado_local"
$phase=$args[0]
$shots=@(
 @('town1ultra','town1:','2340x1080',''), @('town2ultra','town2:','2340x1080',''),
 @('town3ultra','town3:','2340x1080',''), @('town4ultra','town4:','2340x1080',''),
 @('citybaixo','town:','1280x720','--city-quality=baixo'),
 @('citymedio','town:','1280x720','--city-quality=medio'),
 @('cityred','town:','1280x720','--reduced-motion'),
 @('act2map','map:','1280x720','--show-act2'),
 @('endturns','battle:','1280x720','--end-turns=2'),
 @('playfirst','battle:','1280x720','--play-first')
)
foreach($s in $shots){
 $name="rev566_$($s[0])_$phase`_$($s[2]).png"; $path="$out\$name"
 $target="$($s[1])$path"
 $extra=@(); if($s[3] -ne ''){ $extra=$s[3].Split(' ') }
 & $godot --path $p --resolution $s[2] --position 0,0 --audio-driver Dummy "--screenshot=$target" @extra 2>&1 | Out-Null
 $ok=Test-Path $path; $bytes=if($ok){(Get-Item $path).Length}else{0}
 Write-Output "$name exit=$LASTEXITCODE ok=$ok bytes=$bytes"
}
