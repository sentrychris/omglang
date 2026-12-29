<!-- Translated from English page 13d86247. -->

# Programar tareas únicas o periódicas

El ordenador puede hacer algo por usted a la hora que elija, una vez o una y otra vez, también cuando no
ha iniciado sesión. Para eso tiene que estar encendido.

## Una vez

[at](../commands/at.md) recibe órdenes y las ejecuta más tarde. Escriba esto en un
[terminal](terminal.md), y termine la lista de órdenes con `Ctrl+D`:

    at 5pm
    cp -r ~/documents ~/copy

`atq` muestra lo que está esperando, y `atrm` lo quita.

## Una y otra vez

[crontab](../commands/crontab.md) guarda una tabla con una línea para cada tarea. Esto la abre en
un editor:

    crontab -e

Una línea empieza con minuto, hora, día, mes y día de la semana, y `*` significa «siempre». Después va la
orden:

    30 9 * * mon-fri  sh ~/bin/report.sh
    @daily            sh ~/bin/tidy.sh

La primera se ejecuta los días laborables a las nueve y media, y solo si el ordenador está encendido entonces o
como mucho tres horas después. La segunda se ejecuta una vez al día, y se recupera si el ordenador estaba
apagado.

`crontab --next` dice cuándo empieza cada una la próxima vez, y así se ve si una línea significa lo que
usted quiere.

## Qué ha sido de ello

En la pantalla no aparece nada. Lo que escriben las órdenes está en un archivo con su nombre:

    less /var/log/cron/ada.log

Si algo funciona en el terminal y no a su hora, quizá sea un programa que no está en `/bin`, `/usr/bin`,
`/opt/bin` ni `~/.local/bin`: escriba su ruta completa en la tabla.

## Cuando cambia la hora

Las horas son las del reloj de su escritorio. Una tarea a las dos y media se ejecuta a las tres la noche en
que falta esa hora, y solo una vez la noche en que se repite.
