import pathlib, sys
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
s=(r/"scripts/ui/BattleView.gd").read_text(encoding="utf-8").splitlines()
for i in range(4480,4560): print(i+1, s[i])
print("--- type label mapping ---")
for i in range(6265,6295): print(i+1, s[i])
