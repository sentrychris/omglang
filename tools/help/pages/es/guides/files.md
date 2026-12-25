<!-- Translated from English page ca6f91c3. -->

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

Una memoria USB aparece un momento después de conectarla: Archivos la muestra a la izquierda, y sus
archivos están en `/media`. Antes de sacarla, espere a que todo esté copiado y unos segundos más:
entonces todo está en la memoria.

Las memorias y tarjetas de hasta 32 GB suelen tener FAT32, que se lee y se escribe.

## Archivos ocultos

Los nombres que empiezan por un punto no se muestran. Los programas guardan en ellos su
configuración, la mayoría en `~/.config`. `Ctrl+H` los muestra.

## En el terminal

[ls](../commands/ls.md) muestra lo que hay en una carpeta, [cp](../commands/cp.md) copia,
[mv](../commands/mv.md) mueve y cambia nombres, [find](../commands/find.md) busca archivos y
[grep](../commands/grep.md) palabras en ellos. [rm](../commands/rm.md) borra al momento: no conoce la
papelera.
