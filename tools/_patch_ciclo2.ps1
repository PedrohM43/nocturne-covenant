$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value ""
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "## 2026-12-17 - Ciclo 2 da 5.23 (retomada)"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: instala CombatVFX523 ampliado (charge/projectile) e gancho minimo em play_card, so apresentacao, sem tocar regras/saves/base."
$b64 = [IO.File]::ReadAllText("$p\tools\_vfx523_b64.txt")
[IO.File]::WriteAllBytes("$p\scripts\ui\vfx\CombatVFX523.gd", [Convert]::FromBase64String($b64))
Remove-Item "$p\tools\_vfx523_b64.txt" -Force
$bv = "$p\scripts\ui\BattleView.gd"
$s = [IO.File]::ReadAllText($bv, [Text.Encoding]::UTF8)
$anchor = "`t# A carta sai da mao antes de resolver"
if ($s.Contains("spawn_charge")) { "JA_PATCH" }
elseif (-not $s.Contains($anchor)) { "ANCORA_NAO_ACHADA" }
else {
  $hook = "`t# 5.23 ciclo 2: antecipacao no heroi durante o showcase e projetil com`n" +
          "`t# cauda chegando exatamente no contato (delay = duracao do showcase).`n" +
          "`tif card_fly.size() > previous_count and owner != `"neutral`" and not GameState.reduced_motion:`n" +
          "`t`tvar prep_dur := float(_contact.get(`"dur`", 0.3))`n" +
          "`t`tvar fly_dur := float(_contact.get(`"flight_dur`", 0.26))`n" +
          "`t`tVFX523.spawn_charge(vfx523_fx, owner, _hero_anchor(owner), prep_dur + 0.12, _vfx523_q())`n" +
          "`t`tif int(plan.get(`"base`", 0)) > 0:`n" +
          "`t`t`tVFX523.spawn_projectile(vfx523_fx, owner, _hero_anchor(owner), _enemy_anchor(selected_target), prep_dur, fly_dur, _vfx523_q())`n"
  $s = $s.Replace($anchor, $hook + $anchor)
  [IO.File]::WriteAllText($bv, $s, [Text.UTF8Encoding]::new($false))
  "PATCH_OK"
}
