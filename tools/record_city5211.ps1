param([string]$Only="")
$ProgressPreference="SilentlyContinue"; $ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_CITY_5211"
$Old="C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_CITY_521"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$FF="C:\Users\King\AppData\Local\Programs\Insights Capture V3\resources\app.asar.unpacked\resources\ffmpeg\bin\ffmpeg.exe"
$env:APPDATA="$Copy\build\City5211\testes\profile5211"; $env:LOCALAPPDATA=$env:APPDATA
$Vid="$Copy\build\City5211\videos"; $Ev="$Copy\build\City5211\evidencias"; $Te="$Copy\build\City5211\testes"
foreach($d in @($Vid,$Ev,$Te,"$Copy\build\City5211\performance","$Copy\build\City5211\relatorios","$Copy\build\City5211\manifest","$Copy\build\City5211\Windows","$Copy\build\City5211\Android")){ New-Item -ItemType Directory -Force $d | Out-Null }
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
function Record([string]$Name,[string]$Scenario,[string[]]$Extra=@()){
  if($Only -ne "" -and $Only -ne $Name){ return }
  $avi="$Vid\_raw_$Name.avi"; if(Test-Path $avi){ Remove-Item $avi -Force }
  $args=@("--path",$Copy,"--resolution","1280x720","--write-movie",$avi,"--fixed-fps","60",
    "res://tools/record_city5211.tscn","--quit-after","7200","--","--qa-profile","--qa-res=1280x720","--scenario=$Scenario") + $Extra
  & $Godot @args *> "$Te\record_$Name.log"
  Finish $Name $avi
}
# 01 comparacao: segmento real da 5.19 + segmento real da 5.21, concatenados.
if($Only -eq "" -or $Only -eq "01_comparacao_521_vs_5211"){
  $aviOld="$Vid\_raw_01_old.avi"; $aviNew="$Vid\_raw_01_new.avi"
  & $Godot --path $Old --resolution 1280x720 --write-movie $aviOld --fixed-fps 60 --quit-after 360 res://scenes/TownScene.tscn -- --qa-profile --qa-res=1280x720 *> "$Te\record_01_old.log"
  & $Godot --path $Copy --resolution 1280x720 --write-movie $aviNew --fixed-fps 60 --quit-after 1500 res://tools/record_city5211.tscn -- --qa-profile --qa-res=1280x720 --scenario=comparacao *> "$Te\record_01_comparacao_521_vs_5211.log"
  if((Test-Path $aviOld) -and (Test-Path $aviNew)){
    & $FF -y -v error -i $aviOld -i $aviNew -filter_complex "[0:v][0:a][1:v][1:a]concat=n=2:v=1:a=1[v][a]" -map "[v]" -map "[a]" -c:v libx264 -crf 19 -preset medium -pix_fmt yuv420p -c:a aac -b:a 128k "$Vid\01_comparacao_521_vs_5211.mp4"
    & $FF -y -v error -i "$Vid\01_comparacao_521_vs_5211.mp4" -vf "fps=1,scale=426:240,tile=3x3" -frames:v 1 "$Ev\_sheet_01_comparacao_521_vs_5211.jpg"
    Remove-Item $aviOld,$aviNew -Force
  }
  $sz=if(Test-Path "$Vid\01_comparacao_521_vs_5211.mp4"){(Get-Item "$Vid\01_comparacao_521_vs_5211.mp4").Length}else{0}
  Write-Output "DONE 01_comparacao_521_vs_5211 mp4_bytes=$sz"
}
Record "02_vespera_panoramica" "panoramica"
Record "03_vespera_cursor_parado" "cursor_parado"
Record "04_navegacao_camera" "navegacao_camera"
Record "05_zoom_e_arraste" "zoom_arraste"
Record "06_parte_alta" "parte_alta"
Record "07_cidade_do_meio" "cidade_meio"
Record "08_cais_baixo" "cais_baixo"
Record "09_torre_do_farol" "torre"
Record "10_taverna_das_cinzas" "taverna"
Record "11_forja_de_memorias" "forja"
Record "12_jardim_do_veu" "jardim"
Record "13_praca_dos_lacos" "praca"
Record "14_habitantes" "habitantes"
Record "15_iluminacao_e_nevoa" "iluminacao_nevoa"
Record "16_interacao_construcoes" "interacao"
Record "17_formacao_equipe" "formacao_equipe"
Record "18_inicio_expedicao" "inicio_expedicao"
Record "19_retorno_expedicao" "retorno_expedicao"
Record "20_movimento_reduzido" "movimento_reduzido"
Record "21_qualidade_baixa" "qualidade_baixa"
Record "22_demonstracao_final" "demonstracao_final"
