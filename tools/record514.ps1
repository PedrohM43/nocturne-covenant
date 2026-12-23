param([string]$Only="")
$ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\p1_MUSE_514"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF="C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA="$Copy\build\Muse514\testes\profile514"
$env:LOCALAPPDATA=$env:APPDATA
$Vid="$Copy\build\Muse514\videos"; $Ev="$Copy\build\Muse514\evidencias"; $Te="$Copy\build\Muse514\testes"
foreach($d in @($Vid,"$Ev\antes","$Ev\depois","$Ev\cartas","$Ev\personagens","$Ev\camadas","$Ev\efeitos","$Ev\resolucoes","$Copy\build\Muse514\performance",$Te,"$Copy\build\Muse514\relatorios","$Copy\build\Muse514\Windows","$Copy\build\Muse514\Android")){ New-Item -ItemType Directory -Force $d | Out-Null }
function Record([string]$Name,[string]$Scenario,[string[]]$Extra){
  if($Only -ne "" -and $Only -ne $Name){ return }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--",
    "--qa512=$Scenario",
    "--qa512-out=C:/Users/King/Downloads/p1_MUSE_514/build/Muse514/testes/qa514_$Name.json",
    "--qa512-shots=C:/Users/King/Downloads/p1_MUSE_514/build/Muse514/evidencias/cartas",
    "--qa-res=1280x720") + $Extra
  & $Godot @args *> "$Te\qa514_$Name.log"
  $exit=$LASTEXITCODE; $mp4="$Vid\$Name.mp4"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k $mp4
    & $FF -y -v error -i $avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\cartas\_sheet_$Name.jpg"
    Remove-Item $avi -Force
  }
  $sz=if(Test-Path $mp4){(Get-Item $mp4).Length}else{0}
  Write-Output "DONE $Name exit=$exit mp4_bytes=$sz"
  Select-String -Path "$Te\qa514_$Name.log" -Pattern "QA510 RESULT" | ForEach-Object { $_.Line }
  Select-String -Path "$Te\qa514_$Name.log" -Pattern "SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR" | ForEach-Object { "LOGERR $($_.Line)" }
}
$Squad=@("--squad=rinne,kaelen,sera")
Record "02_sera_chama_multicamadas" "closeup_sera" $Squad
Record "03_rinne_escudo_multicamadas" "closeup_rinne" $Squad
Record "04_kaelen_brasas_multicamadas" "closeup_kaelen" $Squad
Record "05_vex_sombras_multicamadas" "closeup_vex" @("--squad=vex,kaelen,sera")
Record "06_cartas_cursor_parado" "still512" $Squad
Record "07_recomposicao_das_camadas" "layers514" $Squad
Record "08_inspecao_corrigida" "inspect512" $Squad
Record "09_fisica_e_interacao" "physics512" $Squad
Record "10_transferencia_de_energia" "activation" $Squad
Record "11_animacoes_personagens" "chars512" $Squad
Record "12_supremas" "supremas514" $Squad
Record "14_movimento_reduzido" "reduced512" ($Squad + "--reduced-motion")
if($Only -eq "" -or $Only -eq "15_validacao_bugs"){
  $avi="$Vid\_raw_15.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--quit-after","1500",
    "--script","C:\Users\King\Downloads\p1_MUSE_514\tools\qa514_bugs.gd","--","--qa-res=1280x720")
  & $Godot @args *> "$Te\qa514_15_bugs.log"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\15_validacao_bugs.mp4"
    & $FF -y -v error -i $avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\cartas\_sheet_15.jpg"
    Remove-Item $avi -Force
  }
  Select-String -Path "$Te\qa514_15_bugs.log" -Pattern "QA514BUG" | ForEach-Object { $_.Line }
  Write-Output "DONE 15_validacao_bugs"
}
if($Only -eq "" -or $Only -eq "13_combate_completo_real"){
  $avi="$Vid\_raw_13.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--quit-after","20000",
    "--script","C:\Users\King\Downloads\p1_MUSE_514\tools\qa514_one_battle.gd","--","--qa-res=1280x720")
  & $Godot @args *> "$Te\qa514_13_battle.log"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\13_combate_completo_real.mp4"
    & $FF -y -v error -i $avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\cartas\_sheet_13.jpg"
    Remove-Item $avi -Force
  }
  Select-String -Path "$Te\qa514_13_battle.log" -Pattern "QA514BATTLE" | ForEach-Object { $_.Line }
  Write-Output "DONE 13_combate_completo_real"
}
if($Only -eq "" -or $Only -eq "01_comparacao_512_vs_514"){
  $old="C:\Users\King\Downloads\p1_MUSE_512\build\Muse512\videos\02_sera_chama_do_veu_closeup.mp4"
  $font="C\:/Windows/Fonts/arial.ttf"
  & $FF -y -v error -i $old -i "$Vid\02_sera_chama_multicamadas.mp4" -filter_complex "[0:v]trim=0:12,setpts=PTS-STARTPTS,scale=640:720:force_original_aspect_ratio=decrease,pad=640:720:(ow-iw)/2:(oh-ih)/2,drawtext=fontfile='$font':text='ANTES 5.12':x=16:y=12:fontsize=30:fontcolor=white:borderw=2[v0];[1:v]trim=0:12,setpts=PTS-STARTPTS,scale=640:720:force_original_aspect_ratio=decrease,pad=640:720:(ow-iw)/2:(oh-ih)/2,drawtext=fontfile='$font':text='DEPOIS 5.14':x=16:y=12:fontsize=30:fontcolor=white:borderw=2[v1];[v0][v1]hstack=inputs=2[v]" -map "[v]" -map 1:a -shortest -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\01_comparacao_512_vs_514.mp4"
  Write-Output "DONE 01_comparacao_512_vs_514"
}
if($Only -eq "" -or $Only -eq "resolucoes"){
  foreach($res in @("960x540","1280x720","1600x900","1920x1080")){
    $args=@("--path",$Copy,"--resolution",$res,"--fixed-fps","60","--",
      "--qa512=idle","--qa512-shots=C:/Users/King/Downloads/p1_MUSE_514/build/Muse514/evidencias/resolucoes",
      "--qa-res=$res") + $Squad
    & $Godot @args *> "$Te\qa514_res_$res.log"
    $shot="$Ev\resolucoes\resolucao_hover.png"
    if(Test-Path $shot){ Move-Item $shot "$Ev\resolucoes\hover_$res.png" -Force }
    Write-Output "RES $res done"
  }
  $args=@("--path",$Copy,"--resolution","1280x720","--fixed-fps","60","--",
    "--qa512=all38","--qa512-shots=C:/Users/King/Downloads/p1_MUSE_514/build/Muse514/evidencias/cartas",
    "--qa-res=1280x720") + $Squad
  & $Godot @args *> "$Te\qa514_all38.log"
  Write-Output "ALL38 done"
}
Get-ChildItem $Vid -Filter "*.mp4" | Sort-Object Name | ForEach-Object { "VIDEO $($_.Name) $([math]::Round($_.Length/1MB,2))MB" }
"C_FREE_GB="+[math]::Round((Get-PSDrive C).Free/1GB,2)
