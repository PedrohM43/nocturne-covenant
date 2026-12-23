$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$bv = "$p\scripts\ui\BattleView.gd"
$s = [IO.File]::ReadAllText($bv, [Text.Encoding]::UTF8)
$a1 = "`t`t`tgmat.set_shader_parameter(`"desat`", 0.0 if can_play else 0.45)"
if ($s.Contains("living_amt`", 0.38")) { "JA" }
elseif ($s.Contains($a1)) {
  $s = $s.Replace($a1, $a1 + "`n`t`t`t`tif is_synergy524:`n`t`t`t`tgmat.set_shader_parameter(`"living_amt`", 0.38 if can_play else 0.18)")
  $a2 = "`tcbtn.set_meta(`"living_amt`", 0.22)"
  if ($s.Contains($a2)) { $s = $s.Replace($a2, "`tcbtn.set_meta(`"living_amt`", 0.38 if bool(c.get(`"synergy`", false)) else 0.22)") }
  [IO.File]::WriteAllText($bv, $s, [Text.UTF8Encoding]::new($false))
  "PATCH_OK"
} else { "ANCORA_NAO_ACHADA" }
