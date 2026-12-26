<!-- Translated from English page a5223132. -->

# Braille

Una línea braille muestra con puntos en relieve dónde está el teclado, y con sus teclas se hace todo
lo que se hace con un teclado.

Conéctela por USB. A los pocos segundos muestra algo, también al iniciar sesión; la voz del
[lector de pantalla](access.md) puede estar encendida o apagada. OMG OS conoce las líneas que siguen
el estándar USB para braille de 2018 y las que hablan como las de Baum. No conoce otras, ni ninguna
con Bluetooth.

## Lo que muestra

- Adónde ha llegado: el nombre, qué es y cómo está. `⣏⣿⣹` está marcado, `⣏⣀⣹` no.
- En un texto, la línea en la que está, con los puntos 7 y 8 debajo del cursor.
- Mensajes, durante unos segundos o hasta que pulse una tecla.

Escribe en el idioma de la ventana, en los 19 idiomas del escritorio. El inglés y el alemán pueden
tener contracciones.

## Sus teclas

- Junto a las celdas, adelante y atrás: el resto de la línea, luego lo siguiente de la ventana, o lo
  anterior. El teclado se queda donde está.
- Encima de una celda: pone ahí el cursor, o pulsa el botón.
- Los puntos 1 a 6 escriben una letra, y con el punto 7, una mayúscula.
- El punto 7 solo es `Backspace`, el punto 8 es `Enter`.

Estas se pulsan junto con la barra espaciadora:

| Puntos | |
| --- | --- |
| 1, 4, 3, 6 | `Up`, `Down`, `Left`, `Right` |
| 4-5, 1-2 | `Tab`, `Shift+Tab` |
| 1-5 | `Escape` |
| 1-4-5 | `Delete` |
| 2, 5 | una palabra atrás, una palabra adelante |
| 1-3, 4-6 | `Home`, `End` |
| 2-3, 5-6 | `Page Up`, `Page Down` |
| 1-4, 1-3-4, 2-3-4, 2-4-5-6 | `Ctrl`, `Alt`, `Shift` o `Logo` para la tecla siguiente; pulsado dos veces, hasta que lo pulse otra vez |
| 1-2-4 | la letra siguiente es una tecla de `F1` (a) a `F12` (l) |
| 1-2-3-4-5-6 | los programas |
| 1-2-5 | ¿dónde estoy? |
| 2-3-4-5, 1-3-4-5 | el nombre de la ventana; los mensajes que hay en ella |
| 1-2-3-6 | la voz, encendida o apagada |
| 1-2-4-5 | contracciones, sí o no |

## Escribir

Con contracciones, una palabra aparece cuando pulsa la barra espaciadora después de ella. En una
terminal y en las contraseñas cada letra cuenta enseguida y no se abrevia nada. En japonés y chino
se escriben los sonidos, y los signos se eligen [como con un teclado](typing.md).

## Para quien ve

«Mostrarla en la pantalla», en la página «Accesibilidad» de la
[configuración](../programs/settings.md), pone una imagen de la línea braille en el borde superior
de la pantalla, con lo que dicen los puntos. Un clic en una celda es la tecla que está encima.
También funciona sin línea braille.

Nadie ha usado todavía OMG OS con una línea braille de verdad, y nadie que lea braille lo ha
comprobado. Si algo está mal, es un error del sistema y no suyo.
