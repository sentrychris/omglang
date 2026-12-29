<!-- Translated from English page 413bdeec. -->

# Qué hay y dónde

Las carpetas del sistema, los servicios en marcha y dónde leer lo que ha ocurrido.

- `/home`: una carpeta para cada persona
- `/bin`: los programas del sistema
- `/usr/share`: lo que necesitan: tipos de letra, imágenes, esta ayuda
- `/opt`: programas que alguien ha instalado
- `/etc`: la configuración del ordenador: su nombre, sus usuarios, su red
- `/var/log`: lo que han anotado los servicios
- `/media`: memorias USB y tarjetas de memoria
- `/tmp`: para un momento; queda vacía después de cada arranque
- `/proc`, `/dev`: no están en el disco: lo que el sistema dice de sí mismo, y los dispositivos

Una [actualización](../commands/omg-update.md) sustituye `/bin` y `/usr`. `/home`, `/etc`, `/opt` y `/var` se quedan.

## Servicios

Un servicio es un programa que trabaja sin ventana, como el del sonido.
[service](../commands/service.md) los enumera:

    service
    service log sound
    admin service restart sound

Cada uno es un archivo pequeño como `/usr/lib/services/sound.toml`. Los suyos están en
`/etc/services`:

    run = ["/home/ada/clock"]
    user = "ada"

El de `/etc` cuenta antes que el de `/usr`, línea por línea.

## Lo que ocurre

- [Registros](../programs/logs.md) muestra lo que han escrito los servicios y el núcleo, con una señal
  para los errores
- [Monitor del sistema](../programs/monitor.md) muestra lo que está en marcha y lo que consume
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md) y [dmesg](../commands/dmesg.md) lo hacen en el
  terminal
