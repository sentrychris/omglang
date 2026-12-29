<!-- Translated from English page 98553190. -->

# O terminal

Uma janela em que você digita comandos, e o computador responde com letras.

Abra “Terminal” no menu de programas. A linha que espera por você termina em `$`. Digite
isto e pressione `Enter`:

    ls

Esses são os nomes dos seus arquivos. Um comando é uma palavra, e o que vem depois diz mais:
`ls -l Pictures` lista a pasta Pictures com tamanhos e datas.

## Os dez primeiros

- [ls](../commands/ls.md): o que há em uma pasta
- [cd](../commands/sh.md): entra em uma pasta: `cd Pictures`, `cd ..` sai dela, `cd` volta
  para casa
- [pwd](../commands/pwd.md): onde você está
- [cat](../commands/cat.md), [less](../commands/less.md): mostra um texto; no less, `q`
  termina
- [cp](../commands/cp.md), [mv](../commands/mv.md), [rm](../commands/rm.md): copia, move,
  exclui; aqui não há lixeira
- [mkdir](../commands/mkdir.md): cria uma pasta
- [grep](../commands/grep.md): as linhas que têm uma palavra
- [nano](../commands/nano.md): muda um texto, aqui mesmo; também há o [vi](../commands/vi.md)
- [man](../commands/man.md): a página sobre um comando: `man cp`

## Digitar menos

- `Tab` completa um nome, e duas vezes mostra o que é possível
- `Up` traz de volta o comando anterior, `Ctrl+R` procura um mais antigo
- `!!` vale pelo último comando: `admin !!` o executa de novo como administrador
- `*` vale por quaisquer letras: `ls *.jpg`
- Arquivos podem ser arrastados do programa Arquivos para o terminal

Um nome com um espaço precisa de aspas: `cat "my letter.txt"`.

## Parar algo

- `Ctrl+C` termina o programa em execução
- `Ctrl+Z` o suspende; `fg` continua com ele, `bg` também, mas em segundo plano
- `Ctrl+D` em uma linha vazia sai

## Juntar comandos

O que um comando escreve pode ser lido pelo próximo, com `|` entre eles. Os cinco maiores
arquivos de uma pasta:

    du -a Pictures | sort -n -r | head -n 5

E `>` escreve em um arquivo:

    ls -l > list.txt

O que havia em `list.txt` então se perde; `>>` escreve no final.

## Um comando seu

Escreva as linhas em um arquivo, por exemplo `hello`:

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

e faça dele um programa:

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md) traz a linguagem toda em resumo.
