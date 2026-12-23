$ErrorActionPreference='Continue'
$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$out="$p\build\VisualContinuous\screenshots"; New-Item -ItemType Directory -Force $out | Out-Null
$env:APPDATA="$p\build\VisualContinuous\perfil_isolado"; $env:LOCALAPPDATA="$p\build\VisualContinuous\perfil_isolado_local"
$phase=$args[0]
$shots=@(
 @('boss960','boss:','960x540'), @('boss2ultra','boss2:','2340x1080'),
 @('elite960','elite:','960x540'), @('elite2ultra','elite2:','2340x1080'),
 @('act2960','act2:','960x540'), @('battleultra','battle:','2340x1080'),
 @('tavern960','interior:ash_tavern:','960x540'), @('cathedralultra','interior:cathedral:','2340x1080'),
 @('townultra','town:','2340x1080'), @('menu960','','960x540'), @('menuultra','','2340x1080')
)
foreach($s in $shots){
 $name="rev559_$($s[0])_$phase`_$($s[2]).png"; $path="$out\$name"
 $target="$($s[1])$path"
 & $godot --path $p --resolution $s[2] --position 0,0 --audio-driver Dummy "--screenshot=$target" 2>&1 | Out-Null
 $ok=Test-Path $path; $bytes=if($ok){(Get-Item $path).Length}else{0}
 Write-Output "$name exit=$LASTEXITCODE ok=$ok bytes=$bytes"
}
