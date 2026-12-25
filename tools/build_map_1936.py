"""Genera data/map_1936.json a partir de la foto del tablero y coordenadas reales.

La foto solo aporta la silueta (mar, tierra, montaña). Las ciudades se sitúan por
latitud/longitud mediante un ajuste afín calibrado con cabos e islas.
"""
import json
import math
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
PHOTO = ROOT / "Pasted 2026-12-09 at 10.15.23 PM.png"
SCALE = 2.0

LANDMARKS = [
    ((43.79, -7.69), (240, 67)),
    ((42.88, -9.27), (167, 153)),
    ((37.02, -8.99), (87, 603)),
    ((36.01, -5.60), (300, 717)),
    ((36.72, -2.19), (595, 630)),
    ((37.63, -0.69), (695, 550)),
    ((38.73, 0.23), (750, 462)),
    ((40.72, 0.87), (840, 300)),
    ((42.32, 3.32), (925, 115)),
    ((41.39, 2.17), (893, 247)),
    ((43.37, -1.79), (635, 93)),
    ((41.87, -8.87), (173, 227)),
    ((38.78, -9.50), (113, 383)),
    ((35.90, -5.28), (305, 755)),
    ((35.44, -2.97), (530, 767)),
    ((39.60, 2.95), (950, 410)),
    ((39.95, 4.10), (1012, 355)),
    ((38.98, 1.43), (832, 450)),
]

BOARD = [(100, 22), (1092, 18), (1172, 838), (58, 850)]
RADIUS = 14.5
WIDTH = math.sqrt(3) * RADIUS
ORIGIN = (100.0, 25.0)
COLUMNS = 43
ROWS = 38

PORTUGAL = [(37.0, -7.42), (38.2, -7.1), (39.0, -7.0), (39.65, -7.4), (40.3, -6.85),
            (41.0, -6.9), (41.6, -6.3), (41.95, -6.6), (41.96, -8.1), (42.2, -8.2)]
FRANCE = [(-1.8, 43.38), (-1.2, 43.05), (-0.5, 42.8), (0.7, 42.7), (1.7, 42.45), (3.4, 42.43), (9.0, 42.43)]

CITIES = [
    ("MAD", "Madrid", 40.42, -3.70, "REPUBLICAN", 4, False, True, False),
    ("TOL", "Toledo", 39.86, -4.02, "REPUBLICAN", 1, False, False, False),
    ("GUA", "Guadalajara", 40.63, -3.17, "REPUBLICAN", 1, False, True, False),
    ("CUE", "Cuenca", 40.07, -2.13, "REPUBLICAN", 1, False, False, False),
    ("CIU", "Ciudad Real", 38.99, -3.93, "REPUBLICAN", 1, False, False, False),
    ("ALB", "Albacete", 38.99, -1.86, "REPUBLICAN", 1, False, True, False),
    ("TAL", "Talavera", 39.96, -4.83, "REPUBLICAN", 0, False, False, False),
    ("VAL", "Valladolid", 41.65, -4.72, "NATIONALIST", 2, False, True, False),
    ("BUR", "Burgos", 42.34, -3.70, "NATIONALIST", 2, False, True, False),
    ("SAL", "Salamanca", 40.97, -5.66, "NATIONALIST", 1, False, True, False),
    ("ZAM", "Zamora", 41.50, -5.75, "NATIONALIST", 1, False, False, False),
    ("LEO", "León", 42.60, -5.57, "NATIONALIST", 1, False, True, False),
    ("PAL", "Palencia", 42.01, -4.53, "NATIONALIST", 1, False, False, False),
    ("AVI", "Ávila", 40.66, -4.70, "NATIONALIST", 1, False, False, True),
    ("SEG", "Segovia", 40.95, -4.12, "NATIONALIST", 1, False, False, True),
    ("SOR", "Soria", 41.76, -2.47, "NATIONALIST", 1, False, False, False),
    ("COR", "A Coruña", 43.36, -8.41, "NATIONALIST", 2, True, False, False),
    ("FER", "El Ferrol", 43.48, -8.24, "NATIONALIST", 1, True, False, False),
    ("LUG", "Lugo", 43.01, -7.56, "NATIONALIST", 1, False, False, False),
    ("OUR", "Ourense", 42.34, -7.86, "NATIONALIST", 1, False, False, False),
    ("PON", "Pontevedra / Vigo", 42.33, -8.68, "NATIONALIST", 1, True, False, False),
    ("OVI", "Oviedo", 43.36, -5.85, "NATIONALIST", 1, False, False, True),
    ("GIJ", "Gijón", 43.54, -5.66, "REPUBLICAN", 2, True, False, False),
    ("SAN", "Santander", 43.46, -3.80, "REPUBLICAN", 2, True, False, False),
    ("BIL", "Bilbao", 43.26, -2.93, "REPUBLICAN", 3, True, True, False),
    ("SSB", "San Sebastián / Irún", 43.32, -1.98, "REPUBLICAN", 1, True, False, False),
    ("VIT", "Vitoria", 42.85, -2.67, "NATIONALIST", 1, False, True, False),
    ("PAM", "Pamplona", 42.81, -1.64, "NATIONALIST", 2, False, False, False),
    ("LOG", "Logroño", 42.47, -2.45, "NATIONALIST", 1, False, False, False),
    ("ZAR", "Zaragoza", 41.65, -0.88, "NATIONALIST", 3, False, True, False),
    ("HUE", "Huesca", 42.14, -0.41, "NATIONALIST", 1, False, False, True),
    ("TER", "Teruel", 40.34, -1.11, "NATIONALIST", 1, False, False, True),
    ("LLE", "Lleida", 41.62, 0.62, "REPUBLICAN", 1, False, True, False),
    ("TAR", "Tarragona", 41.12, 1.25, "REPUBLICAN", 1, True, True, False),
    ("BCN", "Barcelona", 41.39, 2.17, "REPUBLICAN", 4, True, True, False),
    ("GIR", "Girona / Figueres", 41.98, 2.82, "REPUBLICAN", 1, True, True, False),
    ("TOR", "Tortosa", 40.81, 0.52, "REPUBLICAN", 0, True, False, False),
    ("CAS", "Castellón", 39.99, -0.05, "REPUBLICAN", 1, True, False, False),
    ("VLC", "Valencia", 39.47, -0.38, "REPUBLICAN", 3, True, True, False),
    ("ALI", "Alicante", 38.35, -0.48, "REPUBLICAN", 2, True, False, False),
    ("MUR", "Murcia", 37.99, -1.13, "REPUBLICAN", 1, False, False, False),
    ("CAR", "Cartagena", 37.60, -0.99, "REPUBLICAN", 2, True, True, False),
    ("CAC", "Cáceres", 39.48, -6.37, "NATIONALIST", 1, False, False, False),
    ("BAD", "Badajoz", 38.88, -6.97, "REPUBLICAN", 1, False, False, False),
    ("HUV", "Huelva", 37.26, -6.95, "REPUBLICAN", 1, True, False, False),
    ("SEV", "Sevilla", 37.39, -5.98, "NATIONALIST", 3, True, True, False),
    ("CAD", "Cádiz", 36.53, -6.29, "NATIONALIST", 2, True, False, False),
    ("ALG", "Algeciras", 36.13, -5.45, "NATIONALIST", 0, True, False, False),
    ("CDB", "Córdoba", 37.89, -4.78, "NATIONALIST", 1, False, False, False),
    ("JAE", "Jaén", 37.78, -3.79, "REPUBLICAN", 1, False, False, False),
    ("GRA", "Granada", 37.18, -3.60, "NATIONALIST", 1, False, False, True),
    ("MAL", "Málaga", 36.72, -4.42, "REPUBLICAN", 2, True, False, False),
    ("ALM", "Almería", 36.84, -2.46, "REPUBLICAN", 1, True, False, False),
    ("PMA", "Palma de Mallorca", 39.57, 2.65, "NATIONALIST", 1, True, True, False),
    ("MAH", "Mahón", 39.89, 4.27, "REPUBLICAN", 1, True, False, False),
    ("IBI", "Ibiza", 38.91, 1.43, "NATIONALIST", 0, True, False, False),
    ("CEU", "Ceuta / Tetuán", 35.89, -5.32, "NATIONALIST", 1, True, True, False),
    ("MEL", "Melilla", 35.29, -2.94, "NATIONALIST", 1, True, True, False),
]
RIVERS = {
    "Ebro": [(43.00, -4.10), (42.66, -2.95), (42.47, -2.45), (42.06, -1.60), (41.65, -0.88),
             (41.28, -0.05), (41.15, 0.45), (40.81, 0.52), (40.72, 0.87)],
    "Duero": [(41.95, -2.85), (41.76, -2.47), (41.67, -3.69), (41.52, -4.72), (41.50, -5.75),
              (41.03, -6.85), (41.10, -7.80), (41.14, -8.67)],
    "Tajo": [(40.33, -1.70), (40.60, -2.40), (40.03, -3.60), (39.86, -4.02), (39.96, -4.83),
             (39.80, -5.70), (39.65, -7.00), (39.45, -8.20), (38.70, -9.20)],
    "Guadiana": [(39.10, -3.00), (39.00, -3.93), (38.92, -5.00), (38.92, -6.34), (38.88, -6.97),
                 (38.20, -7.30), (37.20, -7.40)],
    "Guadalquivir": [(37.90, -2.90), (38.05, -3.60), (37.89, -4.78), (37.60, -5.30), (37.39, -5.98),
                     (36.80, -6.35)],
    "Júcar": [(40.07, -2.13), (39.40, -1.70), (39.20, -0.60), (39.15, -0.24)],
    "Segura": [(38.10, -2.30), (38.20, -1.40), (37.99, -1.13), (38.10, -0.65)],
    "Miño": [(43.01, -7.56), (42.34, -7.86), (41.87, -8.87)],
}
CANARIAS = [("TEN", "Tenerife", 0), ("LPA", "Las Palmas", 1)]


def solve(rows, values):
    size = len(rows[0])
    matrix = [[sum(row[i] * row[j] for row in rows) for j in range(size)] for i in range(size)]
    vector = [sum(row[i] * value for row, value in zip(rows, values)) for i in range(size)]
    for column in range(size):
        pivot = max(range(column, size), key=lambda index: abs(matrix[index][column]))
        matrix[column], matrix[pivot] = matrix[pivot], matrix[column]
        vector[column], vector[pivot] = vector[pivot], vector[column]
        for row in range(size):
            if row != column:
                factor = matrix[row][column] / matrix[column][column]
                matrix[row] = [a - factor * b for a, b in zip(matrix[row], matrix[column])]
                vector[row] -= factor * vector[column]
    return [vector[i] / matrix[i][i] for i in range(size)]


def fit():
    rows = [[lon, lat, 1.0] for (lat, lon), _ in LANDMARKS]
    x_coefficients = solve(rows, [pixel[0] for _, pixel in LANDMARKS])
    y_coefficients = solve(rows, [pixel[1] for _, pixel in LANDMARKS])
    return x_coefficients, y_coefficients


def inside(point, polygon):
    x, y = point
    result = False
    for index in range(len(polygon)):
        x1, y1 = polygon[index]
        x2, y2 = polygon[(index + 1) % len(polygon)]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            result = not result
    return result


def interpolate(points, key):
    for (k1, v1), (k2, v2) in zip(points, points[1:]):
        if k1 <= key <= k2:
            return v1 + (v2 - v1) * (key - k1) / (k2 - k1)
    return None


def region(lat, lon):
    if lat < 36.05:
        return "AFRICA" if -6.3 <= lon <= -2.3 else "NEUTRAL"
    border = interpolate(PORTUGAL, lat)
    if border is not None and lon < border:
        return "NEUTRAL"
    border = interpolate(FRANCE, lon)
    if border is not None and lat > border:
        return "NEUTRAL"
    return "SPAIN"


def center(column, row):
    return (ORIGIN[0] + WIDTH * (column + 0.5 * (row % 2)), ORIGIN[1] + 1.5 * RADIUS * row)


def axial(column, row):
    return [column - row // 2, row]


def main():
    x_coefficients, y_coefficients = fit()
    residual = max(math.dist(pixel, (
        x_coefficients[0] * lon + x_coefficients[1] * lat + x_coefficients[2],
        y_coefficients[0] * lon + y_coefficients[1] * lat + y_coefficients[2])) for (lat, lon), pixel in LANDMARKS)
    determinant = x_coefficients[0] * y_coefficients[1] - x_coefficients[1] * y_coefficients[0]

    def affine(lat, lon):
        return (x_coefficients[0] * lon + x_coefficients[1] * lat + x_coefficients[2],
                y_coefficients[0] * lon + y_coefficients[1] * lat + y_coefficients[2])

    def affine_inverse(x, y):
        dx, dy = x - x_coefficients[2], y - y_coefficients[2]
        lon = (dx * y_coefficients[1] - dy * x_coefficients[1]) / determinant
        lat = (dy * x_coefficients[0] - dx * y_coefficients[0]) / determinant
        return lat, lon

    corrections = []
    for (lat, lon), pixel in LANDMARKS:
        estimate = affine(lat, lon)
        corrections.append((estimate, (pixel[0] - estimate[0], pixel[1] - estimate[1])))

    def to_pixel(lat, lon):
        x, y = affine(lat, lon)
        weights = [1.0 / (math.dist((x, y), point) ** 2 + 1e-6) for point, _ in corrections]
        total = sum(weights)
        return (x + sum(w * delta[0] for w, (_, delta) in zip(weights, corrections)) / total,
                y + sum(w * delta[1] for w, (_, delta) in zip(weights, corrections)) / total)

    def to_geo(x, y):
        lat, lon = affine_inverse(x, y)
        for _ in range(8):
            px, py = to_pixel(lat, lon)
            dlat, dlon = affine_inverse(x - px + x_coefficients[2] * 0 + px, y - py + py)
            lat0, lon0 = affine_inverse(px, py)
            lat, lon = lat + dlat - lat0, lon + dlon - lon0
        return lat, lon

    photo = Image.open(PHOTO).convert("RGB")
    photo = photo.resize((int(photo.width * SCALE), int(photo.height * SCALE)))
    pixels = photo.load()
    grid = []
    for row in range(ROWS):
        line = []
        for column in range(COLUMNS):
            x, y = center(column, row)
            if not inside((x, y), BOARD):
                line.append(" ")
                continue
            samples = [pixels[int(x + dx), int(y + dy)] for dx in range(-4, 5, 2) for dy in range(-4, 5, 2)]
            red, green, blue = (sum(sample[i] for sample in samples) / len(samples) for i in range(3))
            lat, lon = to_geo(x, y)
            pink = red > 180 and red - blue > 45 and x > 720 and y > 700
            if (blue > 150 and blue > red + 40) or pink:
                line.append("~")
                continue
            land = region(lat, lon)
            mountain = 0.3 * red + 0.59 * green + 0.11 * blue < 135
            if land == "NEUTRAL":
                line.append("#")
            elif land == "AFRICA":
                line.append("A" if mountain else "a")
            else:
                line.append("^" if mountain else ".")
        grid.append(line)
    # La perspectiva de la foto hace caer el centro de dos casillas del
    # borde oeste de Portugal sobre tierra. Son mar y sin ellas el Atlántico
    # norte queda desconectado del Mediterráneo.
    for cell in [(0, 25), (0, 26)]:
        grid[cell[1]][cell[0]] = "~"

    def nearest(x, y, accept, taken):
        options = [(math.dist((x, y), center(c, r)), c, r)
                   for r in range(ROWS) for c in range(COLUMNS)
                   if accept(grid[r][c]) and (c, r) not in taken]
        return min(options)[1:]

    taken = set()
    cities = []
    for city_id, name, lat, lon, controller, production, port, airfield, mountain in CITIES:
        x, y = to_pixel(lat, lon)
        africa = lat < 36.05
        accept = (lambda cell: cell in "aA") if africa else (lambda cell: cell in ".^")
        column, row = nearest(x, y, accept, taken)
        if math.dist((x, y), center(column, row)) > 1.6 * RADIUS:
            column, row = nearest(x, y, lambda cell: cell == "~", taken)
        taken.add((column, row))
        grid[row][column] = ("A" if africa else "^") if mountain else ("a" if africa else ".")
        cities.append({"id": city_id, "name": name, "position": axial(column, row), "controller": controller,
                       "production": production, "port": port, "airfield": airfield})

    land_codes = ".^aA"
    river_paths = [[to_pixel(lat, lon) for lat, lon in path] for path in RIVERS.values()]

    def crosses(a, b, c, d):
        def side(p, q, r):
            return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
        return side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0

    rivers = []
    for row in range(ROWS):
        for column in range(COLUMNS):
            if grid[row][column] not in land_codes:
                continue
            q, r = axial(column, row)
            for dq, dr in [(1, 0), (0, 1), (-1, 1)]:
                nq, nr = q + dq, r + dr
                ncolumn = nq + nr // 2
                if not (0 <= nr < ROWS and 0 <= ncolumn < COLUMNS) or grid[nr][ncolumn] not in land_codes:
                    continue
                a, b = center(column, row), center(ncolumn, nr)
                if any(crosses(a, b, path[i], path[i + 1]) for path in river_paths for i in range(len(path) - 1)):
                    rivers.append([q, r, nq, nr])

    sea = [(c, r) for r in range(ROWS) for c in range(COLUMNS) if grid[r][c] == "~"]
    box = min(sea, key=lambda cell: math.dist(center(*cell), (95, 820)))
    for offset, (city_id, name, index) in enumerate(CANARIAS):
        column, row = box[0] + 1 + index * 2, box[1] - 1
        grid[row][column] = "."
        cities.append({"id": city_id, "name": name, "position": axial(column, row), "controller": "NATIONALIST",
                       "production": 1, "port": True, "airfield": False})
    strait = nearest(*to_pixel(35.97, -5.45), lambda cell: cell == "~", set())
    output = {
        "note": "Generado por tools/build_map_1936.py. Silueta tomada de la foto del tablero; posiciones aproximadas.",
        "columns": COLUMNS,
        "rows": ["".join(line) for line in grid],
        "legend": {"~": "SEA", ".": "PLAIN", "^": "MOUNTAIN", "a": "PLAIN_AFRICA", "A": "MOUNTAIN_AFRICA",
                   "#": "NEUTRAL", " ": "OFF_BOARD"},
        "sea_zones": {"STRAIT": axial(*strait)},
        "rivers": rivers,
        "cities": cities,
    }
    (ROOT / "data" / "map_1936.json").write_text(json.dumps(output, ensure_ascii=False, indent=1) + "\n")
    print(f"Ajuste: residuo máximo {residual:.1f} px")
    for line in grid:
        print("".join(line))
    if "--preview" in sys.argv:
        from PIL import ImageDraw
        draw = ImageDraw.Draw(photo)
        colors = {"~": (40, 90, 200), ".": (230, 220, 160), "^": (110, 80, 50), "a": (220, 170, 110),
                  "A": (140, 90, 40), "#": (120, 120, 120)}
        for row in range(ROWS):
            for column in range(COLUMNS):
                if grid[row][column] in colors:
                    x, y = center(column, row)
                    draw.ellipse((x - 3, y - 3, x + 3, y + 3), fill=colors[grid[row][column]])
        for q, r, nq, nr in rivers:
            start = center(q + r // 2, r)
            end = center(nq + nr // 2, nr)
            middle = ((start[0] + end[0]) / 2, (start[1] + end[1]) / 2)
            draw.ellipse((middle[0] - 2, middle[1] - 2, middle[0] + 2, middle[1] + 2), fill=(255, 0, 255))
        for city in cities:
            column = city["position"][0] + city["position"][1] // 2
            x, y = center(column, city["position"][1])
            draw.ellipse((x - 6, y - 6, x + 6, y + 6), outline=(255, 0, 0), width=2)
            draw.text((x + 7, y - 6), city["id"], fill=(200, 0, 0))
        photo.save("/tmp/map-1936-preview.png")


main()
