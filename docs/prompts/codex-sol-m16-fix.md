# Codex (gpt-6.2-sol) — M16 fix: hallazgos de la revisión

Sigues en el worktree de `feat/m16-niveles` (tu trabajo de M16). Dos revisores independientes revisaron la rama.
Corrige lo siguiente con TDD: primero la prueba que falla, después el arreglo.

## Errores (corregir)
1. **Dron de W4 encerrado en el rack**
   - Dónde: `game/scripts/levels/level_extension.gd:128-133`.
   - Problema: en las secciones 0 y 2 de W4, el dron queda dentro del `ChipPlatform` sólido de 80×176. Ahí no
     muere, atrae a los proyectiles teledirigidos y cuenta en la densidad.
   - Arreglo: colócalo por encima del saliente o fuera del rack.
   - **Prueba genérica** en los 5 niveles: ningún enemigo (ni sus oleadas) arranca solapado con un cuerpo sólido.
     Usa `PhysicsDirectSpaceState2D.intersect_shape` o los rectángulos de las plataformas.
2. **PopUp de W2 pegado a un foso mortal**
   - Dónde: `level_extension.gd:132`.
   - Problema: el PopUp queda a 12 px del borde, y su retroceso devuelve a Byte al foso (`fatal_pits`).
   - Arreglo: muévelo a ≥ 60 px del borde.
   - **Prueba genérica:** ningún enemigo terrestre a menos de 48 px del borde de un foso.
3. **Checkpoint 2 de W5 sobre una corriente y a 1 px de un láser**
   - Problema: Byte reaparece dentro de una corriente y a 1 px de un láser que hace daño.
   - Arreglo: recoloca el checkpoint.
   - **Prueba genérica** en los 5 niveles: ningún checkpoint dentro de una `AirVent`/`WaveZone` ni a menos de
     32 px de un `PortLaser` o de una barra de reglas.
4. **Firewall, fase 3: el puerto cambia sin aviso**
   - Dónde: `firewall_boss.gd:171,256`.
   - Problema: si Byte está en el hueco cuando el puerto pasa de bajo a medio, el ladrillo se rehace encima y le
     hace daño.
   - Arreglo: aviso de 0,4 s antes de cada cambio en la fase 3 (reutiliza `_port_warning`). Además, durante el
     primer 0,25 s tras un cambio, el contacto con el muro solo empuja a Byte fuera del muro, sin hacerle daño.
   - Prueba: Byte de pie en el puerto bajo con y=296 (posición real de pie). Al cambiar a medio, no recibe daño sin
     aviso previo.
5. **Dash**
   - Mantén que el dash hacia arriba gaste el dash aéreo y que no quede velocidad residual hacia arriba.
   - Arreglo: anula `velocity.y` al terminar el dash **solo si el dash iba hacia arriba** (`dash_vector.y < 0`).
     El dash hacia abajo vuelve a caer rápido.
   - Pruebas:
     - un dash hacia arriba desde el suelo marca `air_dash_used`;
     - un segundo dash se rechaza antes de aterrizar;
     - al terminar un dash hacia arriba, `velocity.y == 0` y `|velocity.x| <= speed`;
     - un dash hacia abajo conserva la caída;
     - la altura máxima simulada con `LONG_DASH_DISTANCE` queda por debajo de la pared de 176 px del rack de W4.

## Huecos de pruebas (añadir)
- `test_level_density.gd`:
  - Además del total, cada mundo de W2 a W5 tiene **al menos 1 enemigo aéreo fuera de las arenas por cada sección
    nueva**, para que la cuota no la cubran solo las oleadas.
  - El hueco obligatorio se comprueba también con física real: en un tramo con el empuje anulado (`push = 0` /
    corriente apagada), Byte con saltos y dash no cruza.
- `test_quarantine.gd`:
  - Si la arena se limpia pero no se recoge el paquete, tras reintentar el paquete vuelve a aparecer.
  - Dos `_collect` en el mismo fotograma curan una sola vez.
  - Tocarlo con Byte muerto no hace nada.
- `test_checkpoint_heal.gd`: reconstruye el nivel con `GameState.checkpoint` ya fijado.
  - Los checkpoints anteriores o iguales al de reaparición no curan.
  - Uno posterior cura una sola vez.

## Método
- Suite verde: `bash tools/run-tests.sh --integration` → `RESULTADO: N/N PASS` + `PASS integration`.
- `bash tools/run-e2e.sh` → `PASS e2e`. Si cambias posiciones, ajusta el bot; mantén la semilla y no uses el reloj
  real.
- Añade una línea a "Decisiones M16" de `game/IMPLEMENTACION.md` por cada arreglo.
- Commits pequeños.
- Prohibido:
  - usar `bd`;
  - hacer push;
  - modificar ficheros fuera de este worktree;
  - borrar directorios con rm -rf.
- UN Godot propio a la vez.

## Entrega
Commits, salida literal de suite y e2e, y una línea por hallazgo: arreglado / no aplica (con motivo).
