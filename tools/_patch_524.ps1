$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value ""
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "## 2026-12-17 - 5.24 cartas: auditoria + sinergias premium"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Auditoria 38 artes medida (luminancia media/pixels<20): mais escuras vex_thousand_fangs 21,2/67,6%, vex_zero_edge 21,4/65,6%, kaelen_blood_vow 21,6/52,3%, vex_quick_dagger 22,7/62,3%; mais claras rinne_contain_strike 78,0, rinne_calm_breath 73,7. Listas DARK/BRIGHT do grading conferem com a medicao; exposure/gamma/midtone ja calibrados, indisponivel so dessatura parcial sem apagar arte. Sem filtro global novo."
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: sinergias ganham apresentacao premium na mao (borda dourada, living/foil reforcados) em _sync_hand_card_visuals, so apresentacao."
$bv = "$p\scripts\ui\BattleView.gd"
$s = [IO.File]::ReadAllText($bv, [Text.Encoding]::UTF8)
$anchor = "`tvar border := UITokens.ACCENT_LIGHT if (is_epi or i == selected_card_idx) else UITokens.with_alpha(ThemeUI.heraldic(accent), 0.62 if can_play else 0.32)"
if ($s.Contains("is_synergy524")) { "JA_PATCH" }
elseif (-not $s.Contains($anchor)) { "ANCORA_NAO_ACHADA" }
else {
  $new = "`tvar is_synergy524 := bool(c.get(`"synergy`", false))`n" +
         "`tvar border := UITokens.ACCENT_LIGHT if (is_epi or i == selected_card_idx or is_synergy524) else UITokens.with_alpha(ThemeUI.heraldic(accent), 0.62 if can_play else 0.32)"
  $s = $s.Replace($anchor, $new)
  $anchor2 = "`t`t`tif gmat != null:`n`t`t`t`tgmat.set_shader_parameter(`"desat`", 0.0 if can_play else 0.45)"
  if ($s.Contains($anchor2)) {
    $s = $s.Replace($anchor2, $anchor2 + "`n`t`t`t`tif is_synergy524:`n`t`t`t`t`tgmat.set_shader_parameter(`"living_amt`", 0.38 if can_play else 0.18)")
    "PATCH_OK"
  } else { "PATCH_PARCIAL_SEM_GMAT" }
  [IO.File]::WriteAllText($bv, $s, [Text.UTF8Encoding]::new($false))
}
