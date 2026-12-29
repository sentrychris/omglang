<!-- Translated from English page 7dcbaa66. -->

# Documentos

Muestra archivos PDF: libros, formularios, diapositivas, todo lo que está hecho para verse igual en
todas partes.

- `Page Down`, `Page Up` o la rueda: adelante, atrás; `Ctrl+Page Down`, una página entera
- `Ctrl+Home`, `Ctrl+End`: la primera página, la última
- `Ctrl+G`: a una página, por su número
- `Ctrl++`, `Ctrl+-` o la rueda con `Ctrl`: más grande, más pequeño
- `Ctrl+1`: la página entera; `Ctrl+2`: tan ancha como la ventana; `Ctrl+0`: como en papel
- `Ctrl+R`: gira las páginas. El archivo queda como está
- `F9`: el índice y pequeñas imágenes de todas las páginas, a un lado
- `Ctrl+F`: encuentra palabras; `F3` el lugar siguiente, `Shift+F3` el anterior
- `Ctrl+C`: copia las palabras que ha marcado con el ratón
- `Alt+Left`: vuelve adonde estaba antes de seguir un enlace
- `F5`: una presentación, una página tras otra en toda la pantalla; `Escape` la termina
- `Ctrl+P`: lo imprime, vea [Imprimir](print.md)
- `Ctrl+S`: guarda lo que ha rellenado; `Ctrl+Shift+S` guarda una copia

Cada documento se abre en la página donde lo dejó. Cuando cambia su archivo, la ventana muestra el
nuevo.

Un documento bloqueado pide su contraseña. La ventana no la conserva.

## Formularios

Donde puede rellenar algo, la página es azul claro. Haga clic allí, o vaya de campo en campo con
`Tab`. `Space` marca una casilla, `Enter` termina una línea. `Ctrl+Z` deshace lo último que hizo.

Nada está en el archivo hasta que lo guarda. La ventana pregunta antes de cerrarse con algo sin
guardar. También puede imprimir un formulario sin guardarlo.

Las sumas no se calculan: rellénelas usted. Un botón que envía un formulario por internet no hace nada
aquí. Guarde el formulario y envíe el archivo.

Si alguien ha firmado el documento, la ventana pregunta antes del primer cambio, porque después la
firma quizá ya no valga. Algunos autores no permiten que se rellenen sus formularios; la ventana lo
dice.

## Seguro de abrir

Un documento puede venir de cualquiera. Nada de lo que contiene se ejecuta nunca, y uno que está dañado
o hecho para hacer daño no puede llevarse la ventana por delante. Un enlace a la web solo se abre tras
una pregunta que muestra su dirección.

## Lo que aún no sabe hacer

No escribe notas, y no puede firmar.

En un terminal, [pdftotext](../commands/pdftotext.md) escribe el texto de un documento,
[pdfinfo](../commands/pdfinfo.md) dice qué se sabe de él, y [pdftoppm](../commands/pdftoppm.md) hace
imágenes de sus páginas.
