#!/usr/bin/env python3
"""Fase 5.9: garante compressao VRAM (mode=2) + mipmaps nos .import dos
assets integrados (seq de personagens, cards59). Idempotente."""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TARGETS = [
    os.path.join(ROOT, "assets", "portraits", "motion"),
    os.path.join(ROOT, "assets", "ui", "cards59"),
    os.path.join(ROOT, "assets", "fx", "cards59"),
]
PARAMS = {
    "compress/mode": "2",
    "compress/high_quality": "true",
    "compress/lossy_quality": "0.85",
    "mipmaps/generate": "true",
    "process/fix_alpha_border": "true",
}


def main() -> int:
    changed = 0
    total = 0
    for base in TARGETS:
        for dirpath, _dirs, files in os.walk(base):
            # Somente assets 5.9: seq/ dentro de motion, cards59 inteiras.
            if "motion" in base and os.sep + "seq" not in dirpath and not dirpath.endswith("seq"):
                continue
            for name in files:
                if not name.endswith(".webp.import"):
                    continue
                total += 1
                path = os.path.join(dirpath, name)
                text = open(path, encoding="utf-8").read()
                new = text
                for key, val in PARAMS.items():
                    new = re.sub(rf"^{re.escape(key)}=.*$", f"{key}={val}", new, flags=re.M)
                if new != text:
                    open(path, "w", encoding="utf-8", newline="\n").write(new)
                    changed += 1
    print(f"imports 5.9: total={total} ajustados={changed}")
    return 0 if total >= 136 else 1


if __name__ == "__main__":
    sys.exit(main())
