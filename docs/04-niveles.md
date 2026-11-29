# 04 · Niveles

## Estructura de cada mundo

1. **Nivel run & gun** (4–6 min) con recorrido lateral, dos arenas de cuarentena y tres pasos obligatorios que ponen en práctica la mecánica del mundo.
2. **Zona de puzle** (1–2 min): sala cerrada; resolver el puzle abre la compuerta del jefe.
3. **Jefe** (2–4 min): arena de una pantalla con 2–3 fases.

Tras el jefe: animación de "segmento restaurado", entrega de un núcleo de datos y vuelta al
mapa de la red con el siguiente nodo desbloqueado.

Los puntos de restauración fijan la reaparición y curan 1 PV en su primera activación, hasta el
máximo de Byte. Las cuarentenas cierran ambos accesos y abren al terminar las dos oleadas.
Cada una deja un paquete de reparación de 1 PV que Byte recoge al tocarlo. Al reintentar, se
reinicia la arena en curso. Las arenas superadas y sus reparaciones se recuerdan durante el
recorrido. Los paquetes de reparación son independientes de los núcleos de datos del Taller.

## Curva de dificultad

| Mundo | Enemigos nuevos | Puzle nuevo | Jefe | Fases | Mecánica que enseña |
|---|---|---|---|---:|---|
| 1 Red Local | Pop-up, Gusano de red, dron de Phishing y Bot DDoS | Ruta de paquetes | Router Furioso | 2 | Disparar, saltar, dash |
| 2 Wi-Fi | Spyware | Reparar cables | Reina Wi-Fi | 3 | Saltar con las ondas, usar repetidores |
| 3 Firewall | — (variantes blindadas) | Firewall (filtrar paquetes) | Firewall Corrupto | 3 | Escudo, leer huecos |
| 4 Servidor | Troyano | Contraseñas lógicas | Troyano Real | 3 | Usar corrientes verticales y horizontales |
| 5 Centro de datos | Mezcla de enemigos | Prioridad de tráfico | Malwarex | 4 | Encadenar ondas, corrientes, cobertura, nubes y puertos |

## Mundo 1 · Red Local (nivel del prototipo)

**Ambientación:** interior de un switch. Placas verdes oscuras, cables Ethernet azules que
cuelgan como lianas, LEDs parpadeando, chips como plataformas.

**Duración objetivo del prototipo:** unos 2 minutos para un jugador nuevo.

### Mapa del nivel 1-1 "Puerto de entrada"

Tamaño de 4080 × 360 px, con el jefe en una escena aparte. El suelo base está en y = 304
(borde superior de la fila 19 de tiles de 16 px).

| Sección | Rango X | Contenido | Objetivo de diseño |
|---|---|---|---|
| **S1 Tutorial** | 0–480 | Suelo plano, 2 Pop-ups estáticos, letreros ("J dispara", "K dash") | Enseñar a disparar sin presión |
| **S2 Saltos** | 480–1120 | 4 plataformas-chip a alturas de 40–60 px, un hueco de 96 px (requiere salto + dash: el salto solo cubre unos 90 px) | Enseñar salto y dash en el aire |
| **S3 Combate** | 1120–1760 | 2 Gusanos de red en cables, 3 Pop-ups que aparecen al acercarse | Combinar movimiento y disparo |
| **Checkpoint** | 1760 | Punto de restauración | |
| **S4 Mezcla** | 1760–2240 | Cable-plataforma que se mueve en vertical, 1 Gusano y 2 Pop-ups | Disparar mientras se salta |
| **Cuarentenas y fosos** | 2240–3600 | Cuarentenas en 2264–2488 y 3054–3278. Fosos de 144 px en 2538–2682, 2811–2955 y 3340–3484, con aterrizajes elevados 16 px | Encadenar salto y dash con enemigos y drones |
| **P Puzle** | 3600–4080 | Checkpoint al entrar y ruta de tres nodos. La compuerta en x = 4080 lleva al Router | Pausa de tensión |
| **Arena del jefe** | Escena aparte | `RouterBoss.tscn`, pantalla fija de 640×360. Al morir se reintenta desde el inicio del jefe | Router Furioso |

El núcleo `w1_hidden_a` está sobre el desembarco del primer foso nuevo. Los puntos de restauración
están en x = 1760, 2245, 3040 y 3600.

## Mundo 2 · Wi-Fi

Ambientación al aire libre: antenas, ondas visibles que empujan a Byte en horizontal.
Las plataformas son "zonas de cobertura" que se apagan si Byte se aleja del router.
Puzle: girar segmentos de cable para cerrar el circuito. Jefe: Reina Wi-Fi.
Los tres fosos nuevos de 248 px se cruzan con la onda activa. Hay drones encima y un
apoyo de cobertura en cada desembarco. [Especificación de Wi-Fi](13-m8-mundo-wifi.md)

## Mundo 3 · Firewall

Muros rojos de reglas. Láseres de "puerto bloqueado" que se abren y cierran con ritmo.
Los enemigos llevan versiones blindadas que solo son vulnerables por detrás.
Puzle: clasificar paquetes por color y forma (permitir o bloquear). Jefe: Firewall Corrupto.
La ampliación encadena tres puertos de altura completa con barras de reglas y patrullas.
[Especificación de Firewall](14-m9-mundo-firewall.md)

## Mundo 4 · Servidor

Racks verticales, ascensores de datos y ventiladores que empujan hacia arriba (corrientes
de aire). Los Troyanos abren portales de enemigos y deben eliminarse primero.
Puzle: contraseñas lógicas con pistas visuales. Jefe: Troyano Real.
Dos corrientes elevan a Byte sobre racks de 176 px y una corriente horizontal permite
cruzar un foso de 264 px. [Especificación de Servidor](15-m10-mundo-servidor.md)

## Mundo 5 · Centro de datos

Pasillos fríos (azul) y calientes (rojo) alternos. Remezcla de todos los peligros
anteriores. Plataformas de nube que se desvanecen y caché que aparece y desaparece.
Bots DDoS en oleadas. Puzle: prioridad de tráfico (orden de interruptores); además, el
puzle en combate forma parte del enfrentamiento contra Malwarex.
En cada uno de los tres tramos nuevos, una onda cruza un foso de 264 px. La cobertura
marca el despegue y una nube, una corriente y un láser condicionan el desembarco.
[Especificación de Centro de datos](16-m11-centro-de-datos.md)

## Dimensiones y población de M16

Se cuentan los enemigos colocados o programados en oleadas hasta la entrada de cada
puzle. Los Pop-ups generados durante el combate por un portal no forman parte de la cuenta.

| Nivel | Ancho anterior | Ancho actual | Terrestres | Aéreos | Cuarentenas | Pasos obligatorios | Núcleos |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1-1 | 2720 px | 4080 px | 21 | 7 | 2 | 3 | 1 |
| 2-1 | 2880 px | 4320 px | 18 | 14 | 2 | 3 | 2 |
| 3-1 | 3040 px | 4560 px | 18 | 14 | 2 | 3 | 2 |
| 4-1 | 3200 px | 4800 px | 14 | 14 | 2 | 3 | 2 |
| 5-1 | 3600 px | 5400 px | 16 | 17 | 2 | 3 | 2 |

## Reglas de construcción de niveles

- La primera aparición de un peligro se hace en un lugar seguro (sin vacío debajo).
- Nunca hay un enemigo fuera de pantalla que dispare a Byte.
- Hay puntos de restauración en el recorrido inicial, antes de cada cuarentena y al entrar al puzle.
- Las rutas secretas se insinúan con un LED que parpadea o un cable suelto.
- El arte del suelo usa tiles de 16 × 16 px. Los bordes de despegue y las zonas de empuje se ajustan al alcance de Byte.
