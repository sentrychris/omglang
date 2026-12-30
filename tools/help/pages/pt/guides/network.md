<!-- Translated from English page 1267be56. -->

# A rede

Como o computador entra na rede, e quem pode chamá-lo.

Com um cabo até um roteador não há nada a fazer: o roteador dá um endereço ao computador. Sem cabo há Wi-Fi, com as
placas e os adaptadores que o OMG OS conhece.

- A página “Rede” das [configurações](../programs/settings.md) mostra como o computador está conectado. Ali você também dá a
  ele um endereço à mão, se alguém lhe disse para fazer isso.
- O [navegador web](../programs/browser.md) abre páginas.
- Quando não funciona, veja [Quando algo dá errado](trouble.md).

## Redes sem fio

Com uma placa ou um adaptador de Wi-Fi que o OMG OS conhece há um sinal na barra. Um clique nele mostra as redes que existem aqui;
escolha a sua, digite a senha dela, e daí em diante o computador se conecta sozinho. “Esquecer” faz com que ele esqueça a rede e a
senha. A página “Rede” das configurações tem a mesma lista, e no terminal é [omg-wifi](../commands/omg-wifi.md).

- O computador conhece dois tipos até agora: as Intel Wireless-AC 9461, 9462 e 9560, AX101, AX201 e AX211 dentro de notebooks com um
  processador Intel da 10ª à 14ª geração e as AX200 e AX210 em qualquer computador, e adaptadores USB com o chip MT7601U. **Uma 9461 de verdade entrou em uma rede até agora**, o ponto de acesso de um
  telefone; ninguém testou um adaptador USB. Conte-nos, por favor, como foi com o seu.
- Os dois precisam de um arquivo do fabricante. O OMG OS o tem, então não há nada a fazer.
- WPA2 e WPA3 com senha funcionam, e redes sem senha também. As de empresas, onde cada pessoa tem um nome e uma senha, ainda não, e
  WEP nunca vai funcionar: ele não protege nada.
- Quando também há um cabo no computador, o cabo é usado.

**A senha está certa, e o computador não entra.** Marque “Mostrar a senha” e olhe para ela. “Teclado”, ao lado, diz quais teclas o
computador acha que você tem: em outro teclado `@`, `"` e `#` ficam em outro lugar. Algumas redes, em prédios e hotéis, só deixam entrar
aparelhos que conhecem. A página “Rede” das configurações mostra o endereço MAC que você informa lá, no aplicativo ou na página deles.

## Quem pode chamar

Outros computadores não podem começar nada com este: todos são recusados, e só um ping da mesma rede é respondido. Isso não importa para o
que você mesmo começa, como abrir uma página.

Um programa que outros devem alcançar precisa de uma regra. Este, `hello.omg`, responde a qualquer navegador web com uma linha:

    ;;;omg
    alloc door := tcp_listen("0.0.0.0", 8000)
    loop true {
        alloc caller := tcp_accept(door)
        tcp_write(caller, string_bytes("HTTP/1.0 200 OK\r\n\r\nHello\n"))
        tcp_close(caller)
    }

Inicie-o com `omg hello.omg`. A página “Firewall” das configurações tem o botão “Adicionar…”: escolha “Outra porta” e digite 8000. Num
segundo terminal é

    admin firewall allow tcp 8000 from network

Outros computadores da casa agora o encontram em `http://ADDRESS:8000`, com o endereço que a página “Rede” das configurações mostra.

A página lista as regras e, abaixo delas, quem quis alcançar um programa aqui e foi recusado; o comando é [firewall](../commands/firewall.md).
`admin firewall remove 1` retira a primeira regra.

Para entrar neste computador a partir de outro, ou para copiar arquivos, ligue “Outros podem entrar aqui” na página “Acesso remoto” das
configurações. Isso também abre o firewall, e diz o que digitar no outro computador. Veja também [sshd](../commands/sshd.md).
