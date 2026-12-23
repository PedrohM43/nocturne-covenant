param([string]$Only="")
$ProgressPreference="SilentlyContinue"; $ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_CITY_522"
$Old="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_CITY_5211"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF="C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA="$Copy\build\City522\testes\profile522"; $env:LOCALAPPDATA=$env:APPDATA
$Vid="$Copy\build\City522\videos"; $Ev="$Copy\build\City522\evidencias\depois"; $Te="$Copy\build\City522\testes"
foreach($d in @($Vid,$Ev,$Te)){ New-Item -ItemType Directory -Force $d | Out-Null }
function Finish([string]$Name,[string]$Avi){
  $mp4="$Vid\$Name.mp4"
  if(Test-Path $Avi){
    & $FF -y -v error -i $Avi -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k $mp4
    & $FF -y -v error -i $Avi -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\_sheet_$Name.jpg"
    Remove-Item $Avi -Force
  }
  $sz=if(Test-Path $mp4){(Get-Item $mp4).Length}else{0}
  Write-Output "DONE $Name mp4_bytes=$sz"
  Select-String -Path "$Te\record_$Name.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB|instances leaked" -ErrorAction SilentlyContinue | ForEach-Object { "LOGERR $($_.Line)" }
}
function Record([string]$Name,[string]$Scenario,[string]$Res="1920x1080"){
  if($Only -ne "" -and $Only -ne $Name){ return }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution",$Res,"--write-movie",$avi,"--fixed-fps","60",
    "res://tools/record_city522.tscn","--quit-after","14400","--","--qa-profile","--qa-res=$Res","--scenario=$Scenario")
  & $Godot @args *> "$Te\record_$Name.log"
  Finish $Name $avi
}
# 01 comparacao: segmento real da 5.21.1 + segmento real da 5.22.
if($Only -eq "" -or $Only -eq "01_comparacao_5211_vs_522"){
  $aviOld="$Vid\_raw_01_old.avi"; $aviNew="$Vid\_raw_01_new.avi"
  & $Godot --path $Old --resolution 1920x1080 --write-movie $aviOld --fixed-fps 60 --quit-after 600 res://scenes/TownScene.tscn -- --qa-profile --qa-res=1920x1080 *> "$Te\record_01_old.log"
  & $Godot --path $Copy --resolution 1920x1080 --write-movie $aviNew --fixed-fps 60 --quit-after 1800 res://tools/record_city522.tscn -- --qa-profile --qa-res=1920x1080 --scenario=comparacao *> "$Te\record_01_comparacao_5211_vs_522.log"
  if((Test-Path $aviOld) -and (Test-Path $aviNew)){
    & $FF -y -v error -i $aviOld -i $aviNew -filter_complex "[0:v][0:a][1:v][1:a]concat=n=2:v=1:a=1[v][a]" -map "[v]" -map "[a]" -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\01_comparacao_5211_vs_522.mp4"
    & $FF -y -v error -i "$Vid\01_comparacao_5211_vs_522.mp4" -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\_sheet_01_comparacao_5211_vs_522.jpg"
    Remove-Item $aviOld,$aviNew -Force
  }
  $sz=if(Test-Path "$Vid\01_comparacao_5211_vs_522.mp4"){(Get-Item "$Vid\01_comparacao_5211_vs_522.mp4").Length}else{0}
  Write-Output "DONE 01_comparacao_5211_vs_522 mp4_bytes=$sz"
}
Record "02_cidade_tela_cheia" "panoramica"
Record "03_cidade_ambientacao" "cursor_parado"
Record "04_camera_cinematografica" "navegacao_camera"
Record "05_zoom_e_arraste" "zoom_arraste"
Record "06_interacao_construcoes" "interacao"
Record "07_farol" "iluminacao_nevoa"
Record "08_taverna" "taverna"
Record "09_forja" "forja"
Record "10_jardim" "jardim"
Record "11_praca" "praca"
Record "12_muralhas" "muralhas"
Record "13_habitantes" "habitantes"
Record "14_agua_e_reflexos" "cais_baixo"
Record "15_chuva_e_neblina" "chuva_neblina"
Record "16_iluminacao" "iluminacao"
Record "17_transicoes" "transicoes"
Record "18_formacao_esquadrao" "formacao_equipe"
Record "19_expedicao_e_retorno" "retorno_expedicao"
Record "20_movimento_reduzido" "movimento_reduzido"
Record "21_qualidade_baixa" "qualidade_baixa"
Record "22_ultrawide" "ultrawide" "2340x1080"
Record "23_demonstracao_final" "demonstracao_final"
