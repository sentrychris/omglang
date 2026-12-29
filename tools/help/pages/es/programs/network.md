<!-- Translated from English page 4c6983a3. -->

# Carpetas de red

Abre carpetas de otros ordenadores: de Windows, de un NAS, y de ordenadores con SSH.

Muestra los ordenadores de su red que tienen carpetas para otros. Dos clics en uno muestran sus
carpetas, y dos clics en una carpeta la abren. Entonces la muestra el
[gestor de archivos](files.md), y cualquier programa puede abrir y guardar archivos allí. En el
gestor de archivos está a la izquierda, y «Carpetas de red…», en su menú «Ir», abre esta ventana.

- Un ordenador que no está en la lista se puede abrir por su dirección, como `smb://nas/photos` o
  `sftp://ada@nas/srv/music`
- La primera vez, un ordenador con SSH muestra su clave. Compárela con la que muestra el propio
  ordenador. Solo se le pregunta una vez
- «Como invitado»: sin nombre, donde el otro ordenador lo permite
- «Quitar de la lista»: olvida una dirección que abrió antes

Su contraseña no se guarda en ninguna parte: una vez cerrada esta ventana, se vuelve a pedir para la
carpeta siguiente. Cuando cierra la sesión, se cierran todas las carpetas.

## Cuando algo no funciona

- **No se encuentra a nadie**: muchos ordenadores no dicen que están ahí. Pruebe con la dirección
- **El nombre o la contraseña no son correctos**: lo que cuenta es su nombre en el otro ordenador. En
  Windows suele ser la dirección de correo de su cuenta allí
- **Solo conoce el viejo SMB 1**: ese camino no es seguro, y aquí no se ofrece. A menudo se puede elegir
  uno más nuevo en la configuración del otro ordenador
- **Ya no responde**: los programas reciben un error después de unos segundos. La carpeta vuelve a
  funcionar cuando el ordenador está de vuelta

Desde aquí todavía no se pueden compartir carpetas. Con SSH, otros ordenadores pueden llegar a las
suyas: vea [sshd](../commands/sshd.md). En un terminal está [omg-folder](../commands/omg-folder.md).
