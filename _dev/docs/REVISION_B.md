# B · Entrada al combatir

- Problema. Repetir la animación al recolocar interrumpe los ajustes. El prototipo revela rivales antes de guardar y pierde la pausa de Android.
- Cambio mínimo. Entrada común de un segundo, sombra de contacto, fase y casillas guardadas antes de revelar. Ante un error se sigue planificando. La pausa se entrega al acabar.
- Dificultad media por el orden de las señales. Impacto alto en reanudación, bajo en equilibrio. Se conserva el formato de campaña.
- Aceptar si mover no dispara entradas, el doble toque inicia una sola batalla, Android deja el menú abierto y recargar durante la entrada resuelve la interrupción. Retirar si se puede espiar o si se mueve una unidad antes del menú.
- Revisión de Codex en Windows con Godot 4.7.2. deployment_test pasó, incluido --disco-entrada con APPDATA y ENTRY_QA_DIR iguales en una carpeta temporal vacía. También pasaron minimoto_test, el tutorial con renderizado y full_run de 12 rondas hasta el jefe final. Android simulado mediante notificación. Pendiente de teléfono real y revisión de integración.
