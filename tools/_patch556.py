# 5.56: capturas de estados persistentes depois que a compra/modal assentam.
import io
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\BattleView.gd"
s = io.open(p, encoding="utf-8").read()
subs = [
    ("""	elif OS.get_cmdline_args().has("--epiphany-qa"):
		# Selo no pico, antes do modal entrar.
		shot_frame = 42""",
     """	elif OS.get_cmdline_args().has("--epiphany-qa"):
		# 5.56: modal assentado apos selo+fade, nao no meio da entrada.
		shot_frame = 90"""),
    ("""	elif GameState.cli_wind_up:
		shot_frame = 30""",
     """	elif GameState.cli_wind_up or GameState.cli_enemy_status or GameState.cli_hover_card >= 0 or OS.get_cmdline_args().has("--hand8-qa"):
		# 5.56: estados persistentes capturados apos a compra assentar.
		shot_frame = 90"""),
]
for a, b in subs:
    assert a in s, a[:80]
    s = s.replace(a, b, 1)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("PATCH556 OK")
