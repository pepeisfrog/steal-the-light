"""
Generates the Rojo-managed map skeleton in map/*.model.json.

These are the gameplay pieces the code depends on (bases, fire pits,
chests, spawn points). Change positions in LAYOUT below, then run:

    python tools/build_map.py

Art and decoration don't go here. They go in Workspace > Map in Studio,
which Rojo never touches.
"""
import json
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "map"

# Ground top is Y = 0 on the standard Baseplate (Position 0,-8,0 / Size 16 tall).
GROUND = 0.0

import math

# 8 bases in a ring around a shared middle area.
BASE_COUNT = 8
BASE_RING_RADIUS = 160  # studs from the map center to each base's fire
MONSTER_RING_RADIUS = 270  # monster spawns sit out in the fog beyond the bases
MIDDLE_FUEL_RADIUS = 60  # fuel spawns around the shared middle


def ring(count, radius, offset_degrees=0.0):
    points = []
    for i in range(count):
        angle = math.radians(offset_degrees + 360.0 * i / count)
        points.append((round(radius * math.cos(angle), 1), round(radius * math.sin(angle), 1)))
    return points


LAYOUT = {
    # Base name: center (x, z) on the ground
    "bases": {f"Base_{i + 1}": p for i, p in enumerate(ring(BASE_COUNT, BASE_RING_RADIUS))},
    # One monster spawn out in the fog behind each base
    "monster_spawns": ring(BASE_COUNT, MONSTER_RING_RADIUS),
    # Fuel: a ring in the shared middle, plus one between each pair of neighboring bases
    "fuel_spawns": ring(6, MIDDLE_FUEL_RADIUS, 30) + ring(BASE_COUNT, BASE_RING_RADIUS, 360.0 / BASE_COUNT / 2),
}


def cframe(x, y, z):
    # Rojo writes a CFrame as position + rotation matrix (no rotation here).
    return [x, y, z, 1, 0, 0, 0, 1, 0, 0, 0, 1]


def part(name, size, x, y, z, anchored=True, can_collide=True, transparency=0.0, children=None):
    node = {
        "Name": name,
        "ClassName": "Part",
        "Properties": {
            "Size": list(size),
            "CFrame": cframe(x, y, z),
            "Anchored": anchored,
            "CanCollide": can_collide,
            "Transparency": transparency,
        },
    }
    if children:
        node["Children"] = children
    return node


def base(name, cx, cz):
    g = GROUND
    return {
        "Name": name,
        "ClassName": "Model",
        "Children": [
            part("Boundary", (60, 10, 60), cx, g + 5, cz, can_collide=False, transparency=0.8),
            part(
                "FirePit", (4, 1, 4), cx, g + 0.5, cz,
                children=[{"Name": "FireAttachment", "ClassName": "Attachment"}],
            ),
            part("FuelChest", (3, 2, 2), cx + 8, g + 1, cz),
            part("SpawnPoint", (2, 1, 2), cx - 8, g + 0.5, cz, can_collide=False, transparency=1),
        ],
    }


def spawn_folder(points, size):
    return {
        "ClassName": "Folder",
        "Children": [
            part("Spawn", size, x, GROUND + size[1] / 2, z, can_collide=False, transparency=1)
            for x, z in points
        ],
    }


def write(name, data):
    path = OUT / f"{name}.model.json"
    path.write_text(json.dumps(data, indent=2) + "\n")
    print("wrote", path.relative_to(OUT.parent))


def main():
    OUT.mkdir(exist_ok=True)
    write("Bases", {
        "ClassName": "Folder",
        "Children": [base(n, x, z) for n, (x, z) in LAYOUT["bases"].items()],
    })
    write("MonsterSpawns", spawn_folder(LAYOUT["monster_spawns"], (4, 1, 4)))
    write("FuelSpawns", spawn_folder(LAYOUT["fuel_spawns"], (2, 1, 2)))


if __name__ == "__main__":
    main()
