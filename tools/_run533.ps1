$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$Godot = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = "$p\build\VisualContinuous\testes\profile523"; $env:LOCALAPPDATA = $env:APPDATA
$sc = "$p\build\VisualContinuous\screenshots"; $te = "$p\build\VisualContinuous\testes"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: 5.33 corrige botao Construir azul generico para primario dourado, recaptura aba e autoteste, perfil isolado."
python -c "import io; f=r'$p\scripts\ui\TownScene.gd'; s=io.open(f,encoding='utf-8').read(); old='ThemeUI.style_button(ubtn, Color(0.24, 0.34, 0.48), ThemeUI.COL_CYAN)'; assert old in s; s=s.replace(old,'ThemeUI.role_button(ubtn, true) # 5.33: primario dourado, sem azul generico'); io.open(f,'w',encoding='utf-8',newline='\n').write(s); print('PATCH533_OK')"
$out = "$sc\rev533_aba3_depois_1280x720.png"
& $Godot --path $p --resolution 1280x720 --quit-after 900 -- "--screenshot=town3:$out" *> "$te\shot533_aba3_depois.log"
"SHOT aba3_depois exit=$LASTEXITCODE ok=" + (Test-Path $out)
& $Godot --headless --path $p --quit-after 200000 -- "--self-test=$te\selftest533.json" *> "$te\selftest533.log"
"SELFTEST exit=$LASTEXITCODE all_passed=" + ((Get-Content "$te\selftest533.json" -Raw | ConvertFrom-Json).all_passed)
Get-ChildItem $te -File | Where-Object { $_.Name -match "qa|marco" } | Sort-Object LastWriteTime -Descending | Select-Object -First 15 | ForEach-Object { $_.Name }
Select-String -Path "$te\shot533_aba3_depois.log","$te\selftest533.log" -Pattern "SCRIPT ERROR|Parse Error|ObjectDB" | Select-Object -First 5 | ForEach-Object { "LOGERR $($_.Line)" }
