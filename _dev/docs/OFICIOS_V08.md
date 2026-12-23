# Oficios v0.8: cifras finales y medición (2026-12-23)

`balance_sim --casos=spec:X --rango=N --llevan=1 --nivel=4`, 240 peleas por caso (4 semillas × 60, error típico ≈ ±3 puntos; ≈ ±4,5 entre dos casos).
Solo una de las cuatro tropas lleva el oficio. Control: **48,3 %**. Techo del encargo: +30 → **78,3 %**.

| Oficio | Base | I | II | III | IV | IV − control |
|---|---|---|---|---|---|---|
| Soldado | 72,1 | 71,7 | 74,2 | 75,0 | 78,3 | +30,0 |
| Doctor | 61,2 | 62,5 | 62,5 | 66,2 | 67,1 | +18,8 |
| Radioperador | 72,9 | 72,9 | 72,9 | 72,9 | 75,4 | +27,1 |
| Vigía | 56,6 | 57,1 | 61,2 | 74,2 | 74,2 | +25,9 |
| Infiltrado | 52,9 | 60,5 | 57,5 | 63,3 | 70,4 | +22,1 |
| Saboteador | 57,9 | 66,7 | 71,2 | 74,6 | 78,3 | +30,0 |
| Mecánico | 65,4 | 65,8 | 67,1 | 73,3 | 72,1 | +23,8 |

Saboteador I–IV se midió aparte tras bajar el daño recibido de +8 a +5 (con +8 daba 80,0 en el IV). Son las mismas cuatro semillas.
Bajadas entre rangos, todas dentro del margen: Infiltrado II (−3,0), Mecánico IV (−1,2) y Soldado I (−0,4).

## Campaña (`wave_sim`, 120 peleas por ronda)
| Ronda | Antes | Después |
|---|---|---|
| 8 | 100,0 % (vida 0,720) | 98,3 % (0,713) |
| 15 | 99,2 % (0,665) | 99,2 % (0,662) |
| 25 | 86,7 % (0,405) | 87,5 % (0,385) |

Usa los rangos del perfil de desarrollo (Soldado, Doctor y Vigía en I). «Después» incluye también los cambios ajenos que ya estaban en el proyecto.

### Pelotón entero de especialistas
Las seis tropas de Nv. 5 o más llevan un oficio distinto (`wave_sim --oficios=… --rango=N`, 48 peleas por caso, error típico ≈ ±6 puntos).

| Ronda | Sin oficios | Rango 0 | Rango IV |
|---|---|---|---|
| 27 | 91,7 % (vida 0,41) | 91,7 % (0,45) | 95,8 % (0,46) |
| 34 | 66,7 % (0,26) | 72,9 % (0,27) | 83,3 % (0,42) |

Juntos no se disparan: comprar los seis árboles enteros se nota al final de la partida y no regala la campaña.

## Cifras finales (rangos acumulativos, solo del jugador)
| Oficio | I | II | III | IV |
|---|---|---|---|---|
| Soldado | supresión de 2 s | el suprimido hace −6 de daño | si cae un enemigo suyo o suprimido, +12 de cadencia 3 s a él y al aliado más cercano (200 px) | con menos del 35 % de vida, una vez: escudo del 12 % a él y a dos aliados (220 px) |
| Doctor | +30 de curación | la cura limpia veneno y supresión | cura también al segundo más herido, al 70 % | estabiliza con un 45 % (58,5 % con el rango I) y el rescatado recibe la mitad de daño 0,8 s |
| Radioperador | recuento por franjas | casillas exactas | arma y oficio | nombre, nivel y vida; primera marca a 1 s (antes 2 s); artillería a 5,5 s (antes 6 s) |
| Mecánico | torreta con un tercio más de vida que se repara (3 %/s) | 20 de armadura y explota al caer (22 de daño, 65 px) | **mini tanque**: mismo cañón y blindaje, avanza; un cuarto menos de vida | escudo del 10 %, disparos que frenan (−15 de movilidad) y torreta de emergencia una vez |
| Infiltrado | +25 de daño a quien apunta a otro | +35 de movilidad 2,5 s al empezar | con menos del 35 % de vida, una vez: 1 s sin ser objetivo y salto de 70 px atrás | **empieza detrás de las filas enemigas**, con escudo del 12 % 2,5 s; no le apuntan 3,5 s aunque ataque |
| Vigía | guardia en 0,8 s | conserva la guardia 0,8 s al moverse y +15 de precisión (antes +10) | la reacción frena −35 de movilidad 1,5 s y ya no se pierde si no podía disparar | contra marcados o suprimidos, +30 de daño y vuelve a los 0,25 s |
| Saboteador | sabotaje de 4,5 s y ese enemigo recibe +5 de daño | un cepo gratis (8 de daño, 0,6 s clavado) | una mina gratis (12 de daño); sus trampas hacen +15 % y frenan −20 de movilidad 1,5 s | un segundo enemigo con la mitad de efecto y de tiempo; primera recarga +30 % (máx. +2 s) o primer golpe bloqueado 0,6 s |

Torreta (`field_turret.gd`, `LEVELS`): 2,6 de daño, 1,4 disparos/s y 215 px en todos los niveles. Vida respecto al dueño: 30 %, 40 %, 40 % y tanque 30 %.

## Decisiones
- El tope del 25 % es solo para escudos de especialidad; «Segunda piel» conserva el suyo de 40.
- Tras un cepo o un cable, cualquier tropa pasa 3 s sin volver a quedar clavada.
- Las trampas de habilidades ocupan primero el cupo de 3 artefactos iniciales.
- Los rangos I–III del Radioperador solo mejoran el radar: en combate dan lo mismo que la base.
- El rango IV del Vigía necesita marcados o suprimidos: con un Vigía solo no cambia nada (74,2 → 74,2).
- La limpieza del Doctor II no cambia nada en esta medición (62,5 → 62,5), seguramente porque aquí casi no hay veneno ni supresión enemiga.
- El tanque gana sobre todo por avanzar, no por pegar más; por eso no sube de daño.
- El Saboteador IV con dos sabotajes enteros daba un 88 %; de ahí la mitad para el segundo.
- Desbloqueos: Mecánico al derrotar al 2.º Jefe de Sector y Saboteador al 3.º. Los hitos antiguos siguen valiendo.

Repetir con otras cifras: `--cambio=rango.saboteador.4.sabotaje.second=0.3` o `--cambio=maquina.3.health=0.5`.
