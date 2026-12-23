# Plan de la versión 0.8

Encargo del 23-12-2026. Trabajo autónomo: sin preguntas, hasta publicar. Copia previa: `Documents\COPIA_SEGURIDAD_tropas-en-miniatura_antes_v0.8` (borrarla solo cuando la persona confirme que todo funciona). Rama de trabajo: `v0.8`.

## Qué se pidió
1. **Campo de batalla.** Cuadrícula de 5 filas × 4 columnas, casillas grandes que ocupen gran parte de la pantalla. Tropas al menos tan grandes como en el menú. Perspectiva inclinada como el menú (horizonte, suelo que se aleja), sensación alargada y márgenes con decorado. Se conservan: esconder la barra de reserva al arrastrar y los botones Intendencia y Combatir en el centro. El cartel «DESPLIEGUE» se quita o se mueve.
2. **Ocho mapas** únicos, vivos y con detalles que cambian entre rondas: pradera, nieve, desierto, volcán, laboratorio tóxico, vacío dimensional, ciberpunk (sin el azul típico) y uno de agua inventado. Sin objetos raros en las esquinas.
3. **Especialidades completas**: 7 oficios × 4 rangos funcionando, con textos de qué hace y cómo se desbloquea cada uno. Base: el Word (`_dev/shots/documento_habilidades.txt`). El Infiltrado debería poder aparecer detrás de las filas enemigas. El Saboteador debería mejorar con trampas. Lo inviable se cambia por algo mejor.
4. **Aspecto de los especialistas**: detalles también en el cuerpo. Notas actuales: Soldado 7, Doctor 6, Radioperador 8, Mecánico 6, Infiltrado 4 (turbante), Vigía y Saboteador demasiado parecidos (las gafas del Saboteador sobran).
5. **Marco del árbol**: probar otra cosa que no sea madera ni el marco común.
6. **Balance ya decidido**: bazuca 45, pistola 360/270, subfusil 5, botiquín 20 %. Corregir cuchillo con mira telescópica.
7. **Publicar v0.8.0**: commits, push, release con exe, apk, Linux, zip y SHA256SUMS, capturas nuevas en `docs/img`, README, CHANGELOG y GDD.

## Reparto
Opus 5.6 high: código. Gemini high: juicio y diseño. Codex astra 6.3 medium: diseño, animación y viabilidad. Cada grupo se discute por separado y luego junto. Si no hay acuerdo, se busca una alternativa o no se implementa.

## Progreso
- [x] Copia de seguridad y rama `v0.8`; lo anterior guardado en dos commits.
- [x] Tablero 5 × 4 en perspectiva, tropas de 100 px, jefe ×1,5 dibujado (cuerpo igual), orden por profundidad, partidas antiguas migradas, barra de ejército de una fila, cartel retirado, radar por casillas, tutorial y simuladores adaptados.
- [x] Clase `Biome` y pradera como mapa de referencia.
- [x] Los ocho mapas, con los arreglos del juicio de Gemini (casillas, radar, tormenta, carteles y bandos).
- [x] Aspecto de los siete especialistas y blíster del árbol.
- [x] Siete especialidades con sus rangos. Las cifras finales están en [OFICIOS_V08.md](OFICIOS_V08.md); la tabla de abajo es la propuesta inicial.
- [x] Pruebas completas, revisión final de código (campo encajado con cualquier escala de interfaz) y publicación.

## Decisiones tras los cuatro consejos (Gemini y Codex, mapas y oficios)
**Campo.** Acuerdo en 5 × 4, horizonte alto, trapecios suaves, orden por profundidad y cartel eliminado. Gemini pedía figuras de 92-96 px y Codex aceptaba 104: quedan en 100. La barra de ejército baja de 154 a 75 px para no tapar la fila cercana (propuesta de Gemini). El jefe se dibuja ×1,5 y conserva el cuerpo de antes (Codex separó escala visual y física).

**Mapas.** Ocho, barajados por partida, dos rondas cada uno con cambio de hora o de tiempo en la segunda. Con tres rondas por mapa muchas partidas solo enseñarían tres mapas. Suelo jugable de contraste bajo; nada de bultos dentro de `Biome.FLOOR`.

**Especialidades.** Rangos I-IV acumulativos y solo para el jugador. Costes 3/5/8/12. Las cifras se ajustan con `balance_sim` (techo: +30 puntos de victoria con una sola tropa frente al 48 % del control).

| Oficio | Base | I | II | III | IV |
|---|---|---|---|---|---|
| Soldado | cada impacto suprime 1,5 s | 2 s | el suprimido hace −6 de daño | si cae un enemigo que él mató o tenía suprimido, él y el aliado más cercano (200 px) ganan +12 de cadencia 3 s, sin acumular | con menos del 35 % de vida, una vez: escudo del 12 % para él y hasta dos aliados a 220 px |
| Doctor | cura 6 % cada 4 s a 220 px; estabiliza una vez | +15 de curación | la cura limpia veneno y supresión antes de curar | un segundo herido recibe la mitad de la cura | estabiliza con el 35 % y el rescatado recibe la mitad de daño 0,8 s |
| Radioperador | radar, marca +15, artillería a los 6 s | cuántos hay en cada franja | casillas exactas | arma y oficio | nombre, nivel y vida; primera marca a 0,5 s; artillería a 4,5 s y radio 70 |
| Vigía | guardia tras 1,2 s quieto | 1 s | conserva la guardia 0,8 s al moverse | la reacción frena −35 de movilidad 1,5 s | contra marcados o suprimidos la reacción hace +20 de daño y vuelve a los 0,25 s |
| Infiltrado | nadie le apunta los primeros 1,5 s si hay otro aliado (se rompe al atacar) | +15 de daño a quien apunta a otro | +35 de movilidad 2,5 s al empezar | con menos del 35 % de vida, una vez: humo, 1 s sin ser objetivo y salto de 70 px atrás | **empieza detrás de las filas enemigas**: casilla libre más atrasada de su misma fila, aviso de 0,5 s en el suelo, escudo del 12 % 2,5 s |
| Saboteador | el enemigo más peligroso pierde 25 de cadencia y 15 de precisión 3,5 s desde su primer ataque | 5 s y ese enemigo recibe +10 de daño | un cepo gratis | una mina gratis; cepos, minas, cables y cebos hacen +30 % y frenan −25 de movilidad 2 s | dos enemigos; su primera recarga tarda +60 % (máx. +2 s); a un arma blanca le bloquea el primer golpe 1,2 s |
| Mecánico | escudo del 8 % al aliado más cercano; el del jugador trae además una torreta de juguete | torreta con más vida que se repara | torreta blindada que explota al caer | se convierte en un mini tanque teledirigido | escudo del 12 % al empezar, disparos que frenan y torreta de emergencia una vez |

Frenos: escudo total ≤ 25 % de la vida; un solo Estabilizar por aliado y combate; máximo 3 artefactos de suelo iniciales por Saboteador; 3 s sin poder volver a quedar clavado tras un cepo o un cable; las invocaciones no cuentan como bajas ni alargan el combate.

Descartado del Word: habilidades doradas manuales, catálogo nuevo de pasivas, elegir a mano el sabotaje, vehículos tripulados y letalidad por suerte. Obligan a pausar un combate automático o a rehacer todo el equilibrio.

**Marco del árbol.** Los dos eligieron el blíster de juguete: cartón impreso con percha, burbujas de plástico y huecos vacíos para lo que falta.

**Aspecto.** Cada oficio se reconoce por la silueta (cabeza, espalda y cintura) y conserva el color del bando.
