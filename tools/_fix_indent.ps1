$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$bv = "$p\scripts\ui\BattleView.gd"
$s = [IO.File]::ReadAllText($bv, [Text.Encoding]::UTF8)
$s = $s.Replace("`t`t`t`tif is_synergy524:`n`t`t`t`tgmat.set_shader_parameter(`"living_amt`"",
                "`t`t`tif is_synergy524:`n`t`t`t`tgmat.set_shader_parameter(`"living_amt`"")
[IO.File]::WriteAllText($bv, $s, [Text.UTF8Encoding]::new($false))
"FIX_OK"
