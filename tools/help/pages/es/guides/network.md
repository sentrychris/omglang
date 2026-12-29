<!-- Translated from English page 1267be56. -->

# La red

Cómo entra el ordenador en la red y quién puede llamarlo.

Con un cable al router no hay que hacer nada: el router da una dirección al ordenador. Sin cable hay
wifi, con las tarjetas y los adaptadores que OMG OS conoce.

- La página «Red» de la [configuración](../programs/settings.md) muestra cómo está conectado el
  ordenador. Allí también le da una dirección a mano, si alguien le ha dicho que lo haga.
- El [navegador web](../programs/browser.md) abre páginas.
- Si no funciona, vea [Cuando algo va mal](trouble.md).

## Redes inalámbricas

Con una tarjeta o un adaptador de wifi que OMG OS conozca hay un símbolo en la barra. Un clic en él muestra las
redes que hay aquí; elija la suya, escriba su contraseña, y desde entonces el ordenador se conecta solo.
«Olvidar» hace que olvide la red y la contraseña. La página «Red» de la configuración tiene la misma lista, y en
el terminal es [omg-wifi](../commands/omg-wifi.md).

- El ordenador conoce por ahora dos clases: las Intel Wireless-AC 9461, 9462 y 9560, AX101, AX201 y AX211 dentro de portátiles
  con un procesador Intel de 10.ª a 14.ª generación y las AX200 y AX210 en cualquier ordenador, y adaptadores USB con el chip MT7601U. **Una 9461 de verdad se ha conectado
  hasta ahora a una red**, el punto de acceso de un teléfono; nadie ha probado un adaptador USB. Cuéntenos, por
  favor, cómo ha ido con el suyo.
- Las dos necesitan un archivo de su fabricante. OMG OS lo tiene, así que no hay nada que hacer.
- Funcionan WPA2 y WPA3 con contraseña, y las redes sin ella. Las de empresas, donde cada persona tiene un nombre y una
  contraseña, todavía no, y WEP nunca funcionará: no protege nada.
- Cuando también hay un cable en el ordenador, se usa el cable.

**La contraseña es correcta, y el ordenador no entra.** Marque «Mostrar la contraseña» y mírela. «Teclado», al
lado, dice qué teclas cree el ordenador que tiene usted: en otro teclado `@`, `"` y `#` están en otro sitio. Algunas
redes, en bloques de pisos y hoteles, solo dejan entrar a dispositivos que conocen. La página «Red» de la
configuración muestra la dirección MAC que hay que escribir allí, en su aplicación o en su página.

## Quién puede llamar

Otros ordenadores no pueden empezar nada con este: se rechaza a todos, y solo se responde a un ping de la misma red. Eso no
importa para lo que empieza usted, como abrir una página.

Un programa al que otros deban llegar necesita una regla. Este, `hello.omg`, responde a cualquier navegador web con
una línea:

    ;;;omg
    alloc door := tcp_listen("0.0.0.0", 8000)
    loop true {
        alloc caller := tcp_accept(door)
        tcp_write(caller, string_bytes("HTTP/1.0 200 OK\r\n\r\nHello\n"))
        tcp_close(caller)
    }

Inícielo con `omg hello.omg`. La página «Cortafuegos» de la configuración tiene el botón «Añadir…»: elija «Otro puerto» y
escriba 8000. En un segundo terminal es

    admin firewall allow tcp 8000 from network

Otros ordenadores de la casa lo encuentran ahora en `http://ADDRESS:8000`, con la dirección que muestra la página «Red» de la
configuración.

La página enumera las reglas y, debajo, quién quiso llegar a un programa de aquí y fue rechazado; la orden es
[firewall](../commands/firewall.md). `admin firewall remove 1` quita la primera regla.

Para iniciar sesión en este ordenador desde otro, o para copiar archivos, active «Otros pueden entrar aquí» en la página
«Acceso remoto» de la configuración. Eso abre también el cortafuegos, y dice qué escribir en el otro ordenador. Vea también
[sshd](../commands/sshd.md).
