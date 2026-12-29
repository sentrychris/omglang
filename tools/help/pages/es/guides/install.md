<!-- Translated from English page a955b7d9. -->

# Instalación

Cómo pasa OMG OS de una memoria USB o una imagen a un disco del equipo.

OMG OS puede ocupar un disco entero, y entonces **todo lo que hay en él se pierde**. O usa el
espacio libre de un disco con Windows o Linux y deja el resto como está. Las dos cosas se han
probado solo en máquinas virtuales y nunca en un equipo de verdad: use uno cuyo disco se pueda
perder, o [haga antes una copia](files.md) de todos los archivos.

1. Arranque el equipo desde la memoria o la imagen.
2. Abra «Instalar OMG OS» en el lanzador, o escriba `admin omg-install` en el terminal.
3. Elija el disco. Los que no se pueden usar dicen por qué. Si tiene bastante espacio libre,
   elija si se conserva todo lo que hay en él.
4. Póngale un nombre al equipo, y diga dónde está.
5. Diga si sus archivos se van a cifrar. Entonces nadie que se lleve el disco puede leerlos, y
   el equipo pide una contraseña cada vez que arranca. **Si la olvida, los archivos se
   pierden.** Esto no se puede cambiar después.
6. La última pregunta muestra otra vez qué disco es, qué se pierde y qué se queda, y dice qué
   palabras tiene que escribir. Antes de eso no se escribe nada.

Después escribe, lo lee todo otra vez y compara. Saque la memoria y arranque de nuevo. El
sistema nuevo pregunta quién lo usa.

El disco necesita sitio para el sistema dos veces, porque una
[actualización](../commands/omg-update.md) se pone junto al que está en marcha, y unos 150 MB
más. Pueden arrancarlo equipos con BIOS y con UEFI, pero no mientras Secure Boot esté activado:
eso se desactiva en la configuración del equipo.

## Junto a Windows o Linux

El equipo tiene que arrancar con UEFI, y el disco tiene que tener 1 GB o más que no pertenezca
a ninguna partición. Antes de eso:

- **Copie sus archivos** en otro sitio. Un error en la tabla de un disco hace que no se pueda
  leer nada de él
- **Haga sitio**: en Windows, el programa para administrar discos puede reducir una partición.
  Deje como está lo que quede libre
- **Tenga a mano la clave de recuperación** si Windows cifra su disco (BitLocker). Puede que la
  pida después
- **Apague Windows del todo**: mantenga pulsada la tecla Mayús al hacer clic en el botón. Si
  no, solo duerme, y sus archivos siguen abiertos

Cuando arranca el equipo, OMG OS muestra los otros sistemas durante cinco segundos, y un número
arranca uno. También el escritorio puede reiniciar en ellos, allí donde se apaga.
[omg-start](../commands/omg-start.md) cambia el orden.

## Un sistema instalado ya no arranca

Arranque desde la memoria, abra «Instalar OMG OS», elija el disco y «Reparar el sistema que
contiene». Eso pone el sistema de la memoria junto al que hay en el disco. Todo lo que hay en
`/home` y `/etc` se queda. Una versión más nueva en una memoria llega al disco de la misma
manera.

Si en cambio la ventana dice que sus archivos están dañados, no se puede reparar, y «Continuar»
borra el disco. ¿Todavía arranca? Entonces haga primero allí una [copia de
seguridad](../programs/backup.md) en otra memoria: dice qué archivos no se pudieron guardar.
Después instale OMG OS de nuevo y recupere sus archivos de la copia de seguridad.

[omg-install](../commands/omg-install.md) explica lo que se puede hacer en el terminal.
