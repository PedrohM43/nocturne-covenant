$ErrorActionPreference='Continue'
$p='C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
$godot='C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe'
$out="$p\build\VisualContinuous\screenshots"; New-Item -ItemType Directory -Force $out | Out-Null
$env:APPDATA="$p\build\VisualContinuous\perfil_isolado"; $env:LOCALAPPDATA="$p\build\VisualContinuous\perfil_isolado_local"
$phase=$args[0]
$shots=@(
 @('menu960','','960x540',''), @('menuultra','','2340x1080',''),
 @('sumultra','summary:','2340x1080',''), @('def960','summary-defeat:','960x540',''),
 @('shop960','shop:','960x540',''), @('campultra','camp:','2340x1080',''),
 @('map960','map:','960x540',''), @('deck960','deck:','960x540','')
)
foreach($s in $shots){
 $name="rev568_$($s[0])_$phase`_$($s[2]).png"; $path="$out\$name"
 $target="$($s[1])$path"
 & $godot --path $p --resolution $s[2] --position 0,0 --audio-driver Dummy "--screenshot=$target" 2>&1 | Out-Null
 $ok=Test-Path $path; $bytes=if($ok){(Get-Item $path).Length}else{0}
 Write-Output "$name exit=$LASTEXITCODE ok=$ok bytes=$bytes"
}
