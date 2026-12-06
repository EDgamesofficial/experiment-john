"""Combine selected in-place locomotion clips from the two CC0 Godot GLBs."""
import copy
import hashlib
import json
from pathlib import Path
import struct
import sys
import zipfile


def load_archive(path, filename, sha):
    raw = Path(path).read_bytes()
    if hashlib.sha256(raw).hexdigest() != sha:
        raise ValueError(f"Unexpected source archive: {path}")
    with zipfile.ZipFile(path) as archive:
        glb = archive.read(next(name for name in archive.namelist() if name.endswith("/" + filename)))
    size = struct.unpack_from("<I", glb, 12)[0]
    return json.loads(glb[20:20 + size]), glb[28 + size:]


first, first_bin = load_archive(sys.argv[1], "UAL1_Standard.glb",
    "cc73fc4e495b82958207316596317a3f40b9fa38065bde1027937452da537724")
second, second_bin = load_archive(sys.argv[2], "UAL2_Standard.glb",
    "4008ea208a604773a2b2177d965f0f5d3195498b5bf838c3f5785d68e95f2a68")
out = copy.deepcopy(first)
out.update(animations=[], accessors=[], bufferViews=[])
payload = bytearray()
sources = [(first, first_bin), (second, second_bin)]
view_ids = {}
accessor_ids = {}


def accessor(source, index):
    key = (source, index)
    if key in accessor_ids:
        return accessor_ids[key]
    data, binary = sources[source]
    item = dict(data["accessors"][index])
    original = item["bufferView"]
    view_key = (source, original)
    if view_key not in view_ids:
        view = dict(data["bufferViews"][original])
        start = view.get("byteOffset", 0)
        payload.extend(bytes(-len(payload) % 4))
        view["byteOffset"] = len(payload)
        payload.extend(binary[start:start + view["byteLength"]])
        view_ids[view_key] = len(out["bufferViews"])
        out["bufferViews"].append(view)
    item["bufferView"] = view_ids[view_key]
    accessor_ids[key] = len(out["accessors"])
    out["accessors"].append(item)
    return accessor_ids[key]


for mesh in out["meshes"]:
    for primitive in mesh["primitives"]:
        primitive["attributes"] = {k: accessor(0, v) for k, v in primitive["attributes"].items()}
        primitive["indices"] = accessor(0, primitive["indices"])
for skin in out["skins"]:
    skin["inverseBindMatrices"] = accessor(0, skin["inverseBindMatrices"])

nodes = {node["name"]: index for index, node in enumerate(first["nodes"])}
for source, clips in enumerate([{"Walk_Loop", "Jog_Fwd_Loop", "Death01"},
    {"Zombie_Idle_Loop", "Zombie_Walk_Fwd_Loop", "Zombie_Scratch"}]):
    data, _ = sources[source]
    for animation in data["animations"]:
        if animation["name"] not in clips:
            continue
        result = copy.deepcopy(animation)
        for channel in result["channels"]:
            target = channel["target"]
            target["node"] = nodes[data["nodes"][target["node"]]["name"]]
        for sampler in result["samplers"]:
            for field in ("input", "output"):
                sampler[field] = accessor(source, sampler[field])
        out["animations"].append(result)

payload.extend(bytes(-len(payload) % 4))
out["buffers"][0]["byteLength"] = len(payload)
header = json.dumps(out, separators=(",", ":")).encode()
header += b" " * (-len(header) % 4)
result = struct.pack("<4sII", b"glTF", 2, 28 + len(header) + len(payload))
result += struct.pack("<I4s", len(header), b"JSON") + header
result += struct.pack("<I4s", len(payload), b"BIN\0") + payload
Path(sys.argv[3]).write_bytes(result)

