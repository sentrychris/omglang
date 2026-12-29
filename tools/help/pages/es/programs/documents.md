<!-- Translated from English page 04d210e5. -->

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
- `Ctrl+H`, `Ctrl+U`, `Ctrl+K`: resalta las palabras que ha marcado, las subraya, las tacha
- `Ctrl+S`: guarda lo que ha rellenado o escrito; `Ctrl+Shift+S` guarda una copia

Cada documento se abre en la página donde lo dejó. Cuando cambia su archivo, la ventana muestra el
nuevo.

Un documento bloqueado pide su contraseña. La ventana no la conserva.

## Formularios

Donde puede rellenar algo, la página es azul claro. Haga clic allí, o vaya de campo en campo con
`Tab`. `Space` marca una casilla, `Enter` termina una línea. `Ctrl+Z` deshace lo último que hizo.

Nada está en el archivo hasta que lo guarda. La ventana pregunta antes de cerrarse con algo sin
guardar. También puede imprimir un formulario sin guardarlo.

Los números y las fechas se ven como quiere el autor. Escríbalos como prefiera: la ventana dice qué está
mal cuando no puede leer uno. Las sumas habituales se calculan mientras escribe. Cuando un formulario
tiene otras, la ventana dice que tiene que rellenarlas usted.

Un botón que envía un formulario por internet no hace nada aquí. Guarde el formulario y envíe el archivo.

Si alguien ha firmado el documento, la ventana pregunta antes del primer cambio, porque después la
firma quizá ya no valga. Algunos autores no permiten que se rellenen sus formularios; la ventana lo
dice.

## Notas

Marque palabras con el ratón y pulse `Ctrl+H`. El botón con el lápiz tiene más: una hoja con una nota,
palabras que escribe en la página, y dibujar. También cambia los colores. Haga clic en una nota para
elegirla, y pulse `Enter` para leerla o `Delete` para quitarla.

A un lado hay una lista de todas las notas. Se conservan en el documento cuando lo guarda, así que los
demás también las ven.

## Páginas escaneadas

Una página escaneada es una imagen. La ventana lee las palabras que hay en ella un momento
después de que usted llega a la página. Entonces puede marcarlas y copiarlas, y el lector de
pantalla las dice. Cuando busca algo se leen todas las páginas, lo que lleva uno o dos segundos
por cada una.

«Hacer que se pueda buscar en las páginas escaneadas», en el menú «Páginas», escribe estas
palabras en el documento, donde nadie las ve, para que otros programas también las encuentren.
Guárdelo para conservarlas.

Se lee lo impreso, no lo escrito a mano. En las copias malas hay errores: compare los nombres y
los números con la imagen.

## Páginas

`F9` muestra imágenes pequeñas de todas las páginas, y el menú «Páginas» tiene lo que se puede hacer con
ellas. Elija una con un clic, varias con `Ctrl` o `Shift`, y gírelas, muévalas o quítelas. También puede
arrastrarlas a otro lugar con el ratón, o pulsar `Alt+Up`, `Alt+Down` y `Delete`. `Ctrl+Z` lo deshace.

«Insertar otro documento…» pone todas las páginas de otro archivo PDF detrás de las que ha elegido.
«Guardar estas páginas como…» hace con ellas un documento propio.

Cuando guarda, las páginas que ha quitado desaparecen del archivo, con todo lo que había en ellas.

Las páginas de un documento que alguien ha firmado tienen que quedarse como están. Aun así puede guardar
algunas como un documento propio, sin la firma.

## Firmar

«Firmar…» en el menú «Archivo» pone su firma en el documento. Haga clic donde va, o pulse `Enter`. La
primera vez crea su firma: un nombre y una contraseña. Si una autoridad le ha dado una como archivo
(`.p12` o `.pfx`), use esa. Guarde una copia de ella, y la contraseña: nadie se las puede devolver.

Cuando alguien ha firmado un documento, una línea sobre la página dice quién, y si la firma es correcta.
Detrás de «Firmas…» ve cuándo se firmó, qué se cambió después, y el documento como era entonces.

Cualquiera puede escribir cualquier nombre en una firma. Cada firma tiene un número: pídaselo a la
persona, por teléfono por ejemplo, y compare los dos. Diga después que conoce esa firma. No se comprueba
si alguien ha retirado la suya.

Un servicio en internet puede confirmar cuándo ha firmado, para que los demás no tengan que creer a su
reloj. Marque «Pedir a un servicio que confirme la hora» y escriba debajo su dirección, como la indica la
autoridad. El servicio recibe un número y no se entera de nada del documento.

Algunos documentos fijan qué campos tienen que quedarse como están después de una firma. La ventana se lo
dice antes de firmar, y después nadie puede cambiar aquí esos campos.

## Seguro de abrir

Un documento puede venir de cualquiera. Nada de lo que contiene se ejecuta nunca, y uno que está dañado
o hecho para hacer daño no puede llevarse la ventana por delante. Un enlace a la web solo se abre tras
una pregunta que muestra su dirección.

## Lo que aún no sabe hacer

No cambia lo que hay en las páginas. No se puede firmar con claves que están en tarjetas.

En un terminal, [pdftotext](../commands/pdftotext.md) escribe el texto de un documento,
[pdfinfo](../commands/pdfinfo.md) dice qué se sabe de él, y [pdftoppm](../commands/pdftoppm.md)
hace imágenes de sus páginas. [pdfunite](../commands/pdfunite.md) une documentos, y
[pdfseparate](../commands/pdfseparate.md) separa uno en páginas. [ocr](../commands/ocr.md) lee
páginas escaneadas.
