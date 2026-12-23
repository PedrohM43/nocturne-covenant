#!/usr/bin/env python3
# Detalhe do delta de silhueta por unidade: luma da silhueta, luma do anel,
# area e amostra de cor. Mostra por que uma carta falha.
import json
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ui_audit import silhouette_delta  # noqa: E402

img = Image.open(sys.argv[1]).convert("RGBA")
reg = json.loads(Path(sys.argv[2] if len(sys.argv) > 2 else "tools/ui_regions_after.json").read_text(encoding="utf-8"))
for kind in ("ally", "enemy"):
	for i, r in enumerate(reg["units"].get(kind, [])):
		d, sil, base, px = silhouette_delta(img, r)
		print(f"{kind}{i} rect={r} delta={d:6.2f} sil={sil:.3f} anel={base:.3f} px={px}")
