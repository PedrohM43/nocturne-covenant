param([string]$Only="")
$ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\p1_MUSE_515"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF="C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA="$Copy\build\Muse515\testes\profile515"
$env:LOCALAPPDATA=$env:APPDATA
$Vid="$Copy\build\Muse515\videos"; $Ev="$Copy\build\Muse515\evidencias"; $Te="$Copy\build\Muse515\testes"
foreach($d in @($Vid,"$Ev\antes","$Ev\depois","$Ev\cartas","$Ev\personagens","$Ev\camadas","$Ev\efeitos","$Ev\resolucoes","$Copy\build\Muse515\performance",$Te,"$Copy\build\Muse515\relatorios","$Copy\build\Muse515\Windows","$Copy\build\Muse515\Android")){ New-Item -ItemType Directory -Force $d | Out-Null }
function Record([string]$Name,[string]$Scenario,[string[]]$Extra){
  if($Only -ne "" -and $Only -ne $Name){ return }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--",
    "--qa510=$Scenario",
    "--qa510-out=C:/Users/King/Downloads/p1_MUSE_515/build/Muse515/testes/qa515_$Name.json",
    "--qa510-shots=C:/Users/King/Downloads/p1_MUSE_515/build/Muse515/evidencias/cartas",
    "--qa-res=1280x720") + $Extra
  & $Godot @args *> "$Te\qa515_$Name.log"
  $exit=$LASTEXITCODE; $mp4="$Vid\$Name.mp4"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k $mp4
    & $FF -y -v error -i $avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\cartas\_sheet_$Name.jpg"
    Remove-Item $avi -Force
  }
  $sz=if(Test-Path $mp4){(Get-Item $mp4).Length}else{0}
  Write-Output "DONE $Name exit=$exit mp4_bytes=$sz"
  Select-String -Path "$Te\qa515_$Name.log" -Pattern "QA510 RESULT" | ForEach-Object { $_.Line }
  Select-String -Path "$Te\qa515_$Name.log" -Pattern "SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR" | ForEach-Object { "LOGERR $($_.Line)" }
}
$Squad=@("--squad=rinne,kaelen,sera")
Record "02_sera_living_card" "closeup_sera" $Squad
Record "03_rinne_living_card" "closeup_rinne" $Squad
Record "04_kaelen_living_card" "closeup_kaelen" $Squad
Record "05_vex_living_card" "closeup_vex" @("--squad=vex,kaelen,sera")
Record "06_quatro_cartas_cursor_parado" "still512" $Squad
Record "07_iluminacao_dinamica" "light515" $Squad
Record "08_profundidade_parallax" "parallax515" $Squad
Record "09_compra_hover_arraste" "physics512" $Squad
Record "10_ativacao_transferencia_impacto" "activation" $Squad
Record "11_inspecao_detalhada" "inspect512" $Squad
Record "12_sera_animacoes_personagem" "chars_sera" @("--squad=sera,rinne,kaelen")
Record "13_rinne_animacoes_personagem" "chars_rinne" $Squad
Record "14_kaelen_animacoes_personagem" "chars_kaelen" $Squad
Record "15_vex_animacoes_personagem" "chars_vex" @("--squad=vex,kaelen,sera")
Record "16_supremas_e_epifanias" "supremas_epi515" $Squad
Record "17_vitoria_e_derrota" "victory_defeat515" $Squad
Record "19_movimento_reduzido" "reduced512" ($Squad + "--reduced-motion")
if($Only -eq "" -or $Only -eq "20_validacao_interacoes"){
  $avi="$Vid\_raw_20.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--quit-after","1500",
    "--script","C:\Users\King\Downloads\p1_MUSE_515\tools\qa515_interact.gd","--","--qa-res=1280x720")
  & $Godot @args *> "$Te\qa515_20_interact.log"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\20_validacao_interacoes.mp4"
    & $FF -y -v error -i $avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\cartas\_sheet_20.jpg"
    Remove-Item $avi -Force
  }
  Select-String -Path "$Te\qa515_20_interact.log" -Pattern "QA515BUG" | ForEach-Object { $_.Line }
  Write-Output "DONE 20_validacao_interacoes"
}
if($Only -eq "" -or $Only -eq "18_combate_completo"){
  $avi="$Vid\_raw_18.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--quit-after","20000",
    "--script","C:\Users\King\Downloads\p1_MUSE_515\tools\qa515_one_battle.gd","--","--qa-res=1280x720")
  & $Godot @args *> "$Te\qa515_18_battle.log"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\18_combate_completo.mp4"
    & $FF -y -v error -i $avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\cartas\_sheet_18.jpg"
    Remove-Item $avi -Force
  }
  Select-String -Path "$Te\qa515_18_battle.log" -Pattern "QA515BATTLE" | ForEach-Object { $_.Line }
  Write-Output "DONE 18_combate_completo"
}
if($Only -eq "" -or $Only -eq "01_comparacao_514_vs_515"){
  $old="C:\Users\King\Downloads\p1_MUSE_514\build\Muse514\videos\05_vex_sombras_multicamadas.mp4"
  $font="C\:/Windows/Fonts/arial.ttf"
  & $FF -y -v error -i $old -i "$Vid\05_vex_living_card.mp4" -filter_complex "[0:v]trim=0:12,setpts=PTS-STARTPTS,scale=640:720:force_original_aspect_ratio=decrease,pad=640:720:(ow-iw)/2:(oh-ih)/2,drawtext=fontfile='$font':text='ANTES 5.14':x=16:y=12:fontsize=30:fontcolor=white:borderw=2[v0];[1:v]trim=0:12,setpts=PTS-STARTPTS,scale=640:720:force_original_aspect_ratio=decrease,pad=640:720:(ow-iw)/2:(oh-ih)/2,drawtext=fontfile='$font':text='DEPOIS 5.15':x=16:y=12:fontsize=30:fontcolor=white:borderw=2[v1];[v0][v1]hstack=inputs=2[v]" -map "[v]" -map 1:a -shortest -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\01_comparacao_514_vs_515.mp4"
  Write-Output "DONE 01_comparacao_514_vs_515"
}
if($Only -eq "" -or $Only -eq "resolucoes"){
  foreach($res in @("960x540","1280x720","1600x900","1920x1080","1080x720")){
    $args=@("--path",$Copy,"--resolution",$res,"--fixed-fps","60","--",
      "--qa510=idle","--qa510-shots=C:/Users/King/Downloads/p1_MUSE_515/build/Muse515/evidencias/resolucoes",
      "--qa-res=$res") + $Squad
    & $Godot @args *> "$Te\qa515_res_$res.log"
    $shot="$Ev\resolucoes\resolucao_hover.png"
    if(Test-Path $shot){ Move-Item $shot "$Ev\resolucoes\hover_$res.png" -Force }
    Write-Output "RES $res done"
  }
  $args=@("--path",$Copy,"--resolution","1280x720","--fixed-fps","60","--",
    "--qa510=all38","--qa510-shots=C:/Users/King/Downloads/p1_MUSE_515/build/Muse515/evidencias/cartas",
    "--qa-res=1280x720") + $Squad
  & $Godot @args *> "$Te\qa515_all38.log"
  Write-Output "ALL38 done"
}
Get-ChildItem $Vid -Filter "*.mp4" | Sort-Object Name | ForEach-Object { "VIDEO $($_.Name) $([math]::Round($_.Length/1MB,2))MB" }
"C_FREE_GB="+[math]::Round((Get-PSDrive C).Free/1GB,2)
