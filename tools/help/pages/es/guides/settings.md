<!-- Translated from English page 4783ea64. -->

# Configuración

Los colores, el tamaño, el teclado, el reloj, el sonido, la red y las personas están en una sola
ventana, que el lanzador llama Configuración.

Lo que cambia vale al momento, y solo para usted. La red, la hora, el cortafuegos y la lista de personas son del
ordenador, así que ahí el programa le pide su contraseña.

- **Todo es demasiado pequeño**: la página «Aspecto» lo agranda, hasta tres veces.
- **Difícil de ver, de oír o de pulsar**: la página «Accesibilidad». Vea
  [Ver, oír y manejar](access.md).
- **El idioma equivocado**: la página «Idioma». El escritorio cambia al momento, y un programa cuando
  se vuelve a abrir.
- **Claro u oscuro**, y un color o una imagen para el fondo: también en «Aspecto».
- **Salen letras equivocadas**: la página «Teclado» tiene una lista de 118 teclados. Vea
  [Idiomas y teclados](languages.md).
- **El reloj va mal por horas**: elija su lugar en la página «Fecha y hora». Si es la hora misma la que está mal,
  «Ajustar fecha y hora…» en la misma página la ajusta. Con una red no hace falta: allí hay servidores que dicen qué
  hora es.
- **Otro nombre para el ordenador**: la página «Este equipo». Otros en la red lo encuentran por ese
  nombre.
- **Para trabajar aquí desde otro ordenador**: la página «Acceso remoto».
- **Otros deben poder llegar a un programa de aquí**: la página «Cortafuegos». Vea [La red](network.md).
- **Un teclado, un ratón o unos auriculares sin cable**: la página «Bluetooth» los encuentra y los
  conecta.
- **No hay red**: vea [Cuando algo va mal](trouble.md).
- **La pantalla se bloquea** tras diez minutos sin tocar una tecla, para quienes tienen contraseña. En
  «Aspecto» todavía no se puede cambiar: escriba `lock = 30` en el archivo de abajo para media hora, o
  `0` para nunca.

Todo está en el archivo `~/.config/omg/desktop.toml`, que también puede cambiar con un editor. Un
segundo después el escritorio lo ha visto.
