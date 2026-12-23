$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$f = "$p\scripts\ui\MainMenu.gd"
$t = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8)
$t = $t.Replace(" & Harmonia"," e Harmonia").Replace(" & Tens"," e Tens")
[IO.File]::WriteAllText($f, $t, (New-Object Text.UTF8Encoding($false)))
"guia amp restante: " + ([regex]::Matches($t,' & ')).Count
