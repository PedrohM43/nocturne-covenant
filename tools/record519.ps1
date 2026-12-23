param([string]$Only="")
$ProgressPreference="SilentlyContinue"
$ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_MUSE_519"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF="C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA="$Copy\build\Muse519\testes\profile519"
$env:LOCALAPPDATA=$env:APPDATA
$Vid="$Copy\build\Muse519\videos"; $Ev="$Copy\build\Muse519\evidencias"; $Te="$Copy\build\Muse519\testes"
foreach($d in @($Vid,"$Ev\antes","$Ev\depois","$Ev\comparacoes","$Ev\cartas","$Ev\personagens","$Ev\inimigos","$Ev\interface","$Ev\resolucoes","$Copy\build\Muse519\performance",$Te,"$Copy\build\Muse519\relatorios","$Copy\build\Muse519\Windows","$Copy\build\Muse519\Android","$Copy\build\Muse519\manifest")){ New-Item -ItemType Directory -Force $d | Out-Null }
function Finish([string]$Name,[string]$Avi){
  $mp4="$Vid\$Name.mp4"
  if(Test-Path $Avi){
    & $FF -y -v error -i $Avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k $mp4
    & $FF -y -v error -i $Avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\cartas\_sheet_$Name.jpg"
    Remove-Item $Avi -Force
  }
  $sz=if(Test-Path $mp4){(Get-Item $mp4).Length}else{0}
  Write-Output "DONE $Name mp4_bytes=$sz"
  Select-String -Path "$Te\qa519_$Name.log" -Pattern "SCRIPT ERROR|SHADER ERROR|Parse Error" -ErrorAction SilentlyContinue | ForEach-Object { "LOGERR $($_.Line)" }
}
function Record([string]$Name,[string]$Family,[string]$Scenario,[string[]]$Extra){
  if($Only -ne "" -and $Only -ne $Name){ return }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--",
    "--$Family=$Scenario",
    "--qa510-out=C:/Users/King/Downloads/Nocturne Covenant/01 Atual/p1_MUSE_519/build/Muse519/testes/qa519_$Name.json",
    "--qa510-shots=C:/Users/King/Downloads/Nocturne Covenant/01 Atual/p1_MUSE_519/build/Muse519/evidencias/cartas",
    "--qa59-shots=C:/Users/King/Downloads/Nocturne Covenant/01 Atual/p1_MUSE_519/build/Muse519/evidencias/cartas",
    "--qa-res=1280x720") + $Extra
  & $Godot @args *> "$Te\qa519_$Name.log"
  Finish $Name $avi
}
function RecordScene([string]$Name,[string]$Scene,[int]$Frames,[string[]]$Extra){
  if($Only -ne "" -and $Only -ne $Name){ return }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--quit-after",$Frames)
  if($Scene -ne ""){ $args += "res://scenes/$Scene" }
  $args += "--"; $args += $Extra
  & $Godot @args *> "$Te\qa519_$Name.log"
  Finish $Name $avi
}
$Squad=@("--squad=rinne,kaelen,sera")
Record "01_comparacao_518_vs_519" "qa510" "closeup_vex" @("--squad=vex,kaelen,sera")
RecordScene "02_menu_principal" "" 420 @()
RecordScene "03_selecao_personagens" "TownScene.tscn" 420 @()
RecordScene "04_cidade_e_mapa" "TownScene.tscn" 600 @("--qa-res=1280x720")
RecordScene "05_eventos_e_loja" "RunScene.tscn" 600 @()
Record "06_cartas_sera" "qa510" "closeup_sera" $Squad
Record "07_cartas_rinne" "qa510" "closeup_rinne" $Squad
Record "08_cartas_kaelen" "qa510" "closeup_kaelen" $Squad
Record "09_cartas_vex" "qa510" "closeup_vex" @("--squad=vex,kaelen,sera")
Record "10_cartas_sinergia" "qa59" "synergy517" $Squad
Record "11_galeria_33_cartas" "qa59" "gallery518" $Squad
Record "12_animacoes_cursor_parado" "qa59" "idle_expr518" $Squad
Record "13_compra_hover_arraste" "qa510" "draw" $Squad
Record "14_inspecao_ampliada" "qa510" "inspect512" $Squad
Record "15_personagens_idle" "qa59" "idle517" $Squad
Record "16_expressoes" "qa59" "idle_expr518" @("--squad=sera,rinne,vex")
Record "17_sera_combate" "qa59" "chars_sera" @("--squad=sera,rinne,kaelen")
Record "18_rinne_combate" "qa59" "chars_rinne" $Squad
Record "19_kaelen_combate" "qa59" "chars_kaelen" $Squad
Record "20_vex_combate" "qa59" "chars_vex" @("--squad=vex,kaelen,sera")
Record "21_supremas" "qa59" "supremas_epi515" $Squad
Record "22_inimigos" "qa59" "enemies518" $Squad
Record "23_chefes" "qa59" "enemies518" ($Squad + "--boss-qa")
Record "24_atmosfera" "qa59" "ambient518" $Squad
Record "25_impactos" "qa59" "attacks" $Squad
Record "26_transicoes" "qa59" "transitions518" $Squad
Record "27_combate_normal" "qa59" "combat" $Squad
Record "28_combate_prolongado" "qa59" "combat" @("--squad=rinne,kaelen,vex")
Record "29_combate_acelerado" "qa59" "combat" ($Squad + "--qa59-speed=2")
Record "30_movimento_reduzido" "qa510" "reduced512" ($Squad + "--reduced-motion")
Record "31_vitoria_derrota" "qa59" "victory_defeat515" $Squad
RecordScene "32_primeira_partida" "" 720 @()
foreach($pair in @(@("33_demonstracao_final","qa515_one_battle.gd"))){
  $Name=$pair[0]; if($Only -ne "" -and $Only -ne $Name){ continue }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60","--quit-after","20000",
    "--script","$Copy\tools\$($pair[1])","--","--qa-res=1280x720")
  & $Godot @args *> "$Te\qa519_$Name.log"
  Finish $Name $avi
}
