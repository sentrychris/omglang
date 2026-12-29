<!-- Translated from English page dff7d79a. -->

# Hoja de cálculo

Para tablas que calculan solas: un presupuesto, notas, horas, lo que cuesta un viaje.

Abre y guarda los archivos de Microsoft Excel desde 2007 (`.xlsx`) y de LibreOffice (`.ods`), y
tablas como texto sin formato (`.csv`). «Guardar como PDF…», en el menú «Archivo», crea páginas que
se ven igual en todos los ordenadores.

## Fórmulas

Lo que empieza por `=` es una fórmula. Muestra su resultado, y lo vuelve a calcular cuando cambia
una celda que usa.

- `=B2*C2`: lo que hay en `B2` por lo que hay en `C2`
- `=SUM(B2:B9)`: la suma de todos los números de `B2` a `B9`. `Alt+=` escribe esto por usted
- `=IF(D2>100, "much", "little")`: una de dos cosas
- `=Prices!B2`: una celda de la hoja «Prices»

No hace falta escribir los nombres de las celdas: haga clic en ellas mientras escribe la fórmula, o
arrastre sobre varias. Cuando escribe las primeras letras de una función, una lista muestra las que
encajan. «Función…», en el menú «Insertar», las tiene todas y las busca por lo que hacen. Sus nombres
son los ingleses en todos los idiomas.

Donde se escribe `1,5` para uno y medio, como en español, va un `;` entre las partes de una función:
`=ROUND(B2; 2)`.

Una fórmula que se copia a otro lugar usa allí otras celdas: una fila más abajo toma las que están
una fila más abajo. Un `$` lo impide: `$B$1` es `B1` en todas partes. `F4` lo pone.

Lo que dice una celda cuando no se puede calcular:

- `#DIV/0!`: algo se divide por cero
- `#NAME?`: no hay ninguna función ni ningún nombre así
- `#REF!`: la celda a la que se refiere se eliminó
- `#VALUE!`: hay un texto donde hace falta un número
- `#N/A`: lo que se busca no está
- `#SPILL!`: el resultado necesita varias celdas, y una de ellas no está vacía

## Teclas

- `Enter`, `Tab`: termina de escribir y sigue, hacia abajo o hacia el lado; con `Shift`, al revés
- `F2`: cambia lo que hay en la celda; `Escape` lo deja como estaba
- `Alt+Enter`: una línea nueva en la celda
- `Ctrl+Enter`: escribe lo mismo en todas las celdas seleccionadas
- `Ctrl` con una flecha: al final de la tabla; con `Shift` se selecciona todo hasta allí
- `Ctrl+Space`, `Shift+Space`: toda la columna, toda la fila; `Ctrl+A` la tabla
- `Ctrl+D`, `Ctrl+R`: copia la primera celda hacia abajo, o hacia el lado
- `Ctrl+Shift+V`: pega solo los valores
- `Ctrl+Z`, `Ctrl+Y`: deshace lo último que hizo, y lo vuelve a hacer
- `Ctrl+F`, `F3`: busca, y busca el siguiente; `Ctrl+H` reemplaza
- `Ctrl+G`: va a una celda, por ejemplo `C200`
- `Ctrl+Page Down`, `Ctrl+Page Up`: la hoja siguiente, la anterior
- `Ctrl+1`: todo sobre el aspecto de las celdas
- `Ctrl+B`, `Ctrl+I`, `Ctrl+U`: negrita, cursiva, subrayado
- `Ctrl++`, `Ctrl+-`: añade celdas, quita celdas
- `Ctrl+;`: la fecha de hoy
- `F6`: de la tabla a las herramientas, a la barra de fórmulas y a las hojas, y de vuelta

## Con el ratón

Arrastre sobre las celdas para seleccionarlas. Lo que suman aparece en la parte de abajo de la ventana.
Arrastre el cuadradito de la esquina de las celdas seleccionadas para continuarlas: `1` y `2` siguen
con 3, 4, 5, una fórmula se copia, una fecha avanza día a día. Arrastre el borde de lo seleccionado para
moverlo.

Arrastre la línea entre dos letras de arriba para hacer más ancha una columna. Con dos clics allí queda
tan ancha como haga falta.

## Ordenar y filtrar

El menú «Datos» ordena una tabla por la columna en la que está, o con «Ordenar…» por hasta tres de
ellas. «Filtro» pone un botón en cada columna. Su lista dice qué filas se muestran; las demás solo
quedan ocultas, y «Mostrar todas las filas» las trae de vuelta. En la primera fila, `Alt+Down` abre
esa lista. En las demás celdas ofrece los textos que ya hay en la columna.

«Mantener filas y columnas a la vista», en el menú «Ver», deja fijo lo que está encima y al lado de la
celda en la que está, para que los nombres de las columnas sigan ahí cuando baje.

## Imprimir

«Página…», en el menú «Archivo», tiene el papel, lo que va arriba y abajo en cada página, y las filas
que se repiten en todas las páginas. Allí, «En un número fijo de páginas» reduce una tabla ancha hasta
que quepa en una. También se puede [imprimir](print.md) solo una parte de una hoja: seleccione antes las
celdas, y elija «Solo las celdas seleccionadas».

## Archivos de otros programas

Otros programas pueden hacer cosas que este no, por ejemplo gráficos. Cuando un archivo tiene algo de
eso, una línea sobre la tabla lo nombra. Sigue en el archivo hasta que lo guarde.

Cuando se fuera a perder algo, la ventana lo dice antes de guardar. Guárdelo entonces con otro nombre, y
el primer archivo queda como está. Un archivo `.csv` conserva solo una hoja y solo lo que muestran las
celdas, sin fórmulas ni colores.

Cuando un archivo `.csv` no se vea bien, elija «Cómo está escrito el archivo…» en el menú «Archivo».
Allí se dice qué hay entre las columnas y qué letras usa.

## Seguro al abrir

Una tabla puede venir de cualquiera. Sus macros nunca se ejecutan, una fórmula no puede abrir programas
ni traer nada de internet, y una fórmula en un archivo `.csv` se queda en texto. Un enlace se abre solo
después de una pregunta que muestra su dirección.

## Después de un fallo

Lo que no ha guardado se conserva cada pocos segundos. Si el programa o el ordenador se detiene, la tabla
vuelve a estar ahí la próxima vez que abra la hoja de cálculo. Guárdela entonces si quiere conservarla.

## Lo que todavía no puede hacer

No dibuja gráficos, no muestra imágenes y no tiene tablas dinámicas. No se muestran los colores que
dependen del valor de una celda ni las reglas sobre lo que se puede escribir. Las tablas anteriores a
2007 (`.xls`) y las que tienen contraseña no se pueden abrir.
