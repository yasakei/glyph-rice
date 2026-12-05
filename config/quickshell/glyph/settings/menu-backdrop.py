#!/usr/bin/env python3
"""Measure menu backdrop pixels in memory, before the menu is mapped."""
import io
import json
import math
import subprocess
import sys
from PIL import Image


def material(values):
    values = sorted(values)
    mean = sum(values) / len(values)
    light = mean >= 0.52
    low, high = values[int(len(values) * .05)], values[int(len(values) * .95)]
    # Protect labels at the dark/bright tail while leaving uniform scenes clear.
    if light:
        opacity = max(.20, min(.76, (.68 - low) / max(.01, .97 - low)))
    else:
        opacity = max(.20, min(.76, (high - .36) / max(.01, high - .06)))
    return {"light": light, "opacity": opacity}


def main():
    x, y, w, h = [int(float(n)) for n in sys.argv[1:5]]
    geometry = f"{x},{y} {max(1,w)}x{max(1,h)}"
    data = subprocess.run(["grim", "-g", geometry, "-"], capture_output=True, check=True, timeout=1).stdout
    image = Image.open(io.BytesIO(data)).convert("RGB").resize((40, 40))
    values = [(r*.2126+g*.7152+b*.0722)/255 for r,g,b in (image.get_flattened_data() if hasattr(image, "get_flattened_data") else image.getdata())]
    print(json.dumps(material(values)))


if __name__ == "__main__":
    try:
        main()
    except Exception:
        print(json.dumps({"fallback": True}))
