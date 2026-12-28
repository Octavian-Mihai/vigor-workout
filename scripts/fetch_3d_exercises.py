#!/usr/bin/env python3
"""Download the 3D data that VIGOR's exercises need into Exercise3DData/.

Run from anywhere:  python3 scripts/fetch_3d_exercises.py
Needs git. Reads Exercise3DMap.swift, so run it again after editing the map.
"""
import json
import re
import shutil
import struct
import subprocess
import tempfile
from pathlib import Path

REPO = "https://github.com/cihataykas/talktofit-3d-exercises"
TAG = "v2.0.2"
ROOT = Path(__file__).resolve().parent.parent
MAP = ROOT / "WorkoutApp/Features/Exercise3D/Exercise3DMap.swift"
OUT = ROOT / "Exercise3DData"


def main():
    wanted = set(re.findall(r'"[^"]+":\s*"([^"]+)"', MAP.read_text()))
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "repo"
        subprocess.run(["git", "clone", "-q", "--depth", "1", "--branch", TAG, REPO, str(src)], check=True)
        data = src / "data"
        catalog = [e for e in json.loads((data / "catalog.json").read_text()) if e["id"] in wanted]
        missing = wanted - {e["id"] for e in catalog}
        if missing:
            raise SystemExit(f"Not in the 3D catalog: {sorted(missing)}")

        if OUT.exists():
            shutil.rmtree(OUT)
        for sub in ("clips", "rigs", "equipment", "skins"):
            (OUT / sub).mkdir(parents=True)
        (OUT / "catalog.json").write_text(json.dumps(catalog, indent=1))

        rigs, equipment = set(), set()
        for entry in catalog:
            for sex in ("male", "female"):
                clip = data / "clips" / f"{entry['id']}-{sex}.bin"
                raw = clip.read_bytes()
                start = struct.unpack_from("<I", raw, 4)[0]
                header = json.loads(raw[8:start])
                rigs.add(header["rig"])
                equipment.update(n for n in (header.get("stationary"), header.get("prop")) if n)
                equipment.update(p[0] for p in header.get("pieces") or [])
                equipment.update(header.get("rigid") or [])
                shutil.copy(clip, OUT / "clips")

        for folder, names in (("rigs", rigs), ("equipment", equipment)):
            for name in names:
                for suffix in (".bin", ".json"):
                    shutil.copy(data / folder / (name + suffix), OUT / folder)
        for skin in (data / "skins").glob("*.jpg"):
            shutil.copy(skin, OUT / "skins")
        # Gym machine models carry their own licence.
        shutil.copy(data / "equipment/gym3d-LICENSE.txt", OUT / "equipment")
        shutil.copy(src / "LICENSE", OUT / "LICENSE.txt")

    size = sum(f.stat().st_size for f in OUT.rglob("*") if f.is_file())
    print(f"{len(catalog)} exercises, {size / 1e6:.0f} MB in {OUT}")


if __name__ == "__main__":
    main()
