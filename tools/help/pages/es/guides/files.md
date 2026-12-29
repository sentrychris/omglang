<!-- Translated from English page 037999ab. -->

# Archivos y carpetas

Lo que usted hace está en su carpeta personal, y el programa Archivos la muestra.

Todo el mundo tiene una: `/home/ada` es de Ada, y nadie más puede mirar dentro. En el terminal, `~`
la representa. Los textos nuevos, las imágenes de la pantalla y lo que extrae también están ahí.

- **Encontrar algo**: `Ctrl+F` en [Archivos](../programs/files.md) busca nombres en la carpeta
  abierta y en todas las que contiene. «Buscar también dentro de los archivos», en el menú Ver, busca
  textos por lo que hay en ellos.
- **Recuperar algo**: lo que tira está en la papelera, a la izquierda en Archivos, hasta que la
  vacía. Arrástrelo fuera, o elija «Devolver a su sitio» con el botón derecho. `Ctrl+Z` deshace lo
  último que hizo.
- **Elegir otro programa** para un tipo de archivo: botón derecho, «Abrir con», «Otro programa» y
  «Usarlo siempre para este tipo de archivo».
- **Extraer un archivo comprimido** (`.zip`, `.tar.gz` y otros): dos clics en él, o «Extraer aquí».
  «Comprimir» crea uno.
- **Hacer sitio**: [Espacio en disco](../programs/space.md) muestra lo que más ocupa. Lo que está en
  la papelera ocupa sitio hasta que se vacía.

## Memorias USB

Una memoria USB aparece un momento después de conectarla: Archivos la muestra a la izquierda, y
sus archivos están en `/media`. Antes de sacarla, haga clic allí en su nombre con el botón
derecho y elija «Expulsar»: un mensaje dice cuándo está todo escrito.

Las memorias y tarjetas tienen FAT32 o exFAT, que se leen y se escriben. Los archivos de Windows
(NTFS) y Linux (ext4, btrfs, XFS) solo se pueden leer. Los de Windows se pueden cambiar después de elegir
«Permitir cambios...» en el mismo menú que «Expulsar». Si una memoria está cifrada, el escritorio
pide su contraseña.

[Memorias USB](../programs/sticks.md) borra una memoria y la cifra.

## Cámaras y teléfonos

Conéctelo con un cable USB y elija "Mostrar sus archivos" en el mensaje que aparece, o su
nombre a la izquierda en Archivos. Un teléfono tiene que estar desbloqueado, y pregunta para
qué es el cable: elija transferir archivos, lo llame como lo llame su teléfono. Copie sus fotos
desde allí a su propia carpeta, como cualquier otro archivo.

Las fotos de la mayoría de las cámaras y los teléfonos están en la carpeta `DCIM`. Los
teléfonos también aceptan archivos; la mayoría de las cámaras, no. Si ha copiado algo a un
teléfono, elija "Expulsar" en el menú de su nombre antes de desconectarlo.

En estos aparatos no hay papelera: el programa pregunta antes de eliminar algo allí para
siempre.

## Copias de seguridad

Un disco puede estropearse y un equipo puede ser robado. [Copias de
seguridad](../programs/backup.md) guarda versiones anteriores de sus archivos en una memoria,
también por sí solo cada vez que se conecta, y recupera archivos sueltos.

## Archivos ocultos

Los nombres que empiezan por un punto no se muestran. Los programas guardan en ellos su
configuración, la mayoría en `~/.config`. `Ctrl+H` los muestra.

## En el terminal

[ls](../commands/ls.md) muestra lo que hay en una carpeta, [cp](../commands/cp.md) copia,
[mv](../commands/mv.md) mueve y cambia nombres, [find](../commands/find.md) busca archivos y
[grep](../commands/grep.md) palabras en ellos. [rm](../commands/rm.md) borra al momento: no conoce la
papelera.
