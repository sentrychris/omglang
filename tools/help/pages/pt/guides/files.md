<!-- Translated from English page 037999ab. -->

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

## Pendrives

Um pen drive aparece um momento depois de conectado: Arquivos o mostra à esquerda, e os seus
arquivos estão em `/media`. Antes de tirá-lo, clique ali no nome dele com o botão direito e
escolha “Ejetar”: uma mensagem diz quando tudo está gravado.

Pen drives e cartões de memória têm FAT32 ou exFAT, que são lidos e escritos. Arquivos do Windows
(NTFS) e do Linux (ext4, btrfs, XFS) só podem ser lidos. Os do Windows podem ser alterados depois de
escolher “Permitir alterações...” no mesmo menu de “Ejetar”. Se um pen drive está criptografado, a
área de trabalho pede a senha dele.

[Pendrives](../programs/sticks.md) apaga um pen drive e o criptografa.

## Câmeras e telefones

Conecte o aparelho com um cabo USB e escolha "Mostrar os arquivos dele" na mensagem que aparece, ou o
nome dele à esquerda em Arquivos. Um telefone precisa estar desbloqueado e pergunta para que serve o
cabo: escolha a transferência de arquivos, seja qual for o nome que o seu telefone dá a isso. Copie
suas fotos de lá para a sua própria pasta, como quaisquer outros arquivos.

As fotos da maioria das câmeras e dos telefones ficam na pasta `DCIM`. Os telefones também aceitam
arquivos; a maioria das câmeras, não. Se você copiou algo para um telefone, escolha "Ejetar" no menu
do nome dele antes de desconectá-lo.

Nesses aparelhos não há lixeira: o programa pergunta antes de apagar algo lá para sempre.

## Backups

Um disco pode estragar e um computador pode ser roubado. [Backups](../programs/backup.md)
guarda versões anteriores dos seus arquivos em um pen drive, também sozinho sempre que ele é
conectado, e recupera arquivos avulsos.

## Arquivos ocultos

Nomes que começam com um ponto não são mostrados. Os programas guardam neles as suas configurações, a maioria em
`~/.config`. `Ctrl+H` os mostra.

## No terminal

[ls](../commands/ls.md) mostra o que há numa pasta, [cp](../commands/cp.md) copia, [mv](../commands/mv.md) move e
renomeia, [find](../commands/find.md) procura arquivos e [grep](../commands/grep.md) palavras neles.
[rm](../commands/rm.md) apaga na hora: não conhece a lixeira.
