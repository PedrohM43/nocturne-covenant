$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
Add-Content -Path "$p\PROGRESSO_CONTINUO.md" -Encoding UTF8 -Value "- Comando no PC: 5.81 correcao do patch (restaurar EventView/SquadFormation do git e reaplicar pares explicitos; TownDB em scripts/core)."
git -C $p checkout -- scripts/ui/EventView.gd scripts/ui/SquadFormation.gd
function Patch($rel, $pairs) {
  $f = Join-Path $p $rel
  $t = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8)
  foreach ($pr in $pairs) {
    if (-not $t.Contains($pr[0])) { "MISS $rel :: $($pr[0])"; continue }
    $t = $t.Replace($pr[0], $pr[1]); "OK $rel :: $($pr[0])"
  }
  [IO.File]::WriteAllText($f, $t, (New-Object Text.UTF8Encoding($false)))
}
Patch "scripts\ui\EventView.gd" @(,@("permanente nesta run","permanente nesta incursão"))
Patch "scripts\core\TownDB.gd" @(@("na run.","na incursão."),@("ao iniciar cada run","ao iniciar cada incursão"))
Patch "scripts\ui\SquadFormation.gd" @(,@("`t`tpick.mouse_default_cursor_shape = CURSOR_POINTING_HAND`n","`t`tpick.mouse_default_cursor_shape = CURSOR_POINTING_HAND`n`t`tpick.add_theme_stylebox_override(`"focus`", ThemeUI.focus_ring()) # 5.82`n"))
Patch "scripts\ui\RunScene.gd" @(,@("trazidas p/ Constru","trazidas para a Constru"))
git -C $p diff --stat
