<!-- Translated from English page fcaf536f. -->

# Editor de texto

Para cartas y notas, y para programas.

Nunca pregunta si debe guardar cuando cierra la ventana: un texto sin guardar vuelve a estar
ahí la próxima vez, con un punto delante de su nombre, también después de un fallo. El
archivo mismo solo cambia cuando lo guarda con `Ctrl+S`.

## Teclas

- `Ctrl+N`, `Ctrl+O`, `Ctrl+S`: un texto nuevo, abre uno, lo guarda
- `Ctrl+Shift+S`: lo guarda con otro nombre
- `Ctrl+P`: lo [imprime](print.md), guardado o no
- `Ctrl+W`: cierra este texto; `Ctrl+Page Up`, `Ctrl+Page Down` van a los otros
- `Ctrl+F`, `F3`: busca, y busca el siguiente; `Ctrl+H` reemplaza
- `Ctrl+G`: va a una línea
- `Tab`, `Shift+Tab`: mueve las líneas seleccionadas a la derecha, a la izquierda
- `Ctrl+D`: la línea otra vez; `Ctrl+Shift+K` la borra
- `Alt+Up`, `Alt+Down`: mueve la línea
- `Ctrl++`, `Ctrl+-`: más grande, más pequeño

## Para programas

- `F5`: lo ejecuta; `Ctrl+F5` con palabras detrás de su nombre; `Shift+F5` lo detiene
- `F6`: lo construye
- `F7`: lo comprueba, y `F8` va al error siguiente; al guardar también se comprueba
- `Ctrl+Shift+I`: lo pone en orden
- `Ctrl+/`: convierte las líneas en comentarios, o deja de hacerlo
- `Ctrl+B`: al otro paréntesis

Lo que se busca es un patrón: `.` es cualquier letra, `[0-9]+` un número y `\.` un punto.

## Archivos de ordenadores antiguos

Un programa antiguo puede escribir con otro juego de caracteres que no es UTF-8, como
Windows-1251. El editor averigua cuál es, lo muestra abajo y guarda el archivo con el mismo.
Si las letras están mal, elija «Caracteres» en el menú «Archivo», y allí el juego con el que
se ven bien.
