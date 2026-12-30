# D · Modo Infinito

- **Problema.** En #8 un equipo débil reducía el presupuesto enemigo. El saldo, las vidas y la continuidad dependían de cuándo se cerraba el juego. La orden duplicada quedaba ligada al primer soldado.
- **Cambio mínimo.** Mantener las copias, tres vidas y precios de refuerzo. Presupuesto por enemigo de 900 + 85 × (ronda − 1). Cinco veteranos para iniciar y un provisional gratuito si falta el sexto. El desbloqueo de pruebas completa las vacantes. Continuar solo precisa el archivo de la expedición. Las bajas se pagan al ganar. Las órdenes comparten portadores vivos, uso y descanso. Abandono con confirmación y récord de ronda superada, sin medallas.
- **Dificultad alta** por persistencia, animación y estados intermedios. **Impacto alto** en economía, equilibrio y continuidad. El lector conserva expediciones v1 válidas. Las nuevas usan v2 y el guardado de campaña permanece separado. No hay dependencia de los peligros.
- **Aceptar para revisión** si la ronda final media sube de nivel 1 a 4 y de 4 a 9 en las mismas semillas, sin variar enemigo por equipo. Exigir saldo idéntico tras las tres salidas, una sola resolución por ronda y respaldo que respete la victoria. La prueba de flujo debe ganar al menos tres rondas.
- **Retirar o reajustar** ante inversión de las medias, cobro doble, pérdida de progreso, alteración de la campaña o fallos de pausa.

## Expediciones automáticas

| Nivel inicial | Semilla 23 | Semilla 24 | Semilla 25 | Ronda final media |
|---|---:|---:|---:|---:|
| 1 | 1 | 16 | 5 | 7,33 |
| 4 | 18 | 16 | 14 | 16,00 |
| 9 | 19 | 27 | 19 | 21,67 |

Godot 4.7.2 en Windows. Ejecutar `godot --headless --fixed-fps 12 --disable-render-loop res://_dev/checks/endless_run.tscn -- 23 4` variando semilla y nivel. Se reproducen las seis cartas, se toma la primera mejora ofrecida, se entrena una vez por soldado cuando es posible y se contrata mientras haya saldo. El automático no pulsa órdenes. Algunas ejecuciones precedieron al cambio de refresco de órdenes, comprobado aparte. Se cuentan rondas alcanzadas, mientras que el récord del perfil cuenta las superadas.

La media cumple la condición. La semilla 24 empata en niveles 1 y 4. En la 23 los novatos no superan la primera ronda. Tres muestras por nivel no demuestran que la dificultad inicial sea adecuada ni sustituyen las partidas humanas del GDD §14.

## Comprobaciones y decisión

Codex y agentes de estado y equilibrio revisaron persistencia y economía por separado. Con Godot a 60 FPS fijos, `endless_state` pasó 131 comprobaciones, incluida la ruta con `-- --disco-infinito` en una carpeta temporal vacía, con APPDATA y ENDLESS_QA_DIR apuntando a ella. Se bloquearon el temporal, el principal y la copia por separado. Se dañó el principal tras ganar y se compararon cierre, orden y retirada. También se comprobó el formato anterior, el récord, la compra cancelada y el abandono.

`endless_ui` comprueba cancelar y confirmar el abandono. Con la misma opción de disco verifica que «Guardar y salir» avise y mantenga la pantalla abierta si falla la escritura. `endless_waves` comprueba presupuesto, pausa del sistema, supervivientes heridos, monedas, caídas, portadores de reserva y resolución única. `ordenes_test` comprueba la sustitución en el grupo activo. `full_run` recorre doce rondas de campaña hasta el jefe final con ayuda de entrenamiento. La prueba de flujo endless_run llegó a la ronda 29 con una vida tras 30 intentos. Se ha revisado la formación renderizada a 1280 × 720.

**Decisión.** Probar aparte. Mantener la revisión humana, la prueba en dispositivo físico y la medición de rendimiento pendientes antes de publicar.
