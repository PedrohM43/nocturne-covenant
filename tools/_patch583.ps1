$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: 5.83 respiro titulo baralho, guia rapido sem & e cores heraldicas, rotulo de flags 11px."
function Patch($rel, $pairs) {
  $f = Join-Path $p $rel
  $t = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8)
  foreach ($pr in $pairs) {
    if (-not $t.Contains($pr[0])) { "MISS $rel :: $($pr[0])"; continue }
    $t = $t.Replace($pr[0], $pr[1]); "OK $rel :: $($pr[0])"
  }
  [IO.File]::WriteAllText($f, $t, (New-Object Text.UTF8Encoding($false)))
}
Patch "scripts\ui\RunScene.gd" @(,@("DO ESQUADRÃO (%d","DO ESQUADRÃO  (%d"))
Patch "scripts\ui\MainMenu.gd" @(@("Afeição & Harmonia","Afeição e Harmonia"),@("Inimizade & Tensão","Inimizade e Tensão"),@("Estresse & Colapso","Estresse e Colapso"),@("[color=#6ee7b7]","[color=#8fbf9f]"),@("[color=#f87171]","[color=#d08a8a]"),@("[color=#fca5a5]","[color=#d8a7a7]"))
Patch "scripts\ui\TownScene.gd" @(,@("fl.add_theme_font_size_override(`"font_size`", 10)","fl.add_theme_font_size_override(`"font_size`", 11) # 5.83"))
