<!-- Translated from English page 79096dbc. -->

# Escanear

Escanea páginas con un escáner de su red o conectado por USB, y las guarda como PDF o como
imágenes.

1. Ponga una página sobre el cristal, o un montón en el alimentador
2. Pulse «Escanear», o la tecla `Enter`
3. Hágalo otra vez para más páginas
4. Pulse «Guardar…», o las teclas `Ctrl+S`

- «Escáner»: un escáner que se encuentra entra solo en la lista
- «Desde»: el cristal o el alimentador. En cuanto hay papel en el alimentador, queda elegido, salvo
  que usted haya elegido otra cosa
- «Resolución»: lo fino que es. 300 dpi van bien para cartas, 600 para fotografías. Más hace los
  archivos mucho más grandes
- «Papel»: el tamaño de la página. «Entera» es todo lo que alcanza el escáner

## Las páginas

Los botones que hay bajo una página la giran, la llevan a otro lugar entre las demás, o la quitan.

- `Page Up`, `Page Down`: las páginas, cuando la página tiene el teclado
- `Ctrl+L`, `Ctrl+R`: gira la página a la izquierda o a la derecha
- `Delete`: quita la página

En un PDF todas las páginas están en un archivo. Como JPEG o PNG, cada página se convierte en una
imagen, y varias reciben números. Eso se elige donde se escribe el nombre.

`Escape` detiene el escáner. Cuando no está escaneando, cierra la ventana, y antes pregunta si hay
páginas que no ha guardado.

## Copias

«Imprimir…» o `Ctrl+P` pasa las páginas a la ventana que [imprime](print.md). Allí elige la impresora
y cuántas copias quiere. Las páginas escaneadas por las dos caras se imprimen por las dos caras, si la
impresora puede. Para eso no hace falta guardar las páginas.

## Un escáner que pide una contraseña

Entonces la pide un diálogo. Muchos escáneres solo quieren una contraseña y ningún nombre. La ventana la
olvida cuando usted la cierra, y no se escribe en ningún sitio. Si el diálogo dice que otros podrían
leer la contraseña, el escáner no cifra lo que se le envía. Use entonces una que no abra nada más.

Si la ventana pregunta si un escáner sigue siendo el mismo, es que muestra un certificado distinto del
de antes. Es correcto si se configuró de nuevo. Si nadie lo ha hecho, pregunte a quien se ocupa de la red.

## Cuando no se encuentra ningún escáner

Funciona con escáneres que llevan «AirPrint» o «Mopria» en su caja, como muchas impresoras con
escáner. Los que necesitan un controlador propio no funcionan.

- ¿Está encendido, y en la misma red que este ordenador?
- «Añadir un escáner…» toma su dirección. El escáner la muestra en su menú, casi siempre en «Red»
- Con un cable USB puede tardar unos segundos en aparecer

En el terminal están las órdenes [scan](../commands/scan.md) y [scanners](../commands/scanners.md).
