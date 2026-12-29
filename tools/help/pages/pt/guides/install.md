<!-- Translated from English page a955b7d9. -->

# Instalação

Como o OMG OS passa de um pen drive ou de uma imagem para um disco do computador.

O OMG OS pode ocupar um disco inteiro, e então **tudo o que está nele se perde**. Ou usa o
espaço livre de um disco com Windows ou Linux e deixa o resto como está. As duas coisas só
foram testadas em máquinas virtuais e nunca em um computador de verdade: use um cujo disco
possa ser perdido, ou [faça antes uma cópia](files.md) de todos os arquivos.

1. Inicie o computador pelo pen drive ou pela imagem.
2. Abra “Instalar o OMG OS” no menu de programas, ou digite `admin omg-install` no terminal.
3. Escolha o disco. Os que não podem ser usados dizem por quê. Se houver espaço livre
   suficiente, escolha se tudo o que está nele deve ser mantido.
4. Dê um nome ao computador, e diga onde ele está.
5. Diga se os seus arquivos devem ser criptografados. Então ninguém que leve o disco consegue
   lê-los, e o computador pede uma senha cada vez que inicia. **Se você a esquecer, os arquivos
   estão perdidos.** Isso não pode ser mudado depois.
6. A última pergunta mostra mais uma vez qual é o disco, o que se perde e o que fica, e diz
   quais palavras você precisa digitar. Antes disso nada é gravado.

Depois ele grava, lê tudo de volta e compara. Tire o pen drive e inicie de novo. O novo sistema
pergunta quem o usa.

O disco precisa de espaço para o sistema duas vezes, porque uma
[atualização](../commands/omg-update.md) fica ao lado do que está em uso, e de uns 150 MB a
mais. Computadores com BIOS e com UEFI podem iniciá-lo, mas não enquanto o Secure Boot estiver
ligado: isso se desliga na configuração do computador.

## Ao lado do Windows ou do Linux

O computador precisa iniciar com UEFI, e o disco precisa ter 1 GB ou mais que não pertença a
nenhuma partição. Antes disso:

- **Copie os seus arquivos** para outro lugar. Um erro na tabela de um disco torna tudo nele
  ilegível
- **Abra espaço**: no Windows, o programa que gerencia discos pode reduzir uma partição. Deixe
  como está o que ficar livre
- **Tenha à mão a chave de recuperação** se o Windows criptografa o disco dele (BitLocker). Ele
  pode pedi-la depois
- **Desligue o Windows por completo**: segure Shift ao clicar no botão. Senão ele só dorme, e
  os arquivos dele continuam abertos

Quando o computador inicia, o OMG OS mostra os outros sistemas por cinco segundos, e um número
inicia um deles. A área de trabalho também pode reiniciar neles, ali onde se desliga.
[omg-start](../commands/omg-start.md) muda a ordem.

## Um sistema instalado não inicia mais

Inicie pelo pen drive, abra “Instalar o OMG OS”, escolha o disco e “Consertar o sistema que
está nele”. Isso põe o sistema do pen drive ao lado do que está no disco. Tudo em `/home` e
`/etc` fica. Uma versão mais nova em um pen drive chega ao disco da mesma maneira.

Se, em vez disso, a janela diz que os arquivos dele estão danificados, ele não pode ser
consertado, e “Continuar” apaga o disco. Ele ainda inicia? Então faça primeiro nele um
[backup](../programs/backup.md) em outro pen drive: ele diz quais arquivos não puderam ser
salvos. Depois instale o OMG OS de novo e recupere seus arquivos do backup.

[omg-install](../commands/omg-install.md) explica o que se pode fazer no terminal.
