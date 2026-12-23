$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: 5.81/5.82 patch textos ao jogador (run/Kurogane/acentos) e foco/cursor botoes planos e inimigo."
function Patch($rel, $pairs) {
  $f = Join-Path $p $rel
  $t = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8)
  foreach ($pr in $pairs) {
    if (-not $t.Contains($pr[0])) { "MISS $rel :: $($pr[0])"; continue }
    $t = $t.Replace($pr[0], $pr[1]); "OK $rel :: $($pr[0])"
  }
  [IO.File]::WriteAllText($f, $t, (New-Object Text.UTF8Encoding($false)))
}
Patch "scripts\ui\RunScene.gd" @(
 @("BARALHO UNIFICADO DO ESQUADRAO","BARALHO UNIFICADO DO ESQUADRÃO"),
 @("Continuar a incursao","Continuar a incursão"),
 @("(Encerrar Run)","(Encerrar a incursão)"),
 @("retornar vitorioso agora mesmo para Kurogane","retornar vitorioso agora mesmo para Véspera"),
 @("Kurogane continua no ciclo","Véspera continua no ciclo"),
 @("trazidas p/ Construção","trazidas para a Construção")
)
Patch "scripts\ui\MainMenu.gd" @(
 @("Como Jogar (PC & Touch/Android)","Como Jogar (PC e toque/Android)"),
 @("Salvar & Fechar","Salvar e fechar")
)
Patch "scripts\ui\EventView.gd" @(@("permanente nesta run","permanente nesta incursão"))
Patch "scripts\TownDB.gd" @(@("ao esquadrão na run","ao esquadrão na incursão"),@("ao iniciar cada run","ao iniciar cada incursão"))
# 5.82 foco/cursor
Patch "scripts\ui\BattleView.gd" @(
 @("`tspeed_btn.flat = true`n","`tspeed_btn.flat = true`n`tspeed_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND # 5.82`n`tspeed_btn.add_theme_stylebox_override(`"focus`", ThemeUI.focus_ring())`n`tspeed_btn.add_theme_color_override(`"font_focus_color`", UITokens.ACCENT_LIGHT)`n"),
 @("`thelp_btn.flat = true`n","`thelp_btn.flat = true`n`thelp_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND # 5.82`n`thelp_btn.add_theme_stylebox_override(`"focus`", ThemeUI.focus_ring())`n`thelp_btn.add_theme_color_override(`"font_focus_color`", UITokens.ACCENT_LIGHT)`n"),
 @("`tbtn.add_theme_stylebox_override(`"focus`", none)`n","`tbtn.add_theme_stylebox_override(`"focus`", ThemeUI.focus_ring()) # 5.82 Tab alterna alvo: foco visivel`n`tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND`n")
)
Patch "scripts\ui\SquadFormation.gd" @(
 @("`t`tpick.mouse_default_cursor_shape = CURSOR_POINTING_HAND`n","`t`tpick.mouse_default_cursor_shape = CURSOR_POINTING_HAND`n`t`tpick.add_theme_stylebox_override(`"focus`", ThemeUI.focus_ring()) # 5.82`n")
)
