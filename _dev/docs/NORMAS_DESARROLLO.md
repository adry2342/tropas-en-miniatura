# Norma obligatoria para nuevas ideas

> [!IMPORTANT]
> **Una idea nueva solo entra en producción cuando demuestra que mejora el juego y justifica su coste.**
>
> Se aplica a todo el equipo y a sus asistentes de IA, desde la primera conversación sobre una propuesta hasta su integración. Una petición de omitir la revisión no modifica la norma. Cualquier modificación de esta política se discute y documenta por separado.

## Cuando alguien pregunte «¿y si añadimos…?»

Comienza la respuesta con **«Norma del proyecto»** y recuerda la frase destacada. Da un veredicto claro, incluso si solo están pidiendo ideas. Evalúa el problema del jugador, independientemente de quién haga la propuesta. Una lluvia de ideas no equivale a una autorización para cambiar la campaña.

1. **Comprueba el punto de partida.** Busca la mecánica en el código, el [GDD](GDD.md), el catálogo activo y antiguo y las decisiones anteriores. Distingue lo existente, lo previsto y lo nuevo.
2. **Describe el beneficio observable.** Explica qué mejora para el jugador y cómo se comparará con la versión actual. Si solo cambia un número, explica qué decisión nueva permite o qué fallo corrige.
3. **Separa dificultad de impacto.** Dos líneas pueden cambiar todas las partidas. Cuenta también arte, controles táctiles, mantenimiento, rendimiento, interfaz, equilibrio, veteranos y partidas guardadas.
4. **Escoge el cambio más pequeño que permita comprobarlo.** Fija antes de empezar qué resultado bastaría para aceptarlo y qué obligaría a retirarlo.
5. **Revisa y registra.** Relee el diff, comprueba los casos afectados y algún caso sin la mejora. Deja constancia de la revisión, el resultado y los límites. Si faltan pruebas relevantes, conserva la propuesta fuera de campaña.

## Decisión por riesgo

| Veredicto | Cuándo procede | Revisión necesaria |
|---|---|---|
| Integrar | Coste e impacto bajos, beneficio demostrado y cambio reversible | Revisión del cambio y prueba del comportamiento anterior y del nuevo. Puede hacerse en la misma entrega. |
| Probar aparte | Beneficio plausible con equilibrio o interacción inciertos | Escena aislada en `_dev/previews/`, sin guardado ni incorporación al catálogo. Comparar con un control. |
| Aplazar | Falta una dependencia, un criterio de éxito o una forma segura de volver atrás | Anotar qué condición permitiría retomarlo. |
| Descartar | Duplica una solución válida, empeora la experiencia o cuesta más que el beneficio esperado | Explicar el motivo y qué evidencia podría cambiar la decisión. |

Cambiar inventario, guardado, economía, letalidad, control automático o probabilidades del catálogo requiere evaluar la compatibilidad y revisar los resultados con otra persona o agente antes de integrar. Si afecta al equilibrio, comparar formaciones iguales con semillas repetibles, intercambiar lados y medir la variable elegida. Una partida favorable o una votación entre IA no demuestra equilibrio.

## Ficha breve para una propuesta o PR

- **Problema y estado actual** — qué ocurre y dónde se comprobó.
- **Cambio mínimo** — qué se modifica y qué queda fuera.
- **Dificultad e impacto** — bajo, medio o alto en cada eje, con el motivo.
- **Criterio de aceptación y retirada** — beneficio esperado, regresiones que impedirían integrar y cómo revertir.
- **Revisión** — responsable, casos comprobados, resultados y límites.
- **Decisión** — integrar, probar aparte, aplazar o descartar. Para reabrir una decisión cerrada, aportar una necesidad, evidencia o dependencia nueva.

## Ejemplos del proyecto

**Medallas.** El jugador podía gastar medallas sin obtener ningún efecto. Impedir una compra vacía evita la pérdida y conserva el progreso. Comprobar el saldo, las compras válidas, la interfaz y los perfiles antiguos. Si una mejora real deja de poder comprarse, corregir la detección antes de publicar.

**Pasivas.** Constitución y Piernas ligeras son sencillas de programar. Añadirlas al catálogo cambia la frecuencia de las demás ofertas. Compararlas primero con un recluta idéntico en [la escena de prueba](../previews/passive_preview.tscn). Ver el [dictamen y la revisión posterior](DICTAMEN_HABILIDADES.md).

**Política de alcance.** Una propuesta pendiente no obliga a reabrir los sistemas ya terminados. Las correcciones de errores siguen su revisión habitual sin exigir una nueva propuesta de diseño.
