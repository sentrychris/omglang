<!-- Translated from English page fcaf536f. -->

# Editor de texto

Para cartas e anotações, e para programas.

Ele nunca pergunta se deve salvar quando você fecha a janela: um texto que não foi salvo
está lá de novo na próxima vez, com um ponto antes do nome, mesmo depois de uma falha. O
arquivo em si só muda quando você o salva com `Ctrl+S`.

## Teclas

- `Ctrl+N`, `Ctrl+O`, `Ctrl+S`: um texto novo, abre um, salva-o
- `Ctrl+Shift+S`: salva-o com outro nome
- `Ctrl+P`: [imprime-o](print.md), salvo ou não
- `Ctrl+W`: fecha este texto; `Ctrl+Page Up`, `Ctrl+Page Down` vão para os outros
- `Ctrl+F`, `F3`: procura, e procura o próximo; `Ctrl+H` substitui
- `Ctrl+G`: vai para uma linha
- `Tab`, `Shift+Tab`: move as linhas selecionadas para a direita, para a esquerda
- `Ctrl+D`: a linha mais uma vez; `Ctrl+Shift+K` a exclui
- `Alt+Up`, `Alt+Down`: move a linha
- `Ctrl++`, `Ctrl+-`: maior, menor

## Para programas

- `F5`: executa-o; `Ctrl+F5` com palavras depois do nome; `Shift+F5` o para
- `F6`: constrói-o
- `F7`: verifica-o, e `F8` vai para o próximo erro; ao salvar, ele também é verificado
- `Ctrl+Shift+I`: coloca-o em ordem
- `Ctrl+/`: transforma as linhas em comentários, ou o contrário
- `Ctrl+B`: para o outro parêntese

O que você procura é um padrão: `.` é qualquer letra, `[0-9]+` um número e `\.` um ponto.

## Arquivos de computadores antigos

Um programa antigo pode gravar em outro conjunto de caracteres que não é UTF-8, como
Windows-1251. O editor descobre qual, mostra-o embaixo e salva o arquivo no mesmo. Se as
letras estiverem erradas, escolha “Caracteres” no menu “Arquivo”, e ali o conjunto em que
elas ficam certas.
