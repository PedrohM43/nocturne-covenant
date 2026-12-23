param([string]$Only="")
$ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_MUSE_517"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF="C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA="$Copy\build\Muse517\testes\profile517"
$env:LOCALAPPDATA=$env:APPDATA
$Vid="$Copy\build\Muse517\videos"; $Ev="$Copy\build\Muse517\evidencias"; $Te="$Copy\build\Muse517\testes"
foreach($d in @($Vid,"$Ev\antes","$Ev\depois","$Ev\comparacoes","$Ev\cartas","$Ev\personagens","$Ev\efeitos","$Ev\resolucoes","$Copy\build\Muse517\performance",$Te,"$Copy\build\Muse517\relatorios","$Copy\build\Muse517\Windows","$Copy\build\Muse517\Android","$Copy\build\Muse517\manifest")){ New-Item -ItemType Directory -Force $d | Out-Null }
function Record([string]$Name,[string]$Family,[string]$Scenario,[string[]]$Extra){
  if($Only -ne "" -and $Only -ne $Name){ return }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--",
    "--$Family=$Scenario",
    "--qa510-out=C:/Users/King/Downloads/Nocturne Covenant/01 Atual/p1_MUSE_517/build/Muse517/testes/qa517_$Name.json",
    "--qa510-shots=C:/Users/King/Downloads/Nocturne Covenant/01 Atual/p1_MUSE_517/build/Muse517/evidencias/cartas",
    "--qa59-shots=C:/Users/King/Downloads/Nocturne Covenant/01 Atual/p1_MUSE_517/build/Muse517/evidencias/cartas",
    "--qa-res=1280x720") + $Extra
  & $Godot @args *> "$Te\qa517_$Name.log"
  $exit=$LASTEXITCODE; $mp4="$Vid\$Name.mp4"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k $mp4
    & $FF -y -v error -i $avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\cartas\_sheet_$Name.jpg"
    Remove-Item $avi -Force
  }
  $sz=if(Test-Path $mp4){(Get-Item $mp4).Length}else{0}
  Write-Output "DONE $Name exit=$exit mp4_bytes=$sz"
  Select-String -Path "$Te\qa517_$Name.log" -Pattern "SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR" | ForEach-Object { "LOGERR $($_.Line)" }
}
$Squad=@("--squad=rinne,kaelen,sera")
Record "02_correcao_personagens" "qa59" "chars_kaelen" $Squad
Record "03_sera_living_card" "qa510" "closeup_sera" $Squad
Record "04_rinne_living_card" "qa510" "closeup_rinne" $Squad
Record "05_kaelen_living_card" "qa510" "closeup_kaelen" $Squad
Record "06_vex_living_card" "qa510" "closeup_vex" @("--squad=vex,kaelen,sera")
Record "07_cartas_classe_b_sera" "qa59" "classb_sera" $Squad
Record "08_cartas_classe_b_rinne" "qa59" "classb_rinne" $Squad
Record "09_cartas_classe_b_kaelen" "qa59" "classb_kaelen" $Squad
Record "10_cartas_classe_b_vex" "qa59" "classb_vex" @("--squad=vex,kaelen,sera")
Record "11_cartas_sinergia" "qa59" "synergy517" $Squad
Record "12_quadro_geral_15_cartas" "qa59" "board15" $Squad
Record "13_compra_e_organizacao" "qa510" "draw" $Squad
Record "14_hover_e_arraste" "qa510" "physics512" $Squad
Record "15_inspecao_ampliada" "qa510" "inspect512" $Squad
Record "16_ativacao_e_transferencia" "qa510" "activation" $Squad
Record "17_sera_personagem" "qa59" "chars_sera" @("--squad=sera,rinne,kaelen")
Record "18_rinne_personagem" "qa59" "chars_rinne" $Squad
Record "19_kaelen_personagem" "qa59" "chars_kaelen" $Squad
Record "20_vex_personagem" "qa59" "chars_vex" @("--squad=vex,kaelen,sera")
Record "21_idle_personagens" "qa59" "idle517" $Squad
Record "22_reacoes_e_recuperacao" "qa59" "reactions" $Squad
Record "23_supremas" "qa59" "supremas_epi515" $Squad
Record "24_inimigos" "qa59" "attacks" $Squad
Record "25_efeitos_ambientais" "qa59" "ambient517" $Squad
Record "27_combate_prolongado" "qa59" "combat" $Squad
Record "28_vitoria_derrota" "qa59" "victory_defeat515" $Squad
Record "29_movimento_reduzido" "qa510" "reduced512" ($Squad + "--reduced-motion")
foreach($pair in @(@("26_combate_completo","qa515_one_battle.gd"),@("30_demonstracao_final","qa515_one_battle.gd"))){
  $Name=$pair[0]; if($Only -ne "" -and $Only -ne $Name){ continue }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--quit-after","20000",
    "--script","$Copy\tools\$($pair[1])","--","--qa-res=1280x720")
  & $Godot @args *> "$Te\qa517_$Name.log"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\$Name.mp4"
    & $FF -y -v error -i $avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\cartas\_sheet_$Name.jpg"
    Remove-Item $avi -Force
  }
  Select-String -Path "$Te\qa517_$Name.log" -Pattern "QA515BATTLE" | ForEach-Object { $_.Line }
  Write-Output "DONE $Name"
}
if($Only -eq "" -or $Only -eq "01_comparacao_515_vs_517"){
  $old="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_MUSE_515\build\Muse515\videos\05_vex_living_card.mp4"
  $font="C\:/Windows/Fonts/arial.ttf"
  & $FF -y -v error -i $old -i "$Vid\06_vex_living_card.mp4" -filter_complex "[0:v]trim=0:12,setpts=PTS-STARTPTS,scale=640:720:force_original_aspect_ratio=decrease,pad=640:720:(ow-iw)/2:(oh-ih)/2,drawtext=fontfile='$font':text='ANTES 5.15':x=16:y=12:fontsize=30:fontcolor=white:borderw=2[v0];[1:v]trim=0:12,setpts=PTS-STARTPTS,scale=640:720:force_original_aspect_ratio=decrease,pad=640:720:(ow-iw)/2:(oh-ih)/2,drawtext=fontfile='$font':text='DEPOIS 5.17':x=16:y=12:fontsize=30:fontcolor=white:borderw=2[v1];[v0][v1]hstack=inputs=2[v]" -map "[v]" -map 1:a -shortest -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\01_comparacao_515_vs_517.mp4"
  Write-Output "DONE 01_comparacao_515_vs_517"
}
