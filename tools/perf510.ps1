$ErrorActionPreference="Continue"
$Copy="C:\Users\King\Downloads\p1_MUSE_510"
$Godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$Exe59="C:\Users\King\Downloads\p1_MUSE_59\build\Muse59\Windows\NocturneCovenant.exe"
$Perf="$Copy\build\Muse510\performance"
New-Item -ItemType Directory -Force $Perf | Out-Null
for($i=1;$i -le 3;$i++){
  foreach($v in @("510","59")){
    $prof="$Perf\profile_perf_${v}_$i"
    New-Item -ItemType Directory -Force $prof | Out-Null
    $env:APPDATA=$prof
    if($v -eq "510"){
      & $Godot --path $Copy --resolution 1280x720 -s "res://tools/perf510.gd" *> "$Perf\perf510_run$i.log"
    } else {
      & $Exe59 --resolution 1280x720 -s "C:/Users/King/Downloads/p1_MUSE_510/tools/perf510.gd" *> "$Perf\perf59_run$i.log"
    }
    "PERF $v run$i exit=$LASTEXITCODE"
    if(Test-Path "$prof\perf.json"){ Copy-Item "$prof\perf.json" "$Perf\perf${v}_run$i.json" -Force; Get-Content "$Perf\perf${v}_run$i.json" -Raw }
    Select-String -Path "$Perf\perf${v}_run$i.log" -Pattern "PERF_ACTIONS_OK|SCRIPT ERROR|^ERROR" | ForEach-Object { $_.Line }
  }
}
"C_FREE_GB="+[math]::Round((Get-PSDrive C).Free/1GB,2)
