<!-- Translated from English page c779f794. -->

# Calendario

Muestra qué ocurre y cuándo: citas, cumpleaños, festivos e invitaciones, por mes, por semana, por
día o como lista, y también lo que hay que hacer.

- Dos clics en un día, o en una hora, anotan algo ahí. Arrastre por varios días u horas para algo
  que dure más
- Arrastre un evento a otro día u otra hora, o arrastre su borde para alargarlo o acortarlo
- Dos clics en un evento lo abren. «Repetición» es para lo que ocurre una y otra vez,
  «Recordatorio» para un aviso antes de que empiece, también con esta ventana cerrada
- Cuando algo se repite, se le pregunta si se refiere a «Solo este», «Este y todos los siguientes»
  o «Toda la serie»
- `Ctrl+Z` deshace lo último que hizo, también si eliminó algo

A la izquierda están sus calendarios. Un clic en la casilla delante de uno lo oculta. Con el botón
derecho del ratón están su nombre, su color y «Guardar en un archivo…». Los cumpleaños son los de
sus [contactos](contacts.md). En ese calendario, el botón derecho ofrece «Recordatorios de
cumpleaños…», para un aviso el mismo día o unos días antes.

Las horas son las de su reloj. Para un evento en otro país, elija su zona horaria: se muestra a la
hora que sea entonces aquí, también cuando el cambio de hora solo se hace en uno de los dos.

## Tareas

Una tarea es algo que hay que hacer, con fecha límite o sin ella. «Tareas», junto al mes y la
semana, las muestra todas. Escriba en el campo de arriba y pulse `Enter` para añadir otra. Un clic
en la casilla de una tarea la marca como hecha. La que se repite vuelve para la próxima vez.

- Dos clics en una tarea la abren para cambiar la fecha, la prioridad, el recordatorio y las notas
- Las que tienen fecha aparecen también en el mes, la semana y el día. Arrástrelas a otro día
- «Mostrar también las hechas» muestra las que ya están marcadas

## Teclas

- `Ctrl+N`: un evento nuevo
- `Ctrl+Shift+N`: una tarea nueva
- `Space`: marca una tarea como hecha, en la lista de tareas
- `Up`, `Down`, `Left`, `Right`: a otro día u otra hora. Con `Shift` se eligen varios
- `Enter`: abre el evento, o anota algo donde usted está
- `Alt+Up`, `Alt+Down`: al evento anterior o siguiente
- `Page Up`, `Page Down`: el mes, la semana o el día anterior o siguiente
- `Alt+1` a `Alt+5`: día, semana, mes, lista y tareas
- `Ctrl+T`: hoy
- `Ctrl+G`: cualquier otro día
- `Ctrl+F`: buscar
- `Ctrl+P`: imprimir

## Lo mismo en su teléfono

«Cuentas…» añade el servidor en el que su teléfono guarda los calendarios, con su dirección de
correo o el nombre del servidor. Desde entonces, lo que usted cambia aquí llega allí enseguida, y
lo que se cambia allí llega aquí en menos de un cuarto de hora. Sin conexión puede seguir, y sus
cambios se envían más tarde. Funciona con servidores CalDAV, como Nextcloud, Radicale y los de
muchos proveedores de correo. Algunos quieren una contraseña que usted crea en sus páginas para un
solo programa.

Google solo deja leer a programas como este, con la dirección secreta que muestran los ajustes de
su calendario, y lo mismo hace Microsoft con un calendario que se publica allí: «Suscribirse a un
calendario…» acepta una dirección así. También sirve para festivos, partidos y horarios.

## Invitaciones

«Invitados» es para quienes deben venir. Al guardar, se le pregunta si reciben un correo. Lo que
responden vuelve por correo, y [Correo](mail.md) lo pone en el calendario. Lo mismo hace con las
invitaciones que otros le envían. Puede responderlas allí o aquí.

«Buscar una hora libre…», debajo de los invitados, muestra un día con una fila para cada uno y
cuándo está ocupado, y «Siguiente hora libre» encuentra la próxima que les va bien a todos. `Left`
y `Right` avanzan o retroceden media hora, `Up` y `Down` un día. Funciona cuando su cuenta está en
un servidor que tiene también los calendarios de sus invitados, como en una empresa o una familia.
El servidor dice cuándo están ocupados, pero no con qué. De los demás no se sabe nada.

## Impresión

`Ctrl+P` imprime un mes, semanas, días con sus horas, una lista o sus tareas, de un día a otro.
«Guardar como PDF…» crea en su lugar un archivo.

## Archivos

«Traer de un archivo…» lee archivos `.ics`, que casi todos los calendarios saben escribir. También
puede soltarlos en la ventana. En un terminal, [omg-agenda](../commands/omg-agenda.md) trabaja con
los mismos calendarios.
