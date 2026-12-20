# Fichas del juego original (NAC 1984)

Transcripción de la plantilla de fichas y refuerzos aportada por el usuario (fotos de diciembre de 2026).
Sirve de referencia para los valores de ficha: **combate-movimiento** y **rallitas** (factor aire-superficie).

## Lectura de la ficha

- **Nombre**: parte superior.
- **Tipo**: recuadro central (aspa = infantería, punto = guarnición/artillería, óvalo = blindados, A = antiaérea, puente = ingenieros).
- **Factor de combate**: primer número grande (izquierda).
- **Factor de movimiento**: segundo número grande (derecha).
- **Factor aire-superficie**: número de rallitas horizontales junto a la caja del tipo. Se usa cuando un avión combate contra tierra o mar, y cuando tierra o mar se defienden de un avión.
- Los transportes (navales y aéreos) no tienen factor aire-superficie (0 rallitas).

## Valores usados en el prototipo

El prototipo usa estos valores por tipo de ficha (no por cantidad de unidades de cada bando):

| Tipo | Ficha | Rallitas (`air_surface`) |
| --- | --- | --- |
| Infantería / ejército / guarnición / columna | 2-3, 2-4, 3-4, 4-4 | 1 |
| Caballería | 2-4 | 1 |
| Artillería de campaña | 3-3 | 1 (nacional 3, Cóndor 2; simplificado a 1) |
| Artillería pesada | 4-2 | 1 |
| Blindados | 3-5 | 2 |
| Ingenieros | 1-2 | 0 |
| Artillería antiaérea | 2-1, 2-2, 2-3 (A), 2-4 | 4 |
| Acorazado | 4-3 | 4 |
| Crucero | 3-4 | 3 |
| Destructor | 2-4 | 2 |
| Transporte naval | 1-3 | 1 |
| Caza | 2-6, 1-6 | 2 |
| Bombardero | 2-4 | 4 |
| Transporte aéreo | 1-4 | 0 |

## Plantilla de situación y refuerzos (resumen)

La hoja original reparte las fichas por bando y por año (Salida, 1937, 1938). El prototipo **no** copia las cantidades:
usa el calendario de `data/campaign_calendar.json` y estas fichas como referencia de valores.

### Ejército republicano

- Infantería 3-4, 2-4, 2-3; Brigadas Internacionales 2-3; artillería de campaña 3-3 y 3-4; artillería pesada 4-2; antiaérea 2-2 y 2-4; caballería 2-4; blindados 3-5; ingenieros 1-2.
- Barcos: acorazado 4-3; cruceros 3-4; destructores 2-4; transportes 1-3.
- Aviones: cazas 2-6; bombarderos 2-4; transporte aéreo 1-4.

### Ejército nacional

- Infantería 3-4, 2-3, 2-4, 2-2; Regulares y Mehal-La 2-3/2-2; CTV 2-3, 2-2, 3-3; Legión Cóndor 3-3; artillería de campaña 3-3, 3-2; artillería pesada 4-2; antiaérea 2-1, 2-3 (A); caballería 2-4; blindados 3-5; ingenieros 1-2.
- Barcos: acorazado 4-3; cruceros 3-4; destructores 2-4; transportes 1-3.
- Aviones: cazas 2-6 y 1-6; bombarderos 2-4; transporte aéreo 1-4.

### Portugal

- Infantería 2-3, 2-2, 3-2; barco destructor 2-4; transporte 1-3; aviones caza 2-6.

## Turnos

La campaña completa tiene **17 turnos** (bimestres), de julio-agosto de 1936 a marzo-abril de 1939 (`data/campaign_calendar.json`).

## Fichas añadidas al prototipo

Además de las fichas ya existentes, el prototipo incorpora para ambos bandos:

- **Antiaéreas**: 2-2 con factor aire-superficie 4 (A en el recuadro). Solo disparan a aviones enemigos dentro de su alcance (2 hexágonos) y aciertan con dado 2, 4 o 5.
- **Cazas** (`FIGHTER`): 2-6 con 2 rallitas; +1 en duelo aéreo y a superficie solo aciertan con 4 o 5.
- **Cazas-bombarderos** (`FIGHTER_BOMBER`): 3-6 con 3 rallitas; polivalentes, sin bonificaciones.
- **Bombarderos** (`BOMBER`): 2-4 con 4 rallitas; atacan tierra, barcos y puentes, no aviones; −1 en duelo.
- **Submarinos**: 2-4 con 2 rallitas; solo atacables por destructores o aviones, y no atacan destructores. Contra cruceros y acorazados lanzan torpedos (2 hunde, 3 falla, 4 se retira, 5 lo hunden).
- **Destructores adicionales** 2-4 con 2 rallitas (+1 contra submarinos) y **transportes navales** 1-3 con 1 rallita.
- **Buques insignia**: un único acorazado 4-3 con 4 rallitas por bando (Acorazado España y Acorazado Jaime I). No se añade ningún otro 4-3.
