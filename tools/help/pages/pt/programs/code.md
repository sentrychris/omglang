<!-- Translated from English page ab752edb. -->

# OMG Code

Para programas em OMG e os projetos de que fazem parte: diz o que está errado enquanto você
escreve, compila e executa programas, e os percorre linha por linha.

“Abrir uma pasta…” no menu “Arquivo” abre um projeto, “Novo projeto…” cria um. Os arquivos
ficam à esquerda. Como no
[editor de texto](edit.md), um texto que não foi salvo está lá de novo na próxima vez.

## Enquanto você escreve

- `Ctrl+Space`: nomes que podem vir a seguir; `Enter` escolhe um, e eles também aparecem
  sozinhos
- `Ctrl+I`: o que é o nome em que está o cursor; deixar o ponteiro sobre um nome faz o mesmo
- `F8`, `Shift+F8`: o próximo problema, o anterior; `Alt+Enter` sugere como corrigi-lo
- `Ctrl+Shift+I`: coloca as linhas em ordem

Uma linha vermelha embaixo de uma palavra é um erro; uma amarela, algo que vale a pena olhar.

## Orientar-se

- `F12`: onde um nome foi criado, também com `Ctrl` e um clique; `Alt+Left` volta
- `Shift+F12`: todos os lugares em que ele é usado
- `F2`: dá a ele outro nome, em todos os arquivos de uma vez
- `Ctrl+P`: um arquivo, por algumas letras do nome
- `Ctrl+Shift+O`, `Ctrl+T`: um nome neste arquivo, no projeto todo
- `Ctrl+Shift+F`, `Ctrl+Shift+H`: procura um texto em todos os arquivos, substitui-o neles

## Executar

- `F5`: executa o programa no depurador; `Ctrl+F5` o executa sem ele
- `F7`: compila-o, como um arquivo que funciona sozinho
- `Shift+F5`: encerra-o
- `Ctrl+Shift+U`, `Ctrl+Shift+M`: o que ele escreveu, todos os problemas

“Terminal” no menu “Exibir” abre uma linha de comando na pasta do projeto. No alto você
escolhe qual programa é executado: o que está vendo, ou sempre o mesmo. “Argumentos…” no menu
“Programa” são as palavras que vêm depois do nome dele.

## No depurador

- `F9`: um ponto de interrupção nesta linha; o programa para antes dela. Um clique ao lado do
  número da linha faz o mesmo
- `F5`: continua
- `F10`, `F11`, `Shift+F11`: avança uma linha, entra na chamada, sai da função
- `F6`: pausa o programa

Enquanto o programa está parado, o painel lateral mostra as variáveis dele e quem chamou quem,
e o ponteiro sobre um nome mostra o valor. `F2` ou um clique duplo em uma variável altera o
valor dela. “Condição…” no menu de um ponto de interrupção faz com que ele só pare às vezes,
por exemplo com `n > 100`. Ele também para em uma exceção que ninguém trata, antes que o
programa termine. [`omg-debug`](../commands/omg-debug.md) faz o mesmo em um terminal.

## Com git

As cores ao lado do texto mostram quais linhas são novas ou mudaram desde o último commit.
`Ctrl+Shift+G` lista os arquivos que mudaram; marque os que pertencem ao mesmo commit, diga o
que você fez e faça o commit com `Ctrl+K` e `Ctrl+Enter`. No menu “Git” estão os branches e o
histórico, e de lá você envia os commits para outros. Há mais no comando
[git](../commands/git.md).
