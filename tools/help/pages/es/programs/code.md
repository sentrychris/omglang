<!-- Translated from English page ab752edb. -->

# OMG Code

Para programas en OMG y los proyectos de los que forman parte: dice qué está mal mientras
escribe, compila y ejecuta programas, y los recorre línea a línea.

«Abrir una carpeta…» en el menú «Archivo» abre un proyecto, «Nuevo proyecto…» crea uno. Los
archivos están a la izquierda. Como en el
[editor de texto](edit.md), un texto sin guardar vuelve a estar ahí la próxima vez.

## Mientras escribe

- `Ctrl+Space`: nombres que podrían venir a continuación; `Enter` elige uno, y también
  aparecen solos
- `Ctrl+I`: qué es el nombre en el que está el cursor; dejar el puntero sobre un nombre hace
  lo mismo
- `F8`, `Shift+F8`: el problema siguiente, el anterior; `Alt+Enter` propone cómo corregirlo
- `Ctrl+Shift+I`: pone las líneas en orden

Una línea roja debajo de una palabra es un error; una amarilla, algo que conviene mirar.

## Orientarse

- `F12`: dónde se creó un nombre, también con `Ctrl` y un clic; `Alt+Left` vuelve atrás
- `Shift+F12`: todos los lugares donde se usa
- `F2`: le da otro nombre, en todos los archivos a la vez
- `Ctrl+P`: un archivo, por algunas letras de su nombre
- `Ctrl+Shift+O`, `Ctrl+T`: un nombre de este archivo, de todo el proyecto
- `Ctrl+Shift+F`, `Ctrl+Shift+H`: busca un texto en todos los archivos, lo reemplaza en ellos

## Ejecutar

- `F5`: ejecuta el programa en el depurador; `Ctrl+F5` lo ejecuta sin él
- `F7`: lo compila, como un archivo que funciona por sí solo
- `Shift+F5`: lo termina
- `Ctrl+Shift+U`, `Ctrl+Shift+M`: lo que ha escrito, todos los problemas

«Terminal» en el menú «Ver» abre una línea de órdenes en la carpeta del proyecto. Arriba se
elige qué programa se ejecuta: el que está mirando, o siempre el mismo. «Argumentos…» en el
menú «Programa» son las palabras que van detrás de su nombre.

## En el depurador

- `F9`: un punto de interrupción en esta línea; el programa se detiene antes de ella. Un clic
  junto al número de la línea hace lo mismo
- `F5`: continúa
- `F10`, `F11`, `Shift+F11`: avanza una línea, entra en la llamada, sale de la función
- `F6`: lo pone en pausa

Mientras el programa está detenido, el panel lateral muestra sus variables y quién llamó a
quién, y el puntero sobre un nombre muestra su valor. `F2` o un doble clic en una variable lo
cambia. «Condición…» en el menú de un punto de interrupción hace que solo se detenga a veces,
por ejemplo con `n > 100`. También se detiene en una excepción que nada captura, antes de que
el programa termine. [`omg-debug`](../commands/omg-debug.md) hace lo mismo en un terminal.

## Con git

Los colores junto al texto muestran qué líneas son nuevas o han cambiado desde el último
commit. `Ctrl+Shift+G` muestra los archivos que han cambiado; marque los que van juntos, diga
qué ha hecho, y haga el commit con `Ctrl+K` y `Ctrl+Enter`. En el menú «Git» están las ramas y
el historial, y desde allí se envían los commits a otros. Hay más en la orden
[git](../commands/git.md).
