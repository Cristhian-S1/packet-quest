# Packet Quest: La Red Rota

Juego de cinco mundos (M0–M11) en **Godot 4.7.2**, con GDScript tipado y renderer Compatibility. Gráficos procedurales, sin recursos externos ni complementos. Resolución lógica 640×360, ventana 1280×720, escala entera y filtro nearest.

## Jugar

Importa `game/project.godot` en Godot 4.7.2 y pulsa **F6** en `Main.tscn` o **F5** para ejecutar el proyecto. En el menú, elige **Jugar**; navega los botones con flechas o cruceta y confirma con Enter o A/Cruz.

Desde la raíz del repositorio, en PowerShell:

```powershell
$godot = 'C:/Users/alumnos.LAPTOP-LGABPBVS/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe'
& $godot --path game
```

Recorre Red Local, supera sus cuarentenas y conecta la ruta de tres nodos para entrar al Router. Derrota al jefe y recoge su núcleo ámbar para guardar la victoria. Los checkpoints curan 1 PV al activarlos por primera vez. Las cuarentenas dejan paquetes de reparación de 1 PV al terminar sus oleadas.

## Controles

| Acción | Teclado | Mando |
|---|---|---|
| Mover | A/D, ←/→ | Stick izquierdo, cruceta horizontal |
| Apuntar arriba/abajo | W/S, ↑/↓ | Stick izquierdo vertical |
| Saltar; soltar para salto corto | Espacio, Z | A / Cruz |
| Disparar automáticamente al mantener | J, X | X / Cuadrado |
| Dash direccional | K, Shift | B / Círculo |
| Firewall frontal | L, C | LB / L1 |
| Fijar posición y apuntar en ocho direcciones | I, V | RB / R1 |
| Interactuar a 24 px | E | Y / Triángulo |
| Cambiar arma | Q | Select / Back |
| Pausar / continuar | Esc | Start |
| Pantalla completa (también en Opciones) | F11, Alt+Intro | — |

En pantalla completa el juego mantiene la escala entera: en una pantalla de 2560×1600 se dibuja a ×4 (2560×1440) en lugar de ×2, con textos y efectos más nítidos. `settings.fullscreen` es opcional en el guardado: las partidas anteriores cargan en ventana.

El dash recorre 72 px en 0,18 s, protege durante 0,15 s y se recarga en 0,6 s. Hay un dash aéreo por salto. El firewall impide disparar, reduce la velocidad a la mitad y solo bloquea proyectiles que llegan por delante. Q alterna entre las 2 armas equipadas (Paquete, Ráfaga triple o Ping).

En el puzle, E gira la flecha del nodo más cercano. El terminal verde **REINICIAR** restaura los tres nodos y cierra la puerta. La solución es **derecha, arriba, derecha**. El nodo superior se alcanza saltando; las pistas suaves se activan tras 60 segundos en la sala.

## Hitos y archivos

Las dimensiones de la tabla describen los hitos originales. Los recorridos actuales se detallan en [Niveles](../docs/04-niveles.md).

| Hito | Implementación |
|---|---|
| M0 | `project.godot`: 12 acciones de entrada, ocho capas, 60 Hz; cuatro autoloads en `scripts/autoload/`. |
| M1 | `Player.tscn`, `player.gd`, vida/hitbox/hurtbox, arma Resource y pools: 24 proyectiles propios + 128 enemigos. |
| M2 | `PopUp.tscn`, `NetworkWorm.tscn`, estados de aviso/ataque/recuperación, daño y fragmentos de caché. |
| M3 | `World1Level1.tscn`: 2720 px, secciones S1–S4, hueco de 96 px, cable móvil, checkpoints y núcleo oculto. |
| M4 | `RoutePuzzle.tscn`, `PuzzleNode.tscn`, `Door.tscn`, ruta visual, reinicio y puerta en x=2720. |
| M5 | `RouterBoss.tscn`: 60 PV, dos fases, anillos/estampida/láser, pausa invulnerable de 2,4 s, tarjeta y barra. |
| M6 | Menú, HUD, pausa, muerte con progreso, reintento, núcleo final, victoria y guardado validado. |

```text
game/
  project.godot
  scenes/       40 escenas con hijos construidos en _ready
  scripts/      autoload, components, data, player, enemies, levels,
                objects, puzzles, bosses, ui, main
  resources/    arma Paquete y dos fases del Router en .tres
  assets/       directorios vacíos; fuente incorporada de Godot
  tests/        runner de doce pruebas, suite de integración y capturas
  validation/   logs y capturas generadas por el propio motor (.gdignore)
  IMPLEMENTACION.md
```

## Pruebas y validación

Desde la raíz del repositorio, con la variable `$godot` anterior:

```powershell
& $godot --headless --path game --import
& $godot --headless --path game --quit
& $godot --headless --path game -s res://tests/test_runner.gd
& $godot --headless --path game --quit-after 300
```

El runner imprime PASS/FAIL por prueba y termina con código **0** al pasar todas, o **1** ante fallos. Comprueba vida, ruta, fases, guardado válido/corrupto y carga e inicialización de todas las escenas. Usa archivos `user://test_*.json`, independientes de la partida real, y los elimina al terminar.

Prueba adicional con física y acciones de entrada:

```powershell
& $godot --headless --path game -s res://tests/test_integration.gd
```

Incluye InputMap físico, disparos reales contra un enemigo, cadencia de 8/s, distancia del dash, salto variable, coyote, buffer, hueco, escudo frontal/trasero, invulnerabilidad, vacío, reciclado del pool, transporte en plataforma móvil, interacción del puzle, transición a la arena, muerte/reintento, enemigos fuera de pantalla, ataques A/B/C, periodo del anillo y derrota → recoger núcleo → guardar → victoria.

Capturas reproducibles con ventana y renderer real (se cierra automáticamente):

```powershell
& $godot --path game -s res://tests/capture_preview.gd
```

## Guardado y decisiones del prototipo

`user://save.json` usa el esquema versión 1 de `07-modelos.md`, con escritura temporal y reemplazo. Un archivo ausente, JSON roto o estructura incompatible devuelve valores iniciales. Los núcleos tienen identificadores persistentes para impedir duplicarlos al reintentar. Los checkpoints permanecen durante la sesión; **Jugar** inicia el recorrido conservando núcleos, estadísticas y niveles completados.

El nivel 1-1 mide **4080 px**, con suelo en y = 304, sala de puzle en x = 3600 y jefe en una escena aparte. Las plataformas del Router están en y = 256. La tercera plataforma de S2 forma un desembarco elevado para enseñar salto y dash.

Se han elegido los tiempos no fijados por el diseño: láser activo 0,45 s; estampida activa 0,84 s, paquetes cada 0,21 s; recuperación base 0,20 s, reducida un 20 % en F2. En F1 el anillo respeta tres segundos entre emisiones dentro de la precisión de un tick físico; F2 mantiene la secuencia A/C/B y sus avisos completos. Al cruzar 50 % durante ACTIVE se termina ese ataque antes de la transición.

El Gusano usa un Area2D raíz con Path2D/PathFollow2D internos. Las siluetas y animaciones se dibujan por código. Las opciones `screen_shake`, `reduce_flashes` y `assist_mode` del guardado ya se respetan.

No se ha hecho el playtest con cinco personas ni se certifican 60 FPS gráficos con 100 balas en hardware objetivo. Las pruebas automáticas y las capturas no sustituyen esa evaluación de dificultad y rendimiento.

## M7 · Taller de Mejoras y Mapa de la red

- **Menú → Mapa de la red** muestra Red Local, Wi-Fi, Firewall, Servidor y Centro de datos. Cada victoria desbloquea el mundo siguiente hasta llegar al centro de datos.
- **Taller:** gasta núcleos de datos en 7 mejoras (`resources/upgrades/*.tres`). Las armas (Ráfaga triple, Ping) se equipan en 2 ranuras; las pasivas (Firewall reforzado, Marcador, Ralentizador) en 1 ranura; Más vida y Dash extendido son permanentes.
- La lógica está en `scripts/progression/progression.gd` (pura, probada en `tests/test_progression.gd`) y los datos en `scripts/data/catalog.gd`.

## M8 · Mundo 2 Wi-Fi

Vence al Router Furioso y recoge su núcleo para desbloquear Wi-Fi. En el mapa, usa **← / →** con el foco en **Entrar** para elegir un mundo disponible. Usa **↓** para pasar a Taller y Menú.

- **Zona de cobertura (2-1).** Salta entre plataformas sin salir del alcance del router. Los tres fosos largos se cruzan con el impulso de la onda activa. Hay dos núcleos de datos.
- **Spyware.** Se camufla como núcleo, se revela cuando te acercas y avisa antes de saltar. Puedes dispararle desde que se revela.
- **Reparar cables.** Dispara a las piezas para girarlas. Ponte debajo de una pieza y salta para acertar en las filas superiores. Interactúa con **↻ Reiniciar** para restaurar la disposición original.
- **Reina Wi-Fi.** Tiene 90 PV y tres fases. Acércate a un repetidor y pulsa **E** (o **Y / Triángulo**) para activar una cúpula durante tres segundos. Al vencer a la Reina, puedes seleccionar Firewall en el mapa.

Desde la raíz del repositorio, ejecuta la suite completa y las pruebas de 300 frames:

```powershell
bash tools/run-tests.sh --integration
& $godot --headless --path game --fixed-fps 60 --quit-after 300 res://scenes/levels/World2Level1.tscn
& $godot --headless --path game --fixed-fps 60 --quit-after 300 res://scenes/bosses/WifiQueenBoss.tscn
```

Regenera ambas capturas con el renderer Compatibility:

```powershell
& $godot --path game -s res://tests/capture_preview.gd -- --m8
```

[Zona de cobertura](../docs/capturas/level2.png) · [Reina Wi-Fi](../docs/capturas/boss2.png)

## M9 · Mundo 3 Firewall

Vence a la Reina Wi-Fi y selecciona **Firewall** con **← / →** en el mapa.

- **Muro de reglas (3-1).** Rodea a los enemigos blindados para disparar por detrás. Cruza los láseres cuando se abran y usa salto con dash para superar el foso. Después del primer checkpoint, las plataformas te dan acceso a los huecos más altos de la barra.
- **Filtro de paquetes.** Acércate a **PASAR** o **BLOQUEAR** y pulsa **E** (o **Y / Triángulo**). Solo pasan los triángulos verdes y azules. Puedes cometer hasta dos fallos en diez paquetes. Usa **↺ Reiniciar** para volver a empezar.
- **Firewall Corrupto.** Tiene 120 PV. Usa las plataformas para disparar por el puerto abierto y esquiva los barridos por los huecos. En la última fase, cada disparo a un ladrillo empuja el muro hacia atrás. La victoria guarda el progreso y devuelve a Byte al mapa con **Servidor** disponible.

```powershell
bash tools/run-tests.sh --integration
& $godot --headless --path game --fixed-fps 60 --quit-after 300 res://scenes/levels/World3Level1.tscn
& $godot --headless --path game --fixed-fps 60 --quit-after 300 res://scenes/bosses/FirewallBoss.tscn
& $godot --path game -s res://tests/capture_preview.gd -- --m9
```

[Muro de reglas](../docs/capturas/level3.png) · [Firewall Corrupto](../docs/capturas/boss3.png)

## M10 · Mundo 4 Servidor

Vence al Firewall Corrupto, selecciona **Servidor** con **← / →** en el mapa y pulsa **Entrar**.

- **Sala de servidores (4-1).** Los ascensores y las corrientes verticales elevan a Byte a los racks. Salta con la corriente horizontal para cruzar el foso largo. Hay dos núcleos de datos.
- **Troyano.** Sus portales generan Pop-ups mientras siga vivo. Acaba primero con el Troyano para cerrar el portal.
- **Contraseñas lógicas.** Busca los cuatro pósteres y pulsa **E** (o **Y / Triángulo**) en cada ranura para cambiar su símbolo. Usa cada símbolo una vez. Cuando se abra la compuerta, sigue caminando hacia la derecha.
- **Troyano Real.** Tiene 150 PV y tres fases. Dispara cuando el cofre esté abierto. En la segunda fase, elimina a los Pop-ups para extender la apertura. En la tercera, el destello cian identifica al cofre real al inicio del ciclo. La victoria desbloquea **Centro de datos** en el mapa.

```powershell
bash tools/run-tests.sh --integration
& $godot --headless --path game --fixed-fps 60 --quit-after 300 res://scenes/levels/World4Level1.tscn
& $godot --headless --path game --fixed-fps 60 --quit-after 300 res://scenes/bosses/TrojanBoss.tscn
& $godot --path game -s res://tests/capture_preview.gd -- --m10
```

[Sala de servidores](../docs/capturas/level4.png) · [Troyano Real](../docs/capturas/boss4.png)

## M11 · Mundo 5 Centro de datos

Vence al Troyano Real, selecciona **Centro de datos** en el mapa y pulsa **Entrar**.

- **Centro de datos (5-1).** Usa las corrientes de aire para alcanzar las repisas altas. Encadena cobertura, saltos con onda, nubes y láseres. Busca un núcleo tras el hueco de los puertos y el otro sobre la nube del segundo tramo mixto nuevo.
- **Bot DDoS.** Las marcas rojas anticipan el abanico que apunta a Byte. Sus proyectiles son rosas.
- **Prioridad de tráfico.** Pulsa **E** (o **Y / Triángulo**) en los interruptores de mayor a menor urgencia. Puedes usar **↺** para reiniciar. Cuando se abra la compuerta, camina hacia el extremo derecho.
- **Malwarex.** Tiene 200 PV y cambia de fase al 75 %, 50 % y 25 %. Esquiva por los huecos de los cables y de la regla. En la tercera fase, conecta tres nodos para quitar los escudos. En la última, el suelo seguro queda a la izquierda.
- **Final.** La victoria abre el epílogo y los créditos con el saldo de núcleos, las muertes y el tiempo de partida. **Nueva partida** inicia Red Local con los ajustes actuales.

~~~powershell
bash tools/run-tests.sh --integration
& $godot --headless --path game --fixed-fps 60 --quit-after 300 res://scenes/levels/World5Level1.tscn
& $godot --headless --path game --fixed-fps 60 --quit-after 300 res://scenes/bosses/MalwarexBoss.tscn
& $godot --path game -s res://tests/capture_preview.gd -- --m11
~~~

[Centro de datos](../docs/capturas/level5.png) · [Malwarex](../docs/capturas/boss5.png) · [Créditos](../docs/capturas/credits.png)

## M13 · Arte procedural y animación

La galería compara poses de Byte, avisos y derrotas de enemigos, todas las fases de los jefes y los cinco escenarios. [Antes](../docs/capturas/m13/antes/) · [Después](../docs/capturas/m13/despues/)

```powershell
& $godot --path game --fixed-fps 60 -s res://tests/capture_preview.gd -- --m13-after
```

## M16 · Cuarentenas y recorrido ampliado

Cada nivel crece un 50 % y tiene dos cuarentenas obligatorias y tres tramos nuevos. El dron
de Phishing y el Bot DDoS patrullan los cinco mundos. Los puertos del Firewall rotan entre
tres alturas en F1 y alternan bajo y medio en F3. El HUD muestra la tecla configurada para
cambiar de arma al equipar dos en el Taller.

```powershell
bash tools/run-tests.sh --integration
bash tools/run-e2e.sh
& $godot --path game --fixed-fps 60 -s res://tests/capture_preview.gd -- --m16
```

[Capturas de M16](../docs/capturas/m16/)

## Efectos visuales (iluminación, bloom y partículas)

- El juego se dibuja a la resolución de la ventana (`stretch/mode = canvas_items`) con la misma lógica de 640×360: texto, luces y partículas se ven nítidos y el pixel art conserva su escala entera.
- El autoload `VisualFX` (`scripts/autoload/visual_fx.gd`) añade dos pasadas de pantalla:
  - `shaders/world_light.gdshader` (capa 5, bajo el HUD): luz ambiente, luz de Byte, reflejo de color de los neones cercanos, viñeta y una aberración cromática leve. Los colores brillantes se tratan como emisivos y no se oscurecen, así que la legibilidad por color se mantiene.
  - `shaders/final_bloom.gdshader` (capa 128): bloom de neón y grano fino sobre toda la imagen.
- Partículas: chispas al impactar balas y al bloquear con el firewall, explosión con destello y humo al destruir enemigos y jefes, polvo al saltar, aterrizar y hacer dash, y motas flotando en el aire. Byte proyecta una sombra que se atenúa con la altura y se aplasta al aterrizar.
- **Reducir destellos** baja el bloom y el número de partículas, congela el grano y quita la aberración.
- En modo headless `VisualFX` no crea nada, así que las pruebas siguen siendo deterministas.

## Crecimiento de Byte y gusanos voladores

- **Paquetes de expansión** (chip ámbar con flecha, `scripts/objects/expansion_packet.gd`): cada nivel tiene dos, flotando a la altura de un salto (uno al empezar y otro al salir de la segunda cuarentena). Hacen crecer a Byte: **BYTE → KILOBYTE → MEGABYTE**.

| Tamaño | Escala | Daño | Al recibir un golpe |
|---|---:|---:|---|
| BYTE | ×1 | ×1 | Pierde 1 PV |
| KILOBYTE | ×1,3 | ×1,5 | Vuelve a BYTE sin perder vida |
| MEGABYTE | ×1,6 | ×2 | Vuelve a KILOBYTE sin perder vida |

- En MEGABYTE, un paquete recarga el firewall. El tamaño se conserva del nivel al jefe y se pierde al morir o al empezar otra partida (`GameState.byte_size`, no se guarda en disco). El HUD muestra el tamaño actual en lugar de «BYTE».
- El cuerpo de colisión no cambia: Byte cabe por los mismos huecos en cualquier tamaño. Las balas crecen con él.
- **Gusanos voladores:** los gusanos (normales y blindados) vuelan con alas a 80 px sobre su punto de colocación, con un vaivén de 7 px. Un salto normal pasa por debajo sin tocarlos; se les dispara apuntando arriba o en diagonal. Si ven a Byte (a menos de 200 px y sin terreno en medio) le disparan un paquete dirigido cada ~1,9 s; al recibir daño siguen soltando dos paquetes en arco, ahora desde el aire.
- Prueba: `tests/test_growth.gd`.

## Música

- La música es procedural (`scripts/audio/music_synth.gd`), en estilo electrónica retro: bombo con sidechain, palmas, charles, bajo de octavas, arpegios, colchón de sierras y melodía con eco.
- Se puede sustituir por un archivo propio en `assets/music/fondo.ogg|mp3|wav`, que queda fuera de git (ver `assets/music/LEEME.md`).
