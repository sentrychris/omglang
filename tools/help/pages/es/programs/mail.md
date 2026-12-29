<!-- Translated from English page 8109f095. -->

# Correo

Lee y escribe correos con la cuenta que usted tiene con un proveedor o en un servidor propio.

## Su cuenta

La primera vez pregunta por su nombre, su dirección y su contraseña, y busca los servidores que
corresponden a la dirección. Muestra sus nombres antes de enviarles la contraseña. Si no los
encuentra, su proveedor dice en sus páginas de ayuda cómo se llaman: busque «IMAP» y «SMTP».

- Muchos proveedores quieren una contraseña hecha solo para un programa de correo, una
  «contraseña de aplicación». Se crea en la página del proveedor, donde usted cambia su
  contraseña. Así lo hacen Google, Apple, Yahoo y Fastmail
- Outlook.com y Hotmail ya no dejan entrar a nadie con una contraseña, y Proton Mail solo con un
  programa propio. No funcionan aquí
- «Conservar la contraseña»: se guarda cifrada y se abre cuando usted inicia sesión con su
  contraseña. Sin eso se le pregunta cada vez

En «Archivo» están los ajustes de cada cuenta y «Otra cuenta…».

Si a la misma cuenta llegan correos para otras direcciones, escríbalas en «Sus otras direcciones», en
los ajustes de la cuenta. Entonces «De» las ofrece al escribir, y una respuesta sale de la dirección
a la que se escribió el correo. Su proveedor tiene que permitirlo.

## Leer

A la izquierda están las carpetas, con el número de correos que usted no ha leído. El correo que
elija se muestra debajo de la lista, y cuenta como leído al cabo de un segundo.

- `Up`, `Down`: otro correo; `Enter` lo abre en una ventana propia
- `Ctrl+J`: el siguiente sin leer
- `Ctrl+M`: lo marca como no leído, o como leído
- `Ctrl+D`: le pone una estrella, o se la quita
- `Ctrl+E`: al archivo, si su proveedor tiene uno
- `Delete`: a la papelera. Lo que se borra allí desaparece para siempre
- `Shift` o `Ctrl` con un clic elige varios. Puede arrastrarlos a una carpeta
- `F5`: mira si hay correos nuevos. También llegan solos

«Buscar» encuentra nombres, direcciones y asuntos mientras escribe. `Enter` busca también en los
textos de los correos, primero en este equipo y después en el servidor. Todas las palabras tienen que
estar en el correo. Las palabras que van juntas se ponen entre comillas: `"cup of tea"`.

Los correos que ha abierto y los de los últimos 30 días están en este equipo y se pueden leer sin
red. Lo que haga con ellos mientras tanto se hará después en el servidor.

## Clasificar los correos nuevos

«Reglas para los correos nuevos…», en el menú «Archivo», pone los correos nuevos en carpetas, los
marca como leídos o les pone una estrella. Una regla nombra palabras del remitente, del destinatario
o del asunto, y vale la primera que coincide. «Clasificar los correos como este…», en el menú
«Correo», empieza una regla con el remitente del correo que se muestra.

Las reglas funcionan mientras el programa de correo está en marcha. Un correo que usted devuelve a la
bandeja de entrada se queda allí.

## Invitaciones

Un correo con una invitación muestra para qué es, cuándo y dónde, y pregunta «Sí», «Quizá» o «No».
Su respuesta se envía a quien le invita, y con un sí o un quizá queda en su calendario. Puede
cambiar la respuesta más tarde en el mismo correo. Mientras no pulse un botón no se anota nada, y
nadie se entera de que lo ha leído.

Cuando algo se cancela, o alguien responde a una invitación suya, un botón pone su calendario al
día. Si el correo viene de alguien distinto que la invitación, se dice encima de los botones.

## Escribir

`Ctrl+N` empieza un correo, `Ctrl+R` responde al que se muestra, `Ctrl+Shift+R` responde a todos los
que lo recibieron, y `Ctrl+L` lo reenvía. Mientras escribe un nombre se le ofrecen personas de sus
contactos y otras de las que ha recibido correos o a las que ha escrito: `Down` y `Enter` eligen una.
«Añadir al remitente a los contactos», en el menú «Correo», guarda a alguien.

- `Ctrl+Enter`: lo envía. Sin red espera, y se envía en cuanto la haya
- `Ctrl+S`: lo guarda con sus borradores. Ábralo allí para seguir escribiendo
- «Adjuntar un archivo…»: también puede arrastrar archivos a la ventana
- «Copias…»: otros que también lo reciben. Nadie ve los nombres de «Copia oculta a»

Lo que escribe se guarda mientras lo escribe. Si el equipo se apaga, la ventana vuelve a estar ahí
cuando abra el programa la próxima vez.

Un correo que el servidor rechaza se queda en «Esperando a ser enviados», con el motivo. Ábralo para
cambiarlo y envíelo otra vez.

## Correos firmados y cifrados

Un correo firmado muestra de quién es y que nadie lo ha cambiado. Uno cifrado solo lo pueden leer
quienes lo reciben; cualquier otro lo puede leer todo el que administre un servidor por el camino.
Para ambas cosas necesita una clave: «Sus claves…», en el menú «Archivo», debajo de su dirección,
crea una o la trae de un archivo. Puede ser un certificado de su empresa (S/MIME) o una clave de otro
programa (OpenPGP).

- «Firmar», al escribir un correo: su clave va con él, para que puedan responderle cifrado
- «Cifrar»: hace falta una clave de todos los que reciben el correo. Llega con un correo que ellos
  han firmado, o de un archivo, con «Claves de otras personas…» en el menú «Archivo»
- Encima de un correo firmado pone quién lo ha firmado, o qué es lo que no está bien. «Detalles…»
  dice más
- Cualquiera puede crear una clave con cualquier nombre. Para tener la seguridad, pregunte el número
  a su dueño, por teléfono por ejemplo, y compárelo: «Comparar el número…»
- «Guardar una copia…», en sus claves: sin su clave nadie puede leer los correos cifrados para usted,
  ni siquiera usted

Los demás pueden ver de todos modos quién escribe a quién, y cuándo. «Buscar» no encuentra lo que hay
en los correos cifrados.

## Lo que no se muestra

- Las imágenes que no están en el correo no se piden nunca: el remitente vería cuándo y dónde lo
  lee
- Nada de un correo se ejecuta, y lo que está diseñado como una página lo dibuja un proceso que no
  puede hacer nada más
- Un enlace dice adónde lleva y pregunta antes de abrir el navegador. El nombre del texto puede ser
  otro que el de la página: lea el de la pregunta
- Un archivo que podría ser un programa no se abre desde aquí. Puede guardarlo si sabe quién lo ha
  enviado y por qué
- Un correo cifrado que se cambió por el camino no se muestra, y tampoco uno para una clave que usted
  no tiene. En su lugar se dice eso

## ¿Es seguro?

Lo que va a sus servidores está cifrado, y un servidor tiene que demostrar quién es. Si no puede, se
le pregunta. Siga adelante solo si ese servidor es suyo, o si quien lo administra le ha dicho los
mismos números.

Pero este programa y su cifrado se hicieron como parte de OMG, y nadie de fuera del proyecto los ha
comprobado. No lo use para lo que deba quedar en secreto a cualquier precio.

En el terminal está la orden [mail](../commands/mail.md).
