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
