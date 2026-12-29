<!-- Translated from English page 13d86247. -->

# Agendar tarefas únicas ou recorrentes

O computador pode fazer algo por você na hora que você escolher, uma vez ou repetidamente, também quando
você não está conectado. Para isso ele precisa estar ligado.

## Uma vez

[at](../commands/at.md) recebe comandos e os executa mais tarde. Digite isto num
[terminal](terminal.md), e termine a lista de comandos com `Ctrl+D`:

    at 5pm
    cp -r ~/documents ~/copy

`atq` mostra o que está esperando, e `atrm` o retira.

## Repetidamente

[crontab](../commands/crontab.md) mantém uma tabela com uma linha para cada tarefa. Isto a abre num
editor:

    crontab -e

Uma linha começa com minuto, hora, dia, mês e dia da semana, e `*` quer dizer “sempre”. Depois vem o
comando:

    30 9 * * mon-fri  sh ~/bin/report.sh
    @daily            sh ~/bin/tidy.sh

O primeiro é executado nos dias úteis às nove e meia, e só se o computador estiver ligado nessa hora ou no máximo três
horas depois. O segundo é executado uma vez por dia, e é recuperado se o computador estava desligado.

`crontab --next` diz quando cada um começa da próxima vez, e assim você vê se uma linha significa o que
você quer.

## No que deu

Nada aparece na tela. O que os comandos escrevem está num arquivo com o seu nome:

    less /var/log/cron/ada.log

Se algo funciona no terminal e não na sua hora, talvez seja um programa que não está em `/bin`, `/usr/bin`,
`/opt/bin` ou `~/.local/bin`: escreva o caminho completo dele na tabela.

## Quando o horário muda

As horas são as do relógio da sua área de trabalho. Uma tarefa às duas e meia vem às três horas na noite em que
essa hora não existe, e só uma vez na noite em que ela vem duas vezes.
