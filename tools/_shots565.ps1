$ErrorActionPreference='Continue'
$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$out="$p\build\VisualContinuous\screenshots"; New-Item -ItemType Directory -Force $out | Out-Null
$env:APPDATA="$p\build\VisualContinuous\perfil_isolado"; $env:LOCALAPPDATA="$p\build\VisualContinuous\perfil_isolado_local"
$phase=$args[0]
$shots=@(
 @('ev2','event2:','1280x720',''), @('ev3','event3:','1280x720',''), @('ev4','event4:','1280x720',''),
 @('ev6','event6:','1280x720',''), @('ev7','event7:','1280x720',''), @('ev8','event8:','1280x720',''),
 @('ev10','event10:','1280x720',''), @('ev11','event11:','1280x720',''), @('ev12','event12:','1280x720',''),
 @('sera','battle:','1280x720','--squad=sera,kaelen,rinne'),
 @('serahover','battle:','1280x720','--squad=sera,kaelen,rinne --hover-card=0'),
 @('cutin','battle:','1280x720','--cutin')
)
foreach($s in $shots){
 $name="rev565_$($s[0])_$phase`_$($s[2]).png"; $path="$out\$name"
 $target="$($s[1])$path"
 $extra=@(); if($s[3] -ne ''){ $extra=$s[3].Split(' ') }
 & $godot --path $p --resolution $s[2] --position 0,0 --audio-driver Dummy "--screenshot=$target" @extra 2>&1 | Out-Null
 $ok=Test-Path $path; $bytes=if($ok){(Get-Item $path).Length}else{0}
 Write-Output "$name exit=$LASTEXITCODE ok=$ok bytes=$bytes"
}
