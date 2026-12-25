<!-- Translated from English page ca6f91c3. -->

# Arquivos e pastas

O que você faz fica na sua pasta pessoal, e o programa Arquivos a mostra.

Cada um tem a sua: `/home/ada` é da Ada, e ninguém mais pode olhar dentro. No terminal, `~` a representa. Textos
novos, imagens da tela e o que você extrai também estão lá.

- **Encontrar algo**: `Ctrl+F` em [Arquivos](../programs/files.md) procura nomes na pasta aberta e em todas dentro
  dela. “Pesquisar também dentro dos arquivos”, no menu Exibir, procura textos pelo que há neles.
- **Recuperar algo**: o que você joga fora está na lixeira, à esquerda em Arquivos, até que a esvazie. Arraste
  para fora, ou escolha “Devolver ao lugar” com o botão direito. `Ctrl+Z` desfaz a última coisa que você fez.
- **Escolher outro programa** para um tipo de arquivo: botão direito, “Abrir com”, “Outro programa” e “Usar
  sempre para este tipo de arquivo”.
- **Extrair um arquivo compactado** (`.zip`, `.tar.gz` e outros): dois cliques nele, ou “Extrair aqui”.
  “Compactar” cria um.
- **Liberar espaço**: [Espaço em disco](../programs/space.md) mostra o que ocupa mais. O que está na lixeira ocupa
  espaço até que ela seja esvaziada.

## Pen drives

Um pen drive aparece um momento depois de conectado: Arquivos o mostra à esquerda, e os seus arquivos estão em
`/media`. Antes de tirá-lo, espere até que tudo esteja copiado e mais alguns segundos: então tudo está nele.

Pen drives e cartões de memória de até 32 GB em geral têm FAT32, que é lido e escrito.

## Arquivos ocultos

Nomes que começam com um ponto não são mostrados. Os programas guardam neles as suas configurações, a maioria em
`~/.config`. `Ctrl+H` os mostra.

## No terminal

[ls](../commands/ls.md) mostra o que há numa pasta, [cp](../commands/cp.md) copia, [mv](../commands/mv.md) move e
renomeia, [find](../commands/find.md) procura arquivos e [grep](../commands/grep.md) palavras neles.
[rm](../commands/rm.md) apaga na hora: não conhece a lixeira.
