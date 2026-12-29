<!-- Translated from English page 04d210e5. -->

# Documentos

Mostra arquivos PDF: livros, formulários, slides, tudo o que é feito para ter a mesma aparência em toda
parte.

- `Page Down`, `Page Up` ou a roda: adiante, para trás; `Ctrl+Page Down` uma página inteira
- `Ctrl+Home`, `Ctrl+End`: a primeira página, a última
- `Ctrl+G`: para uma página, pelo número
- `Ctrl++`, `Ctrl+-` ou a roda com `Ctrl`: maior, menor
- `Ctrl+1`: a página inteira; `Ctrl+2`: da largura da janela; `Ctrl+0`: como no papel
- `Ctrl+R`: gira as páginas. O arquivo fica como está
- `F9`: o sumário e pequenas imagens de todas as páginas, ao lado
- `Ctrl+F`: encontra palavras; `F3` o próximo lugar, `Shift+F3` o anterior
- `Ctrl+C`: copia as palavras que você marcou com o mouse
- `Alt+Left`: de volta para onde você estava antes de seguir um link
- `F5`: uma apresentação, uma página depois da outra na tela inteira; `Escape` a termina
- `Ctrl+P`: imprime o documento, veja [Imprimir](print.md)
- `Ctrl+H`, `Ctrl+U`, `Ctrl+K`: realça as palavras que você marcou, sublinha, risca
- `Ctrl+S`: salva o que você preencheu ou escreveu; `Ctrl+Shift+S` salva uma cópia

Cada documento abre na página em que você o deixou. Quando o arquivo dele muda, a janela mostra o novo.

Um documento bloqueado pede a senha. A janela não a guarda.

## Formulários

Onde você pode preencher algo, a página é azul-clara. Clique ali, ou vá de campo em campo com `Tab`.
`Space` marca uma caixa, `Enter` termina uma linha. `Ctrl+Z` desfaz o que você fez por último.

Nada está no arquivo até você salvar. A janela pergunta antes de fechar com algo que não foi salvo. Você
também pode imprimir um formulário sem salvá-lo.

Os números e as datas têm a aparência que o autor quer. Escreva-os como preferir: a janela diz o que está
errado quando não consegue ler um. As somas comuns são calculadas enquanto você escreve. Quando um
formulário tem outras, a janela diz que você mesmo precisa preenchê-las.

Um botão que envia um formulário pela internet não faz nada aqui. Salve o formulário e envie o arquivo.

Se alguém assinou o documento, a janela pergunta antes da primeira mudança, porque depois dela a
assinatura pode não valer mais. Alguns autores não permitem que seus formulários sejam preenchidos; a
janela diz isso.

## Notas

Marque palavras com o mouse e pressione `Ctrl+H`. O botão com a caneta tem mais: uma folha com uma nota,
palavras que você escreve na página, e desenhar. Ele também muda as cores. Clique em uma nota para
escolhê-la, e pressione `Enter` para lê-la ou `Delete` para removê-la.

Uma lista de todas as notas fica ao lado. Elas são guardadas no documento quando você o salva, e assim os
outros também as veem.

## Páginas digitalizadas

Uma página digitalizada é uma imagem. A janela lê as palavras que há nela um momento depois de
você chegar à página. Então você pode marcá-las e copiá-las, e o leitor de tela as diz. Quando
você procura algo, todas as páginas são lidas, o que leva um ou dois segundos para cada uma.

“Tornar pesquisáveis as páginas digitalizadas”, no menu “Páginas”, escreve essas palavras no
documento, onde ninguém as vê, para que outros programas também as encontrem. Salve-o para
mantê-las.

O que é impresso é lido, o que é escrito à mão não. Em cópias ruins há erros: compare nomes e
números com a imagem.

## Páginas

`F9` mostra imagens pequenas de todas as páginas, e o menu “Páginas” tem o que se pode fazer com elas.
Escolha uma com um clique, várias com `Ctrl` ou `Shift`, e gire, mova ou remova. Você também pode
arrastá-las com o mouse para outro lugar, ou pressionar `Alt+Up`, `Alt+Down` e `Delete`. `Ctrl+Z` desfaz.

“Inserir outro documento…” põe todas as páginas de outro arquivo PDF atrás das que você escolheu. “Salvar
estas páginas como…” faz delas um documento próprio.

Quando você salva, as páginas que removeu somem do arquivo, com tudo o que havia nelas.

As páginas de um documento que alguém assinou têm de ficar como estão. Mesmo assim, você pode salvar
algumas delas como um documento próprio, sem a assinatura.

## Assinar

“Assinar…” no menu “Arquivo” põe a sua assinatura no documento. Clique onde ela deve ficar, ou pressione
`Enter`. Na primeira vez, você cria a sua assinatura: um nome e uma senha. Se uma autoridade lhe deu uma
como arquivo (`.p12` ou `.pfx`), use essa. Guarde uma cópia dela, e a senha: ninguém pode devolvê-las a
você.

Quando alguém assinou um documento, uma linha acima da página diz quem, e se a assinatura está correta.
Em “Assinaturas…” você vê quando ele foi assinado, o que foi alterado depois, e o documento como era
então.

Qualquer pessoa pode escrever qualquer nome em uma assinatura. Cada assinatura tem um número: pergunte-o
à pessoa, por telefone por exemplo, e compare os dois. Depois diga que você conhece essa assinatura. Não
se verifica se alguém retirou a sua.

Um serviço na internet pode confirmar quando você assinou, para que os outros não precisem acreditar no
seu relógio. Marque “Pedir a um serviço que confirme a hora” e escreva abaixo o endereço dele, como a
autoridade o indica. O serviço recebe um número e não fica sabendo nada do documento.

Alguns documentos determinam quais campos têm de ficar como estão depois de uma assinatura. A janela diz
isso antes de você assinar, e depois ninguém mais pode alterar esses campos aqui.

## Seguro para abrir

Um documento pode vir de qualquer pessoa. Nada do que há nele é executado, e um que está danificado ou
feito para causar dano não consegue derrubar a janela. Um link para a web só abre depois de uma pergunta
que mostra o endereço dele.

## O que ainda não sabe fazer

Não muda o que há nas páginas. Chaves em cartões não podem ser usadas para assinar.

Em um terminal, [pdftotext](../commands/pdftotext.md) escreve o texto de um documento,
[pdfinfo](../commands/pdfinfo.md) diz o que se sabe sobre ele, e
[pdftoppm](../commands/pdftoppm.md) faz imagens das suas páginas.
[pdfunite](../commands/pdfunite.md) junta documentos, e
[pdfseparate](../commands/pdfseparate.md) separa um. [ocr](../commands/ocr.md) lê páginas
digitalizadas.
