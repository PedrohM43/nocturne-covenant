param([string]$Only="")
$ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_MUSE_518"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF="C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA="$Copy\build\Muse518\testes\profile518"
$env:LOCALAPPDATA=$env:APPDATA
$Vid="$Copy\build\Muse518\videos"; $Ev="$Copy\build\Muse518\evidencias"; $Te="$Copy\build\Muse518\testes"
foreach($d in @($Vid,"$Ev\antes","$Ev\depois","$Ev\comparacoes","$Ev\cartas","$Ev\personagens","$Ev\inimigos","$Ev\ambiente","$Ev\resolucoes","$Copy\build\Muse518\performance",$Te,"$Copy\build\Muse518\relatorios","$Copy\build\Muse518\Windows","$Copy\build\Muse518\Android","$Copy\build\Muse518\manifest")){ New-Item -ItemType Directory -Force $d | Out-Null }
function Record([string]$Name,[string]$Family,[string]$Scenario,[string[]]$Extra){
  if($Only -ne "" -and $Only -ne $Name){ return }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--",
    "--$Family=$Scenario",
    "--qa510-out=C:/Users/King/Downloads/Nocturne Covenant/01 Atual/p1_MUSE_518/build/Muse518/testes/qa518_$Name.json",
    "--qa510-shots=C:/Users/King/Downloads/Nocturne Covenant/01 Atual/p1_MUSE_518/build/Muse518/evidencias/cartas",
    "--qa59-shots=C:/Users/King/Downloads/Nocturne Covenant/01 Atual/p1_MUSE_518/build/Muse518/evidencias/cartas",
    "--qa-res=1280x720") + $Extra
  & $Godot @args *> "$Te\qa518_$Name.log"
  $exit=$LASTEXITCODE; $mp4="$Vid\$Name.mp4"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k $mp4
    & $FF -y -v error -i $avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\cartas\_sheet_$Name.jpg"
    Remove-Item $avi -Force
  }
  $sz=if(Test-Path $mp4){(Get-Item $mp4).Length}else{0}
  Write-Output "DONE $Name exit=$exit mp4_bytes=$sz"
  Select-String -Path "$Te\qa518_$Name.log" -Pattern "SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR" | ForEach-Object { "LOGERR $($_.Line)" }
}
$Squad=@("--squad=rinne,kaelen,sera")
Record "01_comparacao_517_vs_518" "qa510" "closeup_vex" @("--squad=vex,kaelen,sera")
Record "02_interacao_fps_variado" "qa510" "physics512" $Squad
Record "03_sera_living_card" "qa510" "closeup_sera" $Squad
Record "04_rinne_living_card" "qa510" "closeup_rinne" $Squad
Record "05_kaelen_living_card" "qa510" "closeup_kaelen" $Squad
Record "06_vex_living_card" "qa510" "closeup_vex" @("--squad=vex,kaelen,sera")
Record "07_cartas_classe_b" "qa59" "classb_sera" $Squad
Record "08_cartas_classe_c_sera" "qa59" "classc_sera" $Squad
Record "09_cartas_classe_c_rinne" "qa59" "classc_rinne" $Squad
Record "10_cartas_classe_c_kaelen" "qa59" "classc_kaelen" $Squad
Record "11_cartas_classe_c_vex" "qa59" "classc_vex" @("--squad=vex,kaelen,sera")
Record "12_cartas_classe_d" "qa59" "classd518" $Squad
Record "13_cartas_sinergia" "qa59" "synergy517" $Squad
Record "14_galeria_33_cartas" "qa59" "gallery518" $Squad
Record "15_compra_e_organizacao" "qa510" "draw" $Squad
Record "16_hover_arraste_inspecao" "qa510" "inspect512" $Squad
Record "17_ativacao_e_transferencia" "qa510" "activation" $Squad
Record "18_idle_e_expressoes" "qa59" "idle_expr518" $Squad
Record "19_sera_personagem" "qa59" "chars_sera" @("--squad=sera,rinne,kaelen")
Record "20_rinne_personagem" "qa59" "chars_rinne" $Squad
Record "21_kaelen_personagem" "qa59" "chars_kaelen" $Squad
Record "22_vex_personagem" "qa59" "chars_vex" @("--squad=vex,kaelen,sera")
Record "23_suprema_sera" "qa59" "suprema_sera" @("--squad=sera,rinne,kaelen")
Record "24_suprema_rinne" "qa59" "suprema_rinne" $Squad
Record "25_suprema_kaelen" "qa59" "suprema_kaelen" $Squad
Record "26_suprema_vex" "qa59" "suprema_vex" @("--squad=vex,kaelen,sera")
Record "27_inimigos_e_chefes" "qa59" "enemies518" $Squad
Record "28_ambiente_e_transicoes" "qa59" "transitions518" $Squad
Record "29_numeros_e_feedback" "qa59" "attacks" $Squad
Record "30_movimento_reduzido" "qa510" "reduced512" ($Squad + "--reduced-motion")
Record "31_combate_prolongado" "qa59" "combat" $Squad
foreach($pair in @(@("32_combate_completo","qa515_one_battle.gd"),@("33_demonstracao_final","qa515_one_battle.gd"))){
  $Name=$pair[0]; if($Only -ne "" -and $Only -ne $Name){ continue }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--quit-after","20000",
    "--script","$Copy\tools\$($pair[1])","--","--qa-res=1280x720")
  & $Godot @args *> "$Te\qa518_$Name.log"
  if(Test-Path $avi){
    & $FF -y -v error -i $avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\$Name.mp4"
    & $FF -y -v error -i $avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\cartas\_sheet_$Name.jpg"
    Remove-Item $avi -Force
  }
  Select-String -Path "$Te\qa518_$Name.log" -Pattern "QA515BATTLE" | ForEach-Object { $_.Line }
  Write-Output "DONE $Name"
}
