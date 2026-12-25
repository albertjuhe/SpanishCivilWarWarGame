import json
import sys
from pathlib import Path

FLAG_FORT = 3
FLAG_BRIDGE = 5
DIRECTIONS = [[1, 0], [0, 1], [-1, 1], [-1, 0], [0, -1], [1, -1]]


def rle(values):
    runs = []
    if not values:
        return runs
    current = values[0]
    count = 1
    for value in values[1:]:
        if value == current:
            count += 1
        else:
            runs.append([current, count])
            current = value
            count = 1
    runs.append([current, count])
    return runs


def directions_from_header(header):
    return [tuple(entry) for entry in header.get("direcciones", DIRECTIONS)]


def convert_step(step, cells, cell_index, directions):
    estado = step["estado"]
    flags = estado["flags_hex"]
    forts = [hex_index for hex_index, entry in enumerate(flags) if entry[FLAG_FORT]]
    compact = dict(step)
    compact["estado"] = {
        "bando_hex": rle(estado["bando_hex"]),
        "suministro_hex": rle(estado["suministro_hex"]),
        "zoc_enemiga": rle(estado["zoc_enemiga"]),
        "meta_hex": rle(estado["meta_hex"]),
        "fortificaciones": forts,
        "puentes": estado["puentes"],
        "fichas": estado["fichas"],
    }
    return compact


def static_flags(first_flags):
    result = []
    for entry in first_flags:
        copy = list(entry)
        copy[FLAG_FORT] = 0
        copy[FLAG_BRIDGE] = 0
        result.append(copy)
    return result


def convert(path, output=None):
    path = Path(path)
    with open(path, encoding="utf-8") as source:
        lines = [line for line in source if line.strip()]
    header = json.loads(lines[0])
    if header.get("version", 0) >= 3 and header.get("formato") == "compacto":
        return None
    steps = [json.loads(line) for line in lines[1:]]
    cells = [tuple(cell) for cell in header["celdas_qr"]]
    cell_index = {cell: index for index, cell in enumerate(cells)}
    directions = directions_from_header(header)
    first_flags = steps[0]["estado"]["flags_hex"] if steps else []
    compact_header = dict(header)
    compact_header["version"] = 3
    compact_header["formato"] = "compacto"
    compact_header["codificacion"] = {
        "rle": "pares [valor, repeticiones]",
        "lista_hex": "índices de casilla con el bit a 1",
        "flags_estaticos": "en estatico.flags_hex; por paso solo fortificacion (bit 3) y puente (bit 5)",
    }
    estatico = dict(header.get("estatico", {}))
    estatico["flags_hex"] = static_flags(first_flags)
    compact_header["estatico"] = estatico
    compact_steps = [convert_step(step, cells, cell_index, directions) for step in steps]
    target = Path(output) if output else path.with_name(path.stem + "_compacto.jsonl")
    with open(target, "w", encoding="utf-8") as output_file:
        output_file.write(json.dumps(compact_header, ensure_ascii=False) + "\n")
        for step in compact_steps:
            output_file.write(json.dumps(step, ensure_ascii=False) + "\n")
    return target


def main():
    if len(sys.argv) < 2:
        print("Uso: python3 tools/compact_campaign.py FICHERO.jsonl [SALIDA.jsonl]")
        return 1
    target = convert(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None)
    if target is None:
        print("El fichero ya está en formato compacto.")
        return 0
    print(target)
    return 0


if __name__ == "__main__":
    sys.exit(main())
