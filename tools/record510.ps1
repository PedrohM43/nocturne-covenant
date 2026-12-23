param([string]$Only="")
$ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\p1_MUSE_510"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF="C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA="$Copy\build\Muse510\testes\profile_qa510"
$Vid="$Copy\build\Muse510\videos"; $Ev="$Copy\build\Muse510\evidencias"; $Te="$Copy\build\Muse510\testes"
foreach($d in @($Vid,"$Ev\antes","$Ev\depois","$Ev\pilotos","$Ev\cartas","$Ev\personagens","$Ev\shaders","$Ev\resolucoes","$Copy\build\Muse510\performance","$Copy\build\Muse510\relatorios","$Copy\build\Muse510\Windows","$Copy\build\Muse510\Android")){ New-Item -ItemType Directory -Force $d | Out-Null }
function Record([string]$Name,[string]$Scenario,[string[]]$Extra){
  if($Only -ne "" -and $Only -ne $Name){ return }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--",
    "--qa510=$Scenario",
    "--qa510-out=C:/Users/King/Downloads/p1_MUSE_510/build/Muse510/testes/qa510_$Name.json",
    "--qa510-shots=C:/Users/King/Downloads/p1_MUSE_510/build/Muse510/evidencias/pilotos") + $Extra
  & $Godot @args *> "$Te\qa510_$Name.log"
  $exit=$LASTEXITCODE; $mp4="$Vid\$Name.mp4"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k $mp4
    & $FF -y -v error -i $avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\pilotos\_sheet_$Name.jpg"
    Remove-Item $avi -Force
  }
  $sz=if(Test-Path $mp4){(Get-Item $mp4).Length}else{0}
  Write-Output "DONE $Name exit=$exit mp4_bytes=$sz"
  Select-String -Path "$Te\qa510_$Name.log" -Pattern "QA510 RESULT" | ForEach-Object { $_.Line }
  Select-String -Path "$Te\qa510_$Name.log" -Pattern "SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR" | ForEach-Object { "LOGERR $($_.Line)" }
}
$Squad=@("--squad=rinne,kaelen,sera")
Record "05_rinne_carta_viva" "pilot_rinne" $Squad
Record "06_kaelen_carta_viva" "pilot_kaelen" $Squad
Record "07_sera_carta_viva" "pilot_sera" $Squad
Record "08_vex_carta_viva" "pilot_vex" @("--squad=vex,kaelen,sera")
Record "02_compra_de_cartas" "draw" $Squad
Record "03_hover_perspectiva_3D" "hover3d" $Squad
Record "04_arrastar_selecionar_cancelar" "drag" $Squad
Record "09_ativacao_cinematografica" "activation" $Squad
Record "10_descarte_exaustao" "discard_exhaust" $Squad
Record "11_sincronizacao_personagens" "sync" $Squad
Record "12_combate_completo" "combat" $Squad
Record "13_movimento_reduzido" "reduced" ($Squad + "--reduced-motion")
Record "_victory_defeat" "victory_defeat" @("--squad=vex,kaelen,sera")
if($Only -eq ""){
  # 14: derrota com hold + vitoria (qa59 victory na mesma copia) concatenados
  $avi="$Vid\_raw_victory.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--",
    "--qa59=victory","--qa59-out=C:/Users/King/Downloads/p1_MUSE_510/build/Muse510/testes/qa59_victory.json",
    "--qa59-shots=C:/Users/King/Downloads/p1_MUSE_510/build/Muse510/evidencias/personagens") + $Squad
  & $Godot @args *> "$Te\qa59_victory.log"
  if(Test-Path $avi){ & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\_victory.mp4"; Remove-Item $avi -Force }
  & $FF -y -v error -i "$Vid\_victory_defeat.mp4" -i "$Vid\_victory.mp4" -filter_complex "[0:v][0:a][1:v][1:a]concat=n=2:v=1:a=1[v][a]" -map "[v]" -map "[a]" -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\14_correcao_vitoria_derrota.mp4"
  Write-Output "DONE 14_correcao_vitoria_derrota bytes=$((Get-Item "$Vid\14_correcao_vitoria_derrota.mp4" -ErrorAction SilentlyContinue).Length)"
  # 01: comparacao 5.9 (esquerda, video da base) vs 5.10 (direita, combate novo)
  $old="C:\Users\King\Downloads\p1_MUSE_59\build\Muse59\videos\08_cartas.mp4"
  $font="C\:/Windows/Fonts/arial.ttf"
  & $FF -y -v error -i $old -i "$Vid\12_combate_completo.mp4" -filter_complex "[0:v]scale=640:360,drawtext=fontfile='$font':text='ANTES 5.9':x=16:y=12:fontsize=28:fontcolor=white:borderw=2[v0];[1:v]trim=0:9.4,setpts=PTS-STARTPTS,scale=640:360,drawtext=fontfile='$font':text='DEPOIS 5.10/5.11':x=16:y=12:fontsize=28:fontcolor=white:borderw=2[v1];[v0][v1]hstack=inputs=2[v]" -map "[v]" -map 1:a -shortest -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\01_comparacao_59_vs_510.mp4"
  Write-Output "DONE 01_comparacao bytes=$((Get-Item "$Vid\01_comparacao_59_vs_510.mp4" -ErrorAction SilentlyContinue).Length)"
  Remove-Item "$Vid\_victory.mp4","$Vid\_victory_defeat.mp4" -Force -ErrorAction SilentlyContinue
}
Get-ChildItem $Vid -Filter "*.mp4" | Sort-Object Name | ForEach-Object { "VIDEO $($_.Name) $([math]::Round($_.Length/1MB,2))MB" }
"C_FREE_GB="+[math]::Round((Get-PSDrive C).Free/1GB,2)
