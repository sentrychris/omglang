<!-- Translated from English page 413bdeec. -->

# O que está onde

As pastas do sistema, os serviços em execução, e onde ler o que aconteceu.

- `/home`: uma pasta para cada pessoa
- `/bin`: os programas do sistema
- `/usr/share`: o que eles precisam: fontes, imagens, esta ajuda
- `/opt`: programas que alguém instalou
- `/etc`: as configurações do computador: o nome, os usuários, a rede
- `/var/log`: o que os serviços anotaram
- `/media`: pen drives e cartões de memória
- `/tmp`: por um momento; fica vazia depois de cada início
- `/proc`, `/dev`: não estão no disco: o que o sistema diz de si mesmo, e os dispositivos

Uma [atualização](../commands/omg-update.md) substitui `/bin` e `/usr`. `/home`, `/etc`, `/opt` e `/var` ficam.

## Serviços

Um serviço é um programa que trabalha sem janela, como o do som.
[service](../commands/service.md) os lista:

    service
    service log sound
    admin service restart sound

Cada um é um arquivo pequeno como `/usr/lib/services/sound.toml`. Os seus ficam em
`/etc/services`:

    run = ["/home/ada/clock"]
    user = "ada"

O que está em `/etc` vale antes do que está em `/usr`, linha por linha.

## O que acontece

- [Registros](../programs/logs.md) mostra o que os serviços e o kernel escreveram, com um sinal para
  erros
- [Monitor do sistema](../programs/monitor.md) mostra o que está em execução e o que consome
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md) e [dmesg](../commands/dmesg.md) fazem isso no
  terminal
