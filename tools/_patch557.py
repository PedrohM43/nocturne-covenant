# 5.57: recompensa capturada apos delay de vitoria + fade, mesmo em FPS alto.
import io
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\BattleView.gd"
s = io.open(p, encoding="utf-8").read()
a = "\t\tshot_frame = 240 # 5.46: painel apos clarao em battle_speed 1.0"
b = "\t\tshot_frame = 420 # 5.57: delay+fades assentados mesmo acima de 60 fps"
assert a in s
s = s.replace(a, b, 1)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("PATCH557 OK")
