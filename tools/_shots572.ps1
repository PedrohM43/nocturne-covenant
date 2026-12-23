$ErrorActionPreference='Continue'
$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$out="$p\build\VisualContinuous\screenshots"; New-Item -ItemType Directory -Force $out | Out-Null
$env:APPDATA="$p\build\VisualContinuous\perfil_isolado"; $env:LOCALAPPDATA="$p\build\VisualContinuous\perfil_isolado_local"
$phase=$args[0]
$shots=@(
 @('epi960','battle:','960x540','--epiphany-qa'), @('epiultra','battle:','2340x1080','--epiphany-qa'),
 @('cut960','battle:','960x540','--cutin'), @('cutultra','battle:','2340x1080','--cutin'),
 @('hov960','battle:','960x540','--hover-card=0'), @('hovultra','battle:','2340x1080','--hover-card=0'),
 @('hand960','battle:','960x540','--hand8-qa'), @('handultra','battle:','2340x1080','--hand8-qa')
)
foreach($s in $shots){
 $name="rev572_$($s[0])_$phase`_$($s[2]).png"; $path="$out\$name"
 $target="$($s[1])$path"
 $extra=@(); if($s[3] -ne ''){ $extra=$s[3].Split(' ') }
 & $godot --path $p --resolution $s[2] --position 0,0 --audio-driver Dummy "--screenshot=$target" @extra 2>&1 | Out-Null
 $ok=Test-Path $path; $bytes=if($ok){(Get-Item $path).Length}else{0}
 Write-Output "$name exit=$LASTEXITCODE ok=$ok bytes=$bytes"
}
