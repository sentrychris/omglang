<!-- Translated from English page db183d46. -->

# Quando algo dá errado

O que tentar, e onde olhar.

## Um programa não responde

Depois de cinco segundos a janela dele fica pálida, e uma mensagem pergunta se ele deve ser encerrado. O botão dele na barra tem
“Encerrar o programa” no menu do botão direito. O [monitor do sistema](../programs/monitor.md) pode encerrar tudo o que é seu, e
[kill](../commands/kill.md) no terminal também. O que não estava salvo nele se perde; o editor de texto guarda o seu texto mesmo
assim.

## A área de trabalho não responde

`Ctrl+Alt+Backspace` a encerra com todos os programas nela, e leva à tela de entrada.

## O computador não inicia depois de uma atualização

Inicie-o outra vez: depois de uma tentativa que falhou, o sistema de antes da atualização volta sozinho. Para escolher
você mesmo, segure a barra de espaço enquanto o computador inicia. Se nenhum dos dois iniciar, [um pendrive repara o
disco](install.md).

## O disco está cheio

Esvazie a lixeira, e veja com [Espaço em disco](../programs/space.md) o que é grande. Enquanto nada couber, os programas não
conseguem salvar.

## A memória está cheia

Os programas e o que está aberto neles precisam de memória. Quando resta pouca, uma mensagem diz isso e
indica o programa que tem mais: feche-o, ou feche parte do que está aberto nele. Quando não resta nenhuma,
o sistema encerra o programa que tem mais, e uma mensagem diz qual era. O
[monitor do sistema](../programs/monitor.md) mostra quanta cada um tem.

## Sem rede

A página “Rede” das configurações diz o que o computador sabe. No terminal:

    cat /proc/net/status

- `card none`: não há placa de rede, ou é uma que o OMG OS não conhece.
- `link down`: olhe o cabo.
- Wi-Fi: [omg-wifi](../commands/omg-wifi.md) diz como está e o que deu errado por último.
- `state asking`: o roteador ainda não deu um endereço. Ele está ligado?
- `state taken`: outro computador tem o endereço que foi digitado à mão.
- Uma página não abre pelo nome, mas outras sim: o servidor está fora, não a sua rede.
- Outros não alcançam um programa daqui: ele precisa de uma regra, veja [A rede](network.md).

## Um dispositivo Bluetooth não se conecta

Mantenha pressionado o botão de Bluetooth, ou o de ligar, até uma luz piscar: só então outros
podem encontrá-lo. Depois escolha “Procurar dispositivos” na página “Bluetooth” das configurações.
A mesma página diz se o adaptador do computador não funciona, e por quê. Se o dispositivo esteve
depois com outro computador, escolha “Esquecer…” e conecte-o outra vez. A senha de um disco
criptografado é pedida antes de haver Bluetooth: para isso é preciso o teclado do computador, ou
um com cabo.
Fones conectados a um telefone muitas vezes não respondem a mais ninguém: desconecte-os primeiro lá.

## Sem som

Está mudo? A barra tem um sinal com um alto-falante, e nele um controle para cada programa. Se não há sinal, nenhuma placa de som foi
encontrada, ou o serviço terminou: `service log sound` diz por quê, e `admin service restart sound` o inicia de novo.

## Os outros não me ouvem

Clique em “Experimentar o microfone” na página “Som” das configurações e fale: a barra ao lado tem de se mover. Se ela quase não se
move, leve para a direita o controle acima dela. Se há vários microfones, escolha o certo. Alguns fones têm um interruptor próprio.
Enquanto um programa está ouvindo, há um microfone vermelho na barra da borda da tela, e um clique nele diz qual é.

## Letras erradas

Escolha o seu teclado na página “Teclado” das configurações. Em teclados com dois alfabetos, o sinal na barra diz qual está ligado.

## Um comando diz “Permission denied”

O arquivo é de outra pessoa. `ls -l` diz de quem. Para os arquivos do próprio sistema há [admin](../commands/admin.md).

## Alguém deveria dar uma olhada

Isto é o que mais diz a quem conhece o sistema:

    uname -a
    dmesg > kernel.txt
    service > services.txt

Pode ser enviado como arquivos. Leia-os antes: os nomes dos seus arquivos e programas podem estar neles.
