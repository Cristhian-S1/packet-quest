# Packet Quest: plan de implementación M0–M6

Fuente: los doce documentos de `../docs/`, leídos antes de crear código.
Arquitectura: escenas de una raíz y componentes tipados; hijos creados en `_ready`.
Godot 4.7.2, Compatibility, 640×360, escala entera, física 60 Hz; sin assets externos.
El diseño y la ejecución ya están autorizados por la solicitud de implementación.

## Las doce tareas

- [x] 1. M0: proyecto, InputMap completo y ocho capas.
- [x] 2. M0: Events, GameState, SaveManager y AudioManager.
- [x] 3. M1: HealthComponent.damage/heal, Hitbox y Hurtbox; probar límites y señales.
- [x] 4. M1: Byte, estados, movimiento, salto, dash, escudo e interacción.
- [x] 5. M1: pools de 24 balas de jugador y 128 enemigas.
- [x] 6. M2: Pop-up y Gusano; aviso, actividad, recuperación y control de visibilidad.
- [x] 7. M3: nivel de 2720 px, S1–S4, plataformas, checkpoints y núcleo oculto.
- [x] 8. M4: RoutePuzzle.check_solution/reset_puzzle, nodos y Door; probar solución y reinicio.
- [x] 9. M5: RouterBoss, fases y ataques; probar umbral, invulnerabilidad y fin de transición.
- [x] 10. M6: menú, HUD, pausa, muerte, victoria y persistencia.
- [x] 11. Cinco pruebas obligatorias, prueba de integración y cuatro comandos headless limpios.
- [x] 12. README en español con controles, ejecución, estructura y límites verificados.

## Decisiones y revisión

- Las direcciones de puzle son derecha=0, abajo=1, izquierda=2, arriba=3.
- Al cruzar el 50 % en ACTIVE se termina ese ataque; fuera de ACTIVE la transición comienza inmediatamente.
- La arena ocupa una escena independiente de 640×360; el acceso está en x=2720.
- Audio silencioso permitido por la solicitud; fuente incorporada de Godot.
- Valores no especificados: duración de láser 0,45 s; estampida 0,84 s; recuperación base 0,20 s.
- Revisar especialmente: reintento en jefe, núcleo no duplicable, guardado corrupto,
  bala contra escudo por detrás, puzle reiniciable y plataforma móvil con pasajero.
- Pruebas no deben escribir en la partida real: usar `user://test_save.json`.

## Registro

Inicio: no existe proyecto previo ni índice `.codegraph/`. No se modifica documentación fuente.

Se releen los documentos actualizados durante la ejecución: suelo y=304, plataformas de
jefe y=256, contacto enemigo de 1 PV y nivel de 2720 px (el jefe es una escena aparte).
Puerta y transición coinciden en x=2720, con checkpoints en 1760, 2240 y el inicio de la arena.

Revisión independiente: se corrigen flechas físicas, disparo desde el suelo, cadencia,
contacto de jefe, plataformas alcanzables, periodo del anillo, esquema de guardado anidado
y geometría del hueco. Cada defecto reproducido tiene comprobación de regresión.

La integración verifica también coyote/buffer, cable móvil, interacción real del puzle,
cambio de escena, muerte/reintento y recogida del núcleo final hasta victoria guardada.
Las cinco pruebas obligatorias y la integración han pasado antes de la validación final.
No se certifican pruebas con cinco personas ni rendimiento de GPU en hardware objetivo.

Validación final: import, inicio, cinco pruebas y 300 frames: exit=0, sin errores ni advertencias. Integración adicional: PASS, exit=0. Salidas en validation/*.log. Capturas renderizadas y revisadas con Compatibility.

## Decisiones M8

- **Ciclo de onda.** La tabla de pruebas de la especificación fija un ciclo de 3 s. La onda empuja de 0 a 2 s, queda inactiva de 2 a 2,5 s y avisa de 2,5 a 3 s.
- **Cobertura y foso.** S4 tiene un segundo router porque queda fuera del alcance de 160 px del router de S2. El foso letal de 2-1 agota la vida de Byte al caer. Los ataques conservan el daño de 1 PV y Red Local conserva su recuperación al caer.
- **Guardado.** La victoria registra `w<N>_boss`. Para el Router también se conserva `w1_l1`, el identificador que usaban las partidas del Mundo 1. Los mundos desbloqueados sin escenas aparecen en ámbar como PRÓXIMAMENTE.
- **Reparar cables.** La disposición requiere siete giros para la ruta indicada. Las piezas dejan de interceptar disparos al resolver el tablero y el reinicio las reactiva. El sonido de conexión se sintetiza con tres notas.
- **Jefe.** Al cruzar cada umbral se cancela el ataque en curso y se limpia el pool enemigo. La recuperación de Itinerancia sigue al teletransporte. El ping se desplaza lo necesario cerca de las paredes para conservar las cinco marcas separadas 32 px.
- **Interferencia.** El reloj de 4 s es independiente de los proyectiles. El ping y la espiral se alternan al terminar las franjas activas. La espiral puede coincidir con el aviso del ciclo siguiente.
- **Repetidores.** Los seis segundos de recarga empiezan al cerrarse la cúpula. La victoria devuelve al mapa tras mostrar la tarjeta de segmento restaurado durante 0,8 s.

## Decisiones M9

- **Altura de los carriles.** El centro de y = 184 está 72 px por encima del chip de y = 256.
  El hueco mide 64 px y admite el cuerpo de Byte (10 × 14 px) a partir de un salto de 40 px
  desde ese chip. La prueba mide el espacio que necesita todo el colisionador y cruza los tres
  carriles con entradas reales.
- **Puertos.** El puerto central está en y = 176 en F1 y F3. En F2, los puertos alto, medio y
  bajo están en y = 184, 240 y 288. El láser toma la altura de Byte al iniciar el aviso y se
  conecta al puerto abierto sin interrumpir el ciclo de puertos de 1,2 s.
- **Tope de avance.** El muro descarta el avance que excede x = 160. Así, una bala a un ladrillo
  todavía lo empuja 8 px desde ese tope. Si el láser está activo al cruzar un umbral de PV,
  se termina el disparo antes de la pausa invulnerable de 2,4 s.
- **Puzle.** La semilla 0 conserva el orden especificado. Las demás semillas reordenan el mismo
  lote para mantener cuatro paquetes permitidos y seis bloqueados.
- **Victoria y salida.** La compuerta de 3-1 coincide con el umbral de salida en x = 3040. La
  prueba cruza desde el último terminal caminando con `move_right`. El núcleo del jefe se abona
  al vencerlo y la tarjeta precede al regreso al mapa.

## Decisiones M10

- **Cronología del portal.** Los 5 s corresponden al ciclo completo, que incluye el aviso de 1 s. El Troyano patrulla durante la recuperación y conserva el portal en el lugar donde lo abrió. El ciclo sigue fuera de cámara, con tope de cuatro Pop-ups vivos por portal.
- **Anclaje del ascensor.** `ChipPlatform` toma la esquina superior izquierda como origen. En 4-1 se coloca a x = 720 y x = 2120 para que los centros queden en x = 760 y x = 2160. Los bordes superiores mantienen los 280 y 216 px de altura previstos.
- **Cronología del cofre.** La sombra avisa durante 0,6 s y el salto dura otros 0,6 s. Al aterrizar comienza la apertura de 1,5 s y, dentro de ella, el aviso de descarga de 0,6 s. La dirección se fija al iniciar el aviso. Un cambio de fase cancela el ataque y comienza la pausa invulnerable de 2,4 s.
- **Descarga y chips.** El carril de y = 256 coincide con el borde superior de los chips y la consulta de impacto absorbía el disparo al nacer sobre ellos. Las balas de la descarga excluyen esos dos cuerpos de su consulta, con las demás colisiones del pool activas.
- **Invocación y mímicos.** Los minions de F2 duran hasta el cierre del cofre. En F3, el cofre real se distingue durante los primeros 0,4 s del aviso. Los mímicos pueden hacer daño al terminar el aviso de 0,6 s.
- **Revelación y victoria.** Los pósteres muestran las pistas cuando Byte se acerca. El núcleo de S4 aparece por proximidad. La victoria abona el núcleo del jefe y muestra la tarjeta durante 0,8 s antes de volver al mapa.

## Decisiones M11

- **Cinco mundos.** M10 ya limitaba los guardados a cinco mundos y el mapa ya mostraba los cinco nombres. Se conservó esa migración y se registraron las escenas de Centro de datos en la lista de GameState.
- **Estadísticas de núcleos.** El denominador incluye los diez núcleos enumerados en M11. El numerador usa el saldo del guardado, tal como pide la especificación. Firewall Corrupto y Troyano Real ya otorgaban recompensas adicionales en M9 y M10. Se conservaron ambas, de modo que el saldo baja al comprar mejoras y puede llegar a 12 si se recogen todos los núcleos y se guardan ambas recompensas.
- **Sala QoS.** Los interruptores se repartieron en un orden distinto del de urgencia para que los bloques guíen la solución. Los puentes son plataformas de un sentido sobre suelo firme. Al caer, permiten volver a intentar la secuencia sin daño.
- **Arena.** Las ventanas tienen un aviso de 0,6 s. El daño al núcleo se detiene en el siguiente umbral de fase para preservar el puzle incluso con impactos simultáneos. El doble anillo mantiene un ciclo de 2 s con 0,8 s de recuperación y una espera de 0,25 s. El borrado de suelo conserva su propio reloj.
- **Nueva partida.** Inicia 1-1 con progreso y estadísticas nuevos y conserva los ajustes de la partida anterior.
- **Reloj de pruebas.** La suite principal usa un paso fijo de 60 Hz para completar la simulación headless sin depender del tiempo de pared. La suite de integración conserva el reloj del motor.

## Decisiones Opciones

- **Guardado.** Cada cambio válido actualiza `settings` en la partida activa y se escribe mediante SaveManager. Si falla la escritura, el control recupera el valor anterior y muestra un aviso.
- **Audio.** Música y Efectos usan pasos de 10 % y buses independientes. El cero activa el silencio del bus y los valores positivos se convierten a dB. El proyecto aún carece de una pista de música. Los efectos existentes se reproducen por SFX.
- **Accesibilidad.** Desactivar la sacudida limpia el desplazamiento actual de la cámara. Reducir destellos atenúa el parpadeo y conserva las señales de aviso. La asistencia aplica velocidad ×0,8 y un PV adicional. Si se activa durante una partida, añade ese PV sin curar el daño previo.
- **Navegación.** Arriba y abajo recorren los ajustes. Izquierda y derecha cambian el volumen del control enfocado. Volver, Escape o Start cierran la pantalla y devuelven el foco a Opciones. Al regresar al menú de pausa, el nivel sigue pausado.

## Decisiones M12

- **Efectos.** El catálogo convierte parámetros de onda y envolvente a PCM mono de 16 bits a 22 050 Hz. El ruido usa una semilla fija. Cada arma y cada aviso de jefe tiene su propio WAV. Una reserva de cuatro voces mantiene los avisos separados de los efectos frecuentes. Las conexiones de cable y firewall conservan sus IDs.
- **Música.** Ocho composiciones de ocho compases a 120–140 BPM. Menú y mapa comparten tema para conservar la posición entre ambas pantallas. Los cinco jefes comparten un tema a 140 BPM. Dos pulsos llevan la melodía y la armonía, un triángulo marca el bajo y el ruido acompaña el golpe de percusión. Las envolventes y los extremos a cero suavizan la unión del bucle.
- **Carga y mezcla.** Un hilo genera el WAV que pide la escena y la caché lo conserva durante la sesión. Si cambia la petición mientras se renderiza, se da paso a la última al terminar el trabajo actual. Dos voces en Music hacen un fundido de 280 ms. Headless registra los IDs y omite la reproducción. Cero en Opciones silencia el bus correspondiente.
- **Fondos.** Wi-Fi, Firewall, Servidor y Centro de datos conservan sus fondos temáticos y añaden cuadrícula y LEDs a velocidades distintas. Las tres capas quedan detrás del escenario. Red Local ya tenía tres planos.
- **Celebración.** Los núcleos y los jefes emiten partículas en el lugar de la recogida o de la derrota. Reducir destellos elimina el anillo y atenúa las partículas. La sacudida de 150 ms funciona aunque Byte deje de moverse, y se cancela al desactivar el ajuste.
- **Muestras.** `game/tools/export_audio.gd` genera cuatro temas y seis SFX en `docs/audio/` para revisión del equipo.

## Decisiones M14

- **Controles.** Opciones abre Controles desde el menú y desde la pausa. Cada fila captura
  una tecla física o un botón, conserva las alternativas y mantiene los ejes del mando.
  Cuando la entrada está ocupada, se intercambia la asignación correspondiente. Si el
  apuntado aún tiene solo un eje, puede recibir un botón ocupado y el control anterior
  queda sin ese botón. Escape cancela y Mayús + Escape lo asigna a Pausa. Si el intercambio
  sacaría Escape de Pausa, se pide una tecla libre.
- **Ajustes y letreros.** El guardado registra en `settings.bindings` las acciones que difieren
  de fábrica. Una partida antigua o con remapeo inválido usa los controles de fábrica y
  conserva el progreso. Los letreros de tutorial y el HUD muestran la tecla primaria vigente.
- **Progreso al morir.** En los cinco niveles, el HUD calcula la posición horizontal de
  Byte dividida por la coordenada de salida del nivel. Actualiza el valor durante el
  recorrido y al recibir la señal de muerte. Las arenas conservan el cálculo por vida
  del jefe y sus marcas de fase.
- **Pistas de Cable y Contraseña.** Se acumula tiempo de juego dentro de la sala. Tras
  60 s, un contorno emite un pulso suave de 1 s cada 10 s. Reducir destellos mantiene
  el contorno fijo. En Cable señala la primera pieza que falta orientar desde la antena
  por la ruta de solución. En Contraseña señala la primera ranura incorrecta. El reinicio
  vuelve a contar desde cero.
- **Economía y créditos.** Se conservan los nueve núcleos de nivel y las tres recompensas
  de jefe. Los créditos cuentan los identificadores únicos recogidos sobre 12. El Taller
  descuenta compras del saldo. El tema compartido de los cinco jefes sigue documentado
  como el audio vigente para la parte A de M14.
## Decisiones M13

- **Byte.** La carcasa de 16 × 16 px tiene cabecera, visor y contactos. El reposo usa dos fotogramas y la carrera seis. El cañón apunta y retrocede sobre la pose actual. Los píxeles de la desintegración siguen animados mientras la pantalla de derrota mantiene la simulación en pausa.
- **Enemigos.** La silueta distingue cada especie y el metal identifica el lado blindado. La barra roja mide lo que resta del aviso y las marcas del Bot DDoS indican su abanico. Todos los proyectiles enemigos usan rosa, centro claro, contorno oscuro y prioridad de dibujo sobre el escenario.
- **Jefes.** Las antenas, alas, puertos, cofres y órbitas distinguen sus fases. Al derrotar a cualquiera, los píxeles salen del punto de impacto y tres nodos verdes se enlazan en la tarjeta. Malwarex conserva el título «Internet restaurada». La secuencia usa el intervalo de derrota de cada arena.
- **Escenario.** Los chips comparten bisel, pistas de cobre y LEDs de baja luminancia. Los ascensores, las plataformas de cobertura y las nubes usan el borde para comunicar su estado. Los racks y pistas del fondo quedan detrás del plano de combate.
- **Accesibilidad y física.** El daño usa un tinte local que `reduce_flashes` suprime. Los avisos siguen visibles con intensidad fija y la restauración reduce la cantidad de partículas. La sacudida usa el ajuste existente. Las poses, partículas y tiles se dibujan por código. Los contactos, las capas de colisión y los tiempos de combate conservan sus valores.
- **Capturas.** `tests/capture_preview.gd -- --m13-before` desde la revisión base y `--m13-after` desde M13 usan la misma galería de poses y escenas. Se ejecutan con renderer Compatibility a 60 Hz. La comparación incluye las fases de cada jefe, dos instantes de la restauración y cuatro balas sobre la arena del Router.

## Decisiones M14B

- **Avisos comunes.** Pop-up, Gusano, Spyware, Troyano y Bot DDoS piden su SFX al entrar en aviso. Los blindados heredan el de su especie. El centro del enemigo se compara con el viewport ampliado 32 px tras aplicar la transformación de cámara. Se descartan los avisos fuera de ese margen o con ambas voces comunes ocupadas. Un aviso de jefe interrumpe esas voces y tiene prioridad durante su reproducción. La ocupación avanza con `delta`.
- **Forma.** La revisión en escala de grises, con destellos reducidos, confirmó la barra de progreso y las dos marcas laterales de M13 en las siete variantes. El Bot DDoS añade los trazos del abanico.
- **Música.** Cada jefe tiene su propio motivo y un bucle de ocho compases a 134–148 BPM. Malwarex pide un arreglo de su motivo al entrar en cada fase. El arreglo previo sigue mientras el hilo prepara el siguiente y el fundido de 280 ms comienza cuando ese WAV está listo. La caché de M12 reutiliza cada sección durante la sesión. El WAV de muestra concatena las cuatro secciones de Malwarex.
- **Medición.** En Godot 4.7.2 con Compatibility y límite de 60 FPS, el callback de música alcanzó 0,18 ms y el tema en caché arrancó en el siguiente fotograma, a 16,71 ms. Los cambios de fase de Malwarex tuvieron un p95 de 16,75 ms por fotograma frente a 16,85 ms en reposo. En esa pasada, la entrada al Router tuvo un primer intervalo de 31,74 ms y el control sin petición de pista nueva tuvo 23,84 ms. Los empalmes se comprobaron sobre las muestras PCM.

## Decisiones M15

- **Guardado.** `stats.levels` usa `w<N>_l1` para los tramos y `w<N>_boss` para las arenas.
  El esquema sigue en versión 1. La migración recupera las muertes conocidas, las
  finalizaciones demostrables y los núcleos únicos del nivel. Los tiempos históricos
  sin registro se muestran con un guion.
- **Reloj.** `GameState` acumula el `delta` del escenario activo. Al cruzar la salida se
  registra el nivel y al derrotar al jefe se registra la arena. El reintento desde un
  checkpoint del nivel conserva lo jugado. El reintento de la arena comienza con un
  tiempo nuevo. El tiempo de combate del Router se fija antes de recoger su núcleo.
- **Interfaz de campaña.** El mapa muestra ambos registros del mundo seleccionado. La
  victoria del Router y las tarjetas de los demás jefes indican qué marcas mejoraron.
  Los créditos suman los mejores tiempos de los diez tramos y muestran cuántas marcas
  hay cuando falta alguna.
- **Boss Rush.** La primera visita a los créditos guarda `unlocked_boss_rush`. Una partida
  anterior obtiene el acceso al volver a ver los créditos. La ronda usa las arenas en
  el orden del mapa y aplica el equipo y los PV máximos de Byte. Cada victoria cura un
  PV y transmite la vida resultante a la siguiente arena. El reloj se detiene durante
  la pausa, la celebración de cada victoria y la transición.
- **Marcas de la ronda.** `stats.boss_rush` guarda el máximo de jefes vencidos y el mejor
  tiempo de una ronda completa. Morir o terminar la ronda desde la pausa abre los
  resultados. Reintentar comienza en el Router con los PV completos. La partida nueva
  de M11 reinicia el desbloqueo y las marcas junto con el resto del progreso.
- **Captura.** `capture_preview.gd -- --m15` renderiza unos resultados de ejemplo en
  [bossrush.png](../docs/capturas/bossrush.png).

## Decisiones M16

- **Firewall.** `MAX_HEALTH = 120.0`. El ensayo a 60 Hz de `test_firewall_ports.gd`
  mide **28,23 s** desde la entrada hasta el último impacto. Usa el Paquete y alinea
  la mira con el puerto abierto en cuanto permite la cadencia, con margen para que
  el proyectil llegue antes del cierre. Los 120 disparos acertaron. La posición
  ideal aísla la ventana de daño del tiempo que el jugador tarda en moverse y esquivar.
- **Puertos.** F1 abre bajo, medio y alto en ciclos de 2,8 s con 1,6 s de apertura
  y 0,4 s de aviso. F3 alterna bajo y medio cada 1,2 s y el hueco seguro se mueve
  con el puerto. El núcleo mide 48 × 64 px. El puerto abierto siempre tiene un
  contorno claro y solo pulsa el halo si los destellos están activados.
- **Cambio de puerto en F3.** El siguiente carril se anuncia 0,4 s antes del cambio. Durante los primeros 0,25 s, el muro solo expulsa a Byte del ladrillo.
- **Curación y reintento.** Cada checkpoint cura 1 PV en su primera activación.
  Las cuarentenas necesitan dos oleadas y dejan 1 PV como recogible. El estado
  de las cuarentenas superadas y las reparaciones recogidas vive en el recorrido.
  El reintento reconstruye las oleadas pendientes y devuelve a Byte al checkpoint.
- **Recorrido.** Las cinco ampliaciones añaden entre 50 % y 57,5 % al ancho entre el tramo original
  y la sala de puzle. Hay dos cuarentenas y tres pasos obligatorios nuevos por nivel.
  Los apoyos, corrientes, láseres y enemigos se prueban con entradas reales.
  El progreso de derrota usa la salida actual y se conservan los nueve núcleos de nivel.
- **Drones del rack (W4).** Los drones de los tramos 0 y 2 patrullan por encima del saliente incluso al bajar en su oscilación.
- **PopUps y fosos.** W2 ensancha sus orillas y ubica los PopUps a 60 px del borde de llegada. W4 adelanta su foso para despejar la llegada.
- **Salientes de W1.** Los PopUps quedan sobre la superficie de la plataforma de llegada.
- **Checkpoints seguros.** El primer checkpoint nuevo de W2 sale de la onda. El segundo de W5 queda antes de la corriente. Ese checkpoint y el del puzle dejan al menos 32 px libres entre Byte y el láser.
- **Dash.** El impulso termina en el último fotograma del dash, con la velocidad
  horizontal limitada a la de carrera. Un dash ascendente iniciado en el suelo consume
  el dash aéreo. Así el impulso residual no permite saltarse los conductos.
- **Fin del dash.** Solo el dash ascendente pone a cero la velocidad vertical al terminar. El descendente conserva la caída.
- **Aéreos y equipo.** El dron de Phishing tiene 2 PV, un disparo dirigido y el tinte
  del mundo. El Bot DDoS existente vuela en los cinco mundos junto al dron. El HUD
  indica cómo cambiar de arma cuando hay dos equipadas. El Taller muestra la misma
  tecla desde `InputLabels`.
- **Validación.** El fuzz entra en las diez cuarentenas. El e2e con semilla fija llega
  a los créditos, recoge las diez reparaciones y mantiene desactivada la asistencia.
  Las duraciones del bot se cuentan en fotogramas de física.
  [Capturas de Godot a 60 Hz](../docs/capturas/m16/).
- **Bot de cables.** Deja terminar los disparos del tramo y usa el control de reinicio antes de girar las celdas.
