<!-- Translated from English page 6cd4b5ca. -->

# Pendrives

Abre, ejeta, apaga e criptografa os pen drives conectados.

Escolha um na lista e clique em um dos botões abaixo:

- **Mostrar os arquivos**: abre o pen drive em [Arquivos](files.md)
- **Ejetar**: grava tudo e diz quando o pen drive pode ser retirado, ou que um programa ainda o
  usa
- **Abrir…**: para um pen drive criptografado, depois da senha dele. Se o Windows o
  criptografou (BitLocker), a chave de recuperação também o abre, e os arquivos dele só podem
  ser lidos
- **Senha…**: dá outra senha a um pen drive criptografado
- **Apagar…**: deixa o pen drive como novo. **Tudo o que está nele se perde.** Pergunta um nome
  e o formato

O formato é FAT32 ou exFAT. Todo aparelho sabe ler FAT32, mas um arquivo pode ter no máximo 4
GB. exFAT aceita arquivos de qualquer tamanho, e aparelhos antigos não o conhecem.

Com “Criptografá-lo com uma senha”, ninguém consegue ler o pen drive sem saber a senha. O OMG
OS e o Linux conseguem abri-lo, o Windows não. **Se você esquecer a senha, os arquivos estão
perdidos.**

Apagar não remove os arquivos antigos, só o que diz onde eles estão. Alguém com as ferramentas
certas pode encontrá-los, a não ser que o pen drive já estivesse criptografado.

No terminal, [omg-sticks](../commands/omg-sticks.md) faz o mesmo.
