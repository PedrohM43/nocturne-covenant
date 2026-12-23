$ErrorActionPreference='Continue'
$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$out="$p\build\VisualContinuous\screenshots"; New-Item -ItemType Directory -Force $out | Out-Null
$env:APPDATA="$p\build\VisualContinuous\perfil_isolado"; $env:LOCALAPPDATA="$p\build\VisualContinuous\perfil_isolado_local"
$phase=$args[0]
$shots=@(
 @('char_kaelen960','charview:kaelen:','960x540'), @('char_sera960','charview:sera:','960x540'),
 @('char_rinne960','charview:rinne:','960x540'), @('char_vex960','charview:vex:','960x540'),
 @('char_seraultra','charview:sera:','2340x1080'), @('char_vexultra','charview:vex:','2340x1080'),
 @('int_forge960','interior:memory_forge:','960x540'), @('int_gardenultra','interior:veil_garden:','2340x1080'),
 @('int_watcher960','interior:watcher_room:','960x540'), @('mapultra','map:','2340x1080')
)
foreach($s in $shots){
 $name="rev560_$($s[0])_$phase`_$($s[2]).png"; $path="$out\$name"
 $target="$($s[1])$path"
 & $godot --path $p --resolution $s[2] --position 0,0 --audio-driver Dummy "--screenshot=$target" 2>&1 | Out-Null
 $ok=Test-Path $path; $bytes=if($ok){(Get-Item $path).Length}else{0}
 Write-Output "$name exit=$LASTEXITCODE ok=$ok bytes=$bytes"
}
