"""Copy approved 512px pages intact and retain A8's frame and palm coordinates.
Run with the path to 01_godot_project/assets/atlases_594A7/h512.
"""
import hashlib
import json
from pathlib import Path
import shutil
import sys

DEST = Path(__file__).resolve().parents[1] / "assets/sera594b"
CARDS = ("sera_veil_flame", "sera_abyss_pact", "sera_ash_rite", "sera_occult_cloak",
         "sera_dark_surge", "sera_nightmare_lance", "sera_crimson_eclipse", "dark_tide_whisper")
# Poses with no release markers use the A8 director's timings.
CUES = {"sera_abyss_pact": (72, 98), "sera_occult_cloak": (28, 44)}


def build(source):
    DEST.mkdir(parents=True, exist_ok=True)
    clips = {}
    for file in sorted(source.glob("*_h512_atlas.json")):
        data = json.loads(file.read_text(encoding="utf-8"))
        clip = data["clip"]
        if clip in ("ataque_magico_rapido", "chama_do_veu_agil", "chama_do_veu_elegante", "defesa_sustentada"):
            continue
        if clip in ("idle_principal", "dano_medio"):
            key = clip
        else:
            key = next((k for k in data["mapped_cards"] if k in CARDS), None)
            if not key:
                continue
        if key in clips:
            raise ValueError(f"Duplicate {key}")
        pages = []
        for page in data["pages"]:
            path = source / page["file"]
            if hashlib.sha256(path.read_bytes()).hexdigest() != page["sha256"]:
                raise ValueError(path)
            shutil.copyfile(path, DEST / path.name)
            pages.append(path.name)
        release, impact = CUES.get(key, (data["release_frame"], data["impact_frame"]))
        if key in CARDS and not (0 < release < impact < len(data["frames"])):
            raise ValueError(key)
        frames = []
        for frame in data["frames"]:
            x, y, w, h = frame["region"]
            assert [w, h] == data["cell_size"] and frame["pivot_in_region"] == data["pivot_in_region"]
            frames.append([frame["page"], x, y, *frame["palm_rel_pivot"]])
        clips[key] = dict(clip=clip, pages=pages, size=data["cell_size"], pivot=data["pivot_in_region"],
                          frames=frames, release=release, impact=impact, fps=data["fps"])
    if set(clips) != set(CARDS) | {"idle_principal", "dano_medio"}:
        raise ValueError(str(clips.keys()))
    (DEST / "clips.json").write_text(json.dumps(clips, separators=(",", ":")) + "\n", encoding="utf-8")
    print("Sera", len(clips), "clips,", sum(len(c["pages"]) for c in clips.values()), "pages")


if __name__ == "__main__":
    build(Path(sys.argv[1]))
