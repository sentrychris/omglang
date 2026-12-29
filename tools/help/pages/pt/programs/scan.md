<!-- Translated from English page 72336665. -->

# Digitalizar

Digitaliza páginas com um scanner da sua rede ou ligado por USB, e as salva como PDF ou como imagens.

1. Ponha uma página no vidro, ou uma pilha no alimentador
2. Clique em “Digitalizar”, ou pressione `Enter`
3. Faça isso de novo para mais páginas
4. Clique em “Salvar…”, ou pressione `Ctrl+S`

- “Scanner”: um scanner que é encontrado entra sozinho na lista
- “De onde”: o vidro ou o alimentador. Assim que há papel no alimentador, ele é escolhido, a não ser que
  você tenha escolhido outra coisa
- “Resolução”: a finura. 300 dpi são bons para cartas, 600 para fotografias. Mais do que isso deixa os
  arquivos muito maiores
- “Papel”: o tamanho da página. “Inteira” é tudo o que o scanner alcança

## As páginas

Os botões abaixo de uma página a giram, a levam para outro lugar entre as outras, ou a removem.

- `Page Up`, `Page Down`: as páginas, quando a página tem o teclado
- `Ctrl+L`, `Ctrl+R`: gira a página para a esquerda ou para a direita
- `Delete`: remove a página

Em um PDF todas as páginas ficam em um só arquivo. Como JPEG ou PNG, cada página vira uma imagem, e
várias recebem números. Isso se escolhe onde se escreve o nome.

`Escape` para o scanner. Quando ele não está digitalizando, fecha a janela, e antes pergunta se há
páginas que você não salvou.

## As palavras

“As palavras podem ser pesquisadas” está marcado. As palavras de cada página são lidas depois
que ela é digitalizada, e salvas no PDF, onde ninguém as vê. Assim você pode encontrar a carta
mais tarde pelo que ela diz, copiar dela e ouvi-la em voz alta. Uma página que estava ao
contrário no scanner é girada.

Isso acontece no seu computador. Nada é enviado a lugar nenhum. O que é escrito à mão não é
lido, e nas imagens JPEG e PNG não há lugar para palavras.

## Cópias

“Imprimir…” ou `Ctrl+P` passa as páginas para a janela que [imprime](print.md). Lá você escolhe a
impressora e quantas cópias quer. Páginas digitalizadas dos dois lados são impressas dos dois lados, se a
impressora puder. Para isso não é preciso salvar as páginas.

## Um scanner que pede uma senha

Então uma caixa de diálogo pergunta por ela. Muitos scanners querem só uma senha e nenhum nome. A janela a
esquece quando você a fecha, e ela não é escrita em lugar nenhum. Se o diálogo disser que outros poderiam
ler a senha, o scanner não criptografa o que lhe é enviado. Use então uma que não abra mais nada.

Se a janela perguntar se um scanner ainda é o mesmo, ele mostra um certificado diferente do anterior. Isso
está certo se ele foi configurado de novo. Se ninguém fez isso, pergunte a quem cuida da rede.

## Quando nenhum scanner é encontrado

Funciona com scanners que têm “AirPrint” ou “Mopria” na caixa, como muitas impressoras com scanner. Os
que precisam de um driver próprio não funcionam.

- Ele está ligado, e na mesma rede que este computador?
- “Adicionar um scanner…” recebe o endereço dele. O scanner o mostra no seu menu, quase sempre em “Rede”
- Em um cabo USB pode levar alguns segundos até ele aparecer

No terminal há os comandos [scan](../commands/scan.md) e [scanners](../commands/scanners.md).
[ocr](../commands/ocr.md) lê imagens que você já tem.
