<!-- Translated from English page 87373059. -->

# Personas y contraseñas

Varias personas pueden usar el equipo, cada una con sus propios archivos, su configuración y
sus programas.

La primera se crea cuando el sistema arranca por primera vez. Esa persona puede cambiar el
sistema. Otras se añaden en la página «Personas» de la
[configuración](../programs/settings.md), donde también se dice quién más puede hacerlo.

- Nadie puede leer los archivos de los demás, a no ser que lo permitan: vea
  [chmod](../commands/chmod.md).
- Su contraseña se cambia en la misma página o con [passwd](../commands/passwd.md).
- Un equipo con una sola persona sin contraseña arranca sin preguntar.
- La tecla del logotipo y `L` bloquean la pantalla. Se bloquea sola a los diez minutos si
  tiene contraseña.

## Para todo el sistema

Instalar el sistema, los servicios y los archivos de otros requieren más permisos de los que
se tienen en el trabajo diario. Entonces los programas piden **su** contraseña, que vale
solo para esa vez. En el terminal lo hace la orden [admin](../commands/admin.md):

    admin service restart sound

Escriba su contraseña solo cuando acabe de pedir algo que la necesita.

## Una contraseña olvidada

Alguien que puede cambiar el sistema puede darle una nueva, en la página «Personas». Si no
hay nadie más, a los archivos del disco solo se llega desde otro sistema: desde la pantalla
de inicio de sesión no hay forma de evitar la contraseña.
