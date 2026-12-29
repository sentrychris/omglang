<!-- Translated from English page b5eb81be. -->

# Cuando algo va mal

Qué probar, y dónde mirar.

## Un programa no responde

A los cinco segundos su ventana palidece, y un mensaje pregunta si hay que terminarlo. Su botón de la barra
tiene «Terminar el programa» en el menú del botón derecho. El [monitor del sistema](../programs/monitor.md)
puede terminar todo lo que es suyo, y también [kill](../commands/kill.md) en el terminal. Lo que no estaba
guardado se pierde; el editor de texto conserva su texto de todos modos.

## El escritorio no responde

`Ctrl+Alt+Backspace` lo termina con todos sus programas, y lleva a la pantalla de inicio de sesión.

## El ordenador no arranca después de una actualización

Arránquelo otra vez: tras un intento fallido vuelve por sí solo el sistema de antes de la actualización.
Para elegir a mano, mantenga pulsada la barra espaciadora mientras arranca el ordenador. Si no arranca
ninguno de los dos, [una memoria USB repara el disco](install.md).

## El disco está lleno

Vacíe la papelera, y mire con [Espacio en disco](../programs/space.md) qué es grande. Mientras no quepa nada,
los programas no pueden guardar.

## La memoria está llena

Los programas y lo que tienen abierto necesitan memoria. Cuando queda poca, un mensaje lo dice y nombra
el programa que más tiene: ciérrelo, o cierre algo de lo que hay abierto en él. Cuando no queda nada, el
sistema termina el programa que más tiene, y un mensaje dice cuál era. El
[monitor del sistema](../programs/monitor.md) muestra cuánta tiene cada uno.

## No hay red

La página «Red» de la configuración dice lo que el ordenador sabe. En el terminal:

    cat /proc/net/status

- `card none`: no hay tarjeta de red, o es una que OMG OS no conoce.
- `link down`: mire el cable.
- Wifi: [omg-wifi](../commands/omg-wifi.md) dice cómo está y qué falló la última vez.
- `state asking`: el router aún no ha dado una dirección. ¿Está encendido?
- `state taken`: otro ordenador tiene la dirección que se escribió a mano.
- Una página no se abre por su nombre, pero otras sí: lo que falta es el servidor, no su red.
- Otros no pueden llegar a un programa de aquí: necesita una regla, vea [La red](network.md).

## No hay sonido

¿Está silenciado? La barra tiene un signo con un altavoz, y en él un control para cada programa. Si no está
el signo, no se encontró ninguna tarjeta de sonido, o el servicio ha terminado: `service log sound` dice por
qué, y `admin service restart sound` lo inicia de nuevo.

## Letras equivocadas

Elija su teclado en la página «Teclado» de la configuración. En los teclados con dos alfabetos, el signo de la
barra dice cuál está puesto.

## Una orden dice «Permission denied»

El archivo es de otra persona. `ls -l` dice de quién. Para los archivos del propio sistema está
[admin](../commands/admin.md).

## Alguien debería mirarlo

Esto es lo que más dice a quien conoce el sistema:

    uname -a
    dmesg > kernel.txt
    service > services.txt

Se puede enviar como archivos. Léalos antes: los nombres de sus archivos y programas pueden estar en ellos.
