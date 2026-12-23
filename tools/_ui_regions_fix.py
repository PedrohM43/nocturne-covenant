#!/usr/bin/env python3
# Corrige as caixas de texto que caíram fora do glifo na captura de referencia.
import json
from pathlib import Path

p = Path("tools/ui_regions_after.json")
d = json.loads(p.read_text(encoding="utf-8"))
d["text_pairs"]["descricao_carta"]["rect"] = [414, 646, 530, 668]
d["text_pairs"]["pa_energia"]["rect"] = [66, 582, 94, 606]
p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print("regioes ajustadas")
