# Codex (gpt-6.2-sol) — M16: ajustes del playtest (Firewall, checkpoints, niveles más largos y con más enemigos)

Worktree del repo Packet Quest (Godot 4.7.2, GDScript tipado). Lee `game/README.md`, `game/IMPLEMENTACION.md`,
`docs/04-niveles.md`, `docs/05-enemigos-y-jefes.md` y las specs por mundo `docs/13`–`docs/16`.

## Qué dijo quien jugó (resumen)
1. En el Firewall solo se abre la parte central y casi no se le puede pegar.
2. Los fenómenos de cada mundo (ondas que empujan en W2, corrientes en W4, la mezcla de W5) casi no se usan: los mapas
   son cortos y no hacen falta para avanzar.
3. Hay muy pocos enemigos terrestres y casi ningún aéreo por nivel.
4. El checkpoint te cura entero (Byte tiene 3 PV y `checkpoint.gd:23` cura 3), así que se puede pasar un nivel sin
   matar a nadie, solo corriendo de checkpoint en checkpoint.

## Diseño decidido (no reabrir)
### A. Firewall (`scripts/bosses/firewall_boss.gd`)
- Fase 1: el puerto abierto **rota bajo → medio → alto** (no solo el central). El bajo se alcanza disparando en
  horizontal desde el suelo, el medio desde las plataformas de y=256 y el alto saltando o apuntando arriba.
  Abierto 1,6 s de cada ciclo de 2,8 s, con el aviso actual de 0,4 s.
- Fase 3: el puerto alterna bajo/medio en vez de quedarse fijo en el centro. Ajusta el hueco seguro del muro
  (`_wall_contact`) para que siga coincidiendo con el puerto abierto.
- Hurtbox del núcleo: alto = `PORT_SIZE` + 16 px de margen.
- Mide el tiempo para vencerlo con el Paquete disparando sin fallar solo cuando hay un puerto abierto. Si pasa de
  90 s, baja `MAX_HEALTH` hasta quedar entre 60 y 90 s y anota la cifra.
- El puerto abierto debe leerse claro: brillo o contorno. Con `reduce_flashes`, contorno fijo.

### B. Checkpoints y curación
- Activar un checkpoint por primera vez cura **+1 PV**, sin pasar del máximo (constante `CHECKPOINT_HEAL := 1.0`).
- Reaparecer tras morir sigue como ahora.
- Cada arena de cuarentena (apartado C) suelta al limpiarse un **paquete de reparación** de +1 PV que hay que recoger.
  Es la fuente principal de vida.

### C. Arenas de cuarentena (componente reutilizable)
- `scripts/objects/quarantine_arena.gd` (`class_name QuarantineArena`).
- Al entrar Byte, se cierran barreras a ambos lados y salen oleadas de enemigos.
- Al limpiar la última oleada se abren las barreras y aparece el paquete de reparación.
- Si Byte muere dentro, la arena se reinicia al reaparecer.
- Cada nivel tiene **al menos 2 arenas** en el camino obligatorio. Así no se puede pasar sin pelear.

### D. Enemigo aéreo
- Si ningún enemigo actual vuela de verdad, crea uno: `scripts/enemies/phishing_drone.gd`, que hereda de
  `EnemyBase`.
  - Movimiento: flota con un seno y patrulla en horizontal.
  - Ataque: avisa y luego hace un picado o un disparo hacia Byte.
  - Vida: 2 golpes.
  - Dibujo: procedural, con el estilo de M13 (`scripts/art/enemy_art.gd`, `PQStyle`). Usa el tinte del mundo.
- Úsalo junto a los aéreos que ya haya (BotDDoS, si vuela) en todos los mundos.

### E. Niveles más largos con los fenómenos como parte obligatoria
- Alarga cada nivel de W1–W5 entre un 40 % y un 60 %. Las secciones nuevas obligan a usar el fenómeno del mundo
  combinado con enemigos:
  - **W1:** más terrestres y los primeros drones.
  - **W2 (ondas Wi-Fi):** saltos largos que solo se cruzan con el empuje de las ondas, drones sobre los huecos y
    plataformas de cobertura.
  - **W3 (firewall):** barras de reglas y láseres de puerto combinados con enemigos.
  - **W4 (corrientes):** pozos verticales donde la corriente es la única forma de subir, corrientes horizontales que
    cruzan fosos y enemigos dentro del flujo de aire.
  - **W5 (centro de datos):** al menos 3 secciones que mezclan ondas, corrientes, nubes, cobertura y láseres.
- Densidad mínima, contando desde el inicio hasta la entrada del puzle:
  - al menos 1 enemigo por cada 160 px de ancho recorrible;
  - en W2–W5, al menos un 30 % de aéreos;
  - el fenómeno de cada mundo, obligatorio en al menos 3 tramos (un hueco más ancho que el salto máximo, una
    pared más alta que el salto máximo…).
- Recoloca checkpoints y núcleos de datos según la nueva longitud. Mantén la economía: mismos núcleos por nivel.
- El progreso de la pantalla de muerte (M14) debe seguir correcto con el nuevo ancho.

### F. Cambio de armas (ya existe; hacerlo visible)
- `swap_weapon` está en Q y en LB (`player.gd:256`), pero solo funciona con 2 armas compradas y equipadas en el
  Taller. Quien jugó no lo descubrió.
- En el HUD: cuando hay 2 armas equipadas, junto al nombre del arma, muestra
  `"<tecla> cambia"` con `InputLabels.for_action(&"swap_weapon")`.
- En el Taller: una línea fija que diga "Equipa 2 armas y cámbialas con <tecla> durante el nivel".

## Herramientas
- **godot-mcp** (servidor `godot`) para ejecutar `game/` y leer errores.
- **Skills de GodotPrompter** en
  `C:\Users\alumnos.LAPTOP-LGABPBVS\.claude\plugins\cache\godot-prompter-marketplace\godot-prompter\1.17.0\skills\`:
  `ai-navigation`, `2d-essentials`, `physics-system`, `hud-system`, `godot-testing`, `godot-code-review`.

## Método (obligatorio)
- TDD con pruebas registradas en el runner:
  - `tests/test_firewall_ports.gd`:
    - para cada puerto existe una posición alcanzable de Byte (suelo, plataforma o salto) cuyo disparo horizontal o
      hacia arriba cruza el hurtbox del núcleo;
    - la rotación de la fase 1;
    - la fase 3 alterna y el hueco seguro coincide.
  - `tests/test_checkpoint_heal.gd`: +1 acotado, solo la primera vez.
  - `tests/test_quarantine.gd`:
    - las barreras cierran y abren;
    - suelta la reparación;
    - se reinicia al morir.
  - `tests/test_level_density.gd`:
    - los mínimos del apartado E en los 5 niveles, contados por tipo de nodo;
    - los tramos obligatorios: el hueco o la pared supera el salto máximo calculado desde las constantes de Byte.
- El fuzz (`tests/test_fuzz.gd`) debe recorrer también las arenas.
- Suite verde: `bash tools/run-tests.sh --integration` → `RESULTADO: N/N PASS` + `PASS integration`.
- `bash tools/run-e2e.sh` → `PASS e2e`.
  - Los niveles cambian, así que **actualiza el bot e2e** (`tests/e2e_suite.gd` y lo que use) para que recorra los
    nuevos tramos y las arenas.
  - Mantén la semilla fija y el determinismo: nada de reloj real; cuenta fotogramas o `delta`.
- Capturas: una por nivel de una sección nueva y una del Firewall con un puerto bajo abierto, en
  `docs/capturas/m16/`.
- Actualiza `docs/04-niveles.md` y las specs por mundo para que describan lo implementado. Anota las decisiones en
  `game/IMPLEMENTACION.md` bajo "Decisiones M16", con el `MAX_HEALTH` final del Firewall y el tiempo medido.
- Commits pequeños por apartado.
- Prohibido:
  - usar `bd`;
  - hacer push;
  - modificar ficheros fuera de este worktree;
  - borrar directorios con rm -rf.
- UN Godot propio a la vez. Los de otros agentes no cuentan y no se cierran.
- El runner marca FAIL cualquier error del motor o de GDScript.

## Entrega
Respuesta final con:
- los commits;
- la salida literal de la suite y del e2e;
- la tabla por nivel: ancho antes y después, enemigos terrestres y aéreos, arenas y tramos obligatorios del
  fenómeno;
- el `MAX_HEALTH` del Firewall y el tiempo medido;
- las decisiones y lo que quede pendiente.
