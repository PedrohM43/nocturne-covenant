$ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\p1_MUSE_510"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA="$Copy\build\Muse510\testes\profile_qa510"
$Te="$Copy\build\Muse510\testes"; $Ev="$Copy\build\Muse510\evidencias"
function RunQA([string]$Name,[string]$Scenario,[string]$Res,[string[]]$Extra){
  $args=@("--path",$Copy,"--resolution",$Res,"--fixed-fps","60","--","--qa510=$Scenario",
    "--qa510-out=C:/Users/King/Downloads/p1_MUSE_510/build/Muse510/testes/qa510_$Name.json",
    "--qa510-shots=C:/Users/King/Downloads/p1_MUSE_510/build/Muse510/evidencias/cartas") + $Extra
  & $Godot @args *> "$Te\qa510_$Name.log"
  "QA $Name exit=$LASTEXITCODE"
  Select-String -Path "$Te\qa510_$Name.log" -Pattern "QA510 RESULT" | ForEach-Object { $_.Line }
  Select-String -Path "$Te\qa510_$Name.log" -Pattern "SCRIPT ERROR|SHADER ERROR|Parse Error|^ERROR" | ForEach-Object { "LOGERR $($_.Line)" }
}
$Squad=@("--squad=rinne,kaelen,sera")
foreach($r in @("960x540","1280x720","1600x900","1920x1080")){
  RunQA "res_$r" "idle" $r $Squad
  $shot="$Ev\cartas\resolucao_hover.png"
  if(Test-Path $shot){ Move-Item $shot "$Ev\resolucoes\res_$r.png" -Force }
}
RunQA "hand8" "hand8" "1280x720" $Squad
RunQA "all38" "all38" "1280x720" $Squad
RunQA "perf_cards" "perf_cards" "1280x720" $Squad
RunQA "combat_speed" "combat" "1280x720" ($Squad + "--qa59-speed=1.8")
# 10 combates rapidos com audio (qa59 combat em velocidade alta, formacoes variadas)
for($i=1;$i -le 10;$i++){
  $sq=if($i % 2 -eq 0){"--squad=vex,kaelen,sera"}else{"--squad=rinne,kaelen,sera"}
  $args=@("--path",$Copy,"--resolution","1280x720","--fixed-fps","60","--","--qa59=combat",
    "--qa59-out=C:/Users/King/Downloads/p1_MUSE_510/build/Muse510/testes/combate_$i.json",
    "--qa59-shots=C:/Users/King/Downloads/p1_MUSE_510/build/Muse510/evidencias/personagens",$sq)
  & $Godot @args *> "$Te\combate_$i.log"
  $res=Select-String -Path "$Te\combate_$i.log" -Pattern "QA59 RESULT" | ForEach-Object { $_.Line }
  "COMBATE $i exit=$LASTEXITCODE $res"
}
"C_FREE_GB="+[math]::Round((Get-PSDrive C).Free/1GB,2)
