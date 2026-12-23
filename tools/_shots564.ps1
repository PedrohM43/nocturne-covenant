$ErrorActionPreference='Continue'
$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$out="$p\build\VisualContinuous\screenshots"; New-Item -ItemType Directory -Force $out | Out-Null
$env:APPDATA="$p\build\VisualContinuous\perfil_isolado"; $env:LOCALAPPDATA="$p\build\VisualContinuous\perfil_isolado_local"
$phase=$args[0]
$shots=@(
 @('pile_draw','battle:','1280x720','--open-pile=draw'), @('pile_disc','battle:','1280x720','--open-pile=discard'),
 @('pile960','battle:','960x540','--open-pile=draw'), @('pileultra','battle:','2340x1080','--open-pile=discard'),
 @('guide','battle:','1280x720','--help-qa'), @('guide960','battle:','960x540','--help-qa'), @('guideultra','battle:','2340x1080','--help-qa')
)
foreach($s in $shots){
 $name="rev564_$($s[0])_$phase`_$($s[2]).png"; $path="$out\$name"
 $target="$($s[1])$path"
 & $godot --path $p --resolution $s[2] --position 0,0 --audio-driver Dummy "--screenshot=$target" $s[3] 2>&1 | Out-Null
 $ok=Test-Path $path; $bytes=if($ok){(Get-Item $path).Length}else{0}
 Write-Output "$name exit=$LASTEXITCODE ok=$ok bytes=$bytes"
}
