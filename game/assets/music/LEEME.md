# Música de fondo propia

Si colocas en esta carpeta un archivo llamado `fondo.ogg`, `fondo.mp3` o `fondo.wav`,
el juego lo reproduce en bucle como música de fondo en todas las pantallas (menú,
mundos, jefes y créditos) en lugar de la música procedural. La canción sigue sonando
sin reiniciarse al cambiar de escena. Sin archivo, suena la música procedural.

- Prioridad si hay varios: `fondo.ogg`, luego `fondo.mp3`, luego `fondo.wav`.
- Su volumen se regula con el control **Música** del menú de opciones.
- Al iniciar, la consola muestra `Música de fondo propia: res://assets/music/...`.
- Godot no importa esta carpeta (`.gdignore`): el archivo se lee al ejecutar el juego
  desde el proyecto y no se incluye en las exportaciones.
- Esta carpeta está excluida de git (salvo este archivo) para no publicar música con
  derechos de autor en el repositorio: el archivo solo existe en tu equipo.
- Si usas música de terceros, cita al autor y el título en la presentación.
