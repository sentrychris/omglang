<!-- Translated from English page c779f794. -->

# Calendário

Mostra o que acontece e quando: compromissos, aniversários, feriados e convites, por mês, por
semana, por dia ou como lista, e também o que há para fazer.

- Dois cliques em um dia, ou em uma hora, anotam algo ali. Arraste por vários dias ou horas para
  algo que dure mais
- Arraste um evento para outro dia ou outra hora, ou arraste a borda dele para que dure mais ou
  menos
- Dois cliques em um evento o abrem. “Repetição” é para o que acontece repetidamente, “Lembrete”
  para um aviso antes de começar, mesmo com esta janela fechada
- Quando algo se repete, o programa pergunta se você quer dizer “Só este”, “Este e todos os
  seguintes” ou “A série inteira”
- `Ctrl+Z` desfaz a última coisa que você fez, mesmo uma exclusão

À esquerda estão os seus calendários. Um clique na caixa na frente de um deles o oculta. Com o
botão direito do mouse você encontra o nome, a cor e “Salvar em um arquivo…”. Os aniversários são
os dos seus [contatos](contacts.md). Nesse calendário, o botão direito oferece “Lembretes de
aniversário…”, para um aviso no mesmo dia ou alguns dias antes.

As horas são as do seu relógio. Para um evento em outro país, escolha o fuso horário dele: ele é
mostrado na hora que for aqui naquele momento, mesmo quando só um dos dois muda para o horário de
verão.

## Tarefas

Uma tarefa é algo a fazer, com ou sem prazo. “Tarefas”, ao lado do mês e da semana, mostra
todas elas. Escreva no campo de cima e pressione `Enter` para adicionar mais uma. Um clique na
caixa de uma tarefa a marca como concluída. A que se repete volta para a próxima vez.

- Dois cliques em uma tarefa a abrem para mudar o prazo, a prioridade, o lembrete e as notas
- As que têm data também aparecem no mês, na semana e no dia. Arraste-as para outro dia
- “Mostrar também as concluídas” mostra as que já foram marcadas

## Teclas

- `Ctrl+N`: um novo evento
- `Ctrl+Shift+N`: uma nova tarefa
- `Space`: marca uma tarefa como concluída, na lista de tarefas
- `Up`, `Down`, `Left`, `Right`: para outro dia ou outra hora. Com `Shift`, vários são escolhidos
- `Enter`: abre o evento, ou anota algo onde você está
- `Alt+Up`, `Alt+Down`: para o evento anterior ou seguinte
- `Page Up`, `Page Down`: o mês, a semana ou o dia anterior ou seguinte
- `Alt+1` a `Alt+5`: dia, semana, mês, lista e tarefas
- `Ctrl+T`: hoje
- `Ctrl+G`: qualquer outro dia
- `Ctrl+F`: pesquisar
- `Ctrl+P`: imprimir

## O mesmo no seu telefone

“Contas…” adiciona o servidor em que o seu telefone guarda os calendários, pelo seu endereço de
e-mail ou pelo nome do servidor. A partir daí, o que você altera aqui vai para lá na hora, e o que
é alterado lá chega aqui em até quinze minutos. Sem conexão você pode continuar, e as suas
alterações são enviadas mais tarde. Funciona com servidores CalDAV, como Nextcloud, Radicale e os
de muitos provedores de e-mail. Alguns deles querem uma senha que você cria nas páginas deles para
um só programa.

O Google só deixa programas como este ler, com o endereço secreto que as configurações do Google
Agenda mostram, e a Microsoft faz o mesmo com um calendário publicado lá: “Assinar um calendário…”
aceita um endereço desses. Isso também serve para feriados, jogos e horários.

## Convites

“Convidados” é para quem deve vir. Quando você salva, o programa pergunta se eles devem receber um
e-mail. O que eles respondem volta por e-mail, e o [E-mail](mail.md) põe a resposta no calendário.
Ele faz o mesmo com os convites que outras pessoas enviam a você. Você pode responder a eles lá ou
aqui.

“Encontrar um horário…”, abaixo dos convidados, mostra um dia com uma linha para cada um deles e
quando estão ocupados, e “Próximo horário livre” encontra o próximo que serve para todos. `Left` e
`Right` voltam ou avançam meia hora, `Up` e `Down` um dia. Funciona quando a sua conta está em um
servidor que também tem os calendários dos seus convidados, como em uma empresa ou uma família. O
servidor diz quando eles estão ocupados, mas não com o quê. Dos outros não se sabe nada.

## Impressão

`Ctrl+P` imprime um mês, semanas, dias com as horas, uma lista ou as suas tarefas, de um dia até
outro. “Salvar como PDF…” cria um arquivo em vez disso.

## Arquivos

“Trazer de um arquivo…” lê arquivos `.ics`, que quase todo calendário sabe escrever. Você também
pode soltá-los na janela. Em um terminal, o [omg-agenda](../commands/omg-agenda.md) trabalha com os
mesmos calendários.
