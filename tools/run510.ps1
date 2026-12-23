param([string]$Mode="selftest",[string]$Extra="")
$ErrorActionPreference="Continue"
$dst="C:\Users\King\Downloads\p1_MUSE_510"
$godot="C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$prof="$dst\build\Muse510\testes\profile_qa510"
New-Item -ItemType Directory -Force $prof,"$dst\build\Muse510\testes" | Out-Null
$env:APPDATA=$prof
if($Mode -eq "import"){
  & $godot --headless --path $dst --import --quit-after 4000 2>&1 | Tee-Object "$dst\build\Muse510\testes\import_510.log"
  "IMPORT_EXIT=$LASTEXITCODE"
} elseif($Mode -eq "selftest"){
  $out="$dst\build\Muse510\testes\selftest_510.json"
  & $godot --headless --path $dst --quit-after 9000 -- --self-test $out 2>&1 | Tee-Object "$dst\build\Muse510\testes\selftest_510.log"
  "SELFTEST_EXIT=$LASTEXITCODE"
  if(Test-Path $out){ Get-Content $out -Raw }
}
"LIVRE_GB="+[math]::Round((Get-PSDrive C).Free/1GB,2)
