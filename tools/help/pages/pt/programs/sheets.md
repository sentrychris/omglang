<!-- Translated from English page b4959e02. -->

# Planilha

Para tabelas que fazem as contas: um orçamento, notas, horas, quanto custa uma viagem.

Ela abre e salva os arquivos do Microsoft Excel desde 2007 (`.xlsx`) e do LibreOffice (`.ods`), e
tabelas como texto puro (`.csv`). “Salvar como PDF…”, no menu “Arquivo”, faz páginas que têm a mesma
aparência em todos os computadores.

## Fórmulas

O que começa com `=` é uma fórmula. Ela mostra o resultado, e o calcula de novo quando muda uma célula
que ela usa.

- `=B2*C2`: o que está em `B2` vezes o que está em `C2`
- `=SUM(B2:B9)`: a soma de todos os números de `B2` a `B9`. `Alt+=` escreve isso para você
- `=IF(D2>100, "much", "little")`: uma de duas coisas
- `=Prices!B2`: uma célula da planilha “Prices”

Você não precisa digitar os nomes das células: clique nelas enquanto escreve a fórmula, ou arraste sobre
várias. Quando você digita as primeiras letras de uma função, uma lista mostra as que combinam. “Função…”,
no menu “Inserir”, tem todas elas e as procura pelo que fazem. Os nomes delas são os ingleses em todos os
idiomas.

Onde se escreve `1,5` para um e meio, como em português, fica um `;` entre as partes de uma função:
`=ROUND(B2; 2)`.

Uma fórmula copiada para outro lugar usa ali outras células: uma linha mais abaixo, ela pega as que estão
uma linha mais abaixo. Um `$` impede isso: `$B$1` é `B1` em qualquer lugar. `F4` o coloca ali.

O que uma célula diz quando não pode ser calculada:

- `#DIV/0!`: algo é dividido por zero
- `#NAME?`: não há função nem nome assim
- `#REF!`: a célula de que se trata foi excluída
- `#VALUE!`: há um texto onde é preciso um número
- `#N/A`: o que se procura não está lá
- `#SPILL!`: o resultado precisa de várias células, e uma delas não está vazia

## Teclas

- `Enter`, `Tab`: termina de escrever e continua, para baixo ou para o lado; com `Shift`, no outro sentido
- `F2`: altera o que está na célula; `Escape` deixa como estava
- `Alt+Enter`: uma nova linha na célula
- `Ctrl+Enter`: escreve o mesmo em todas as células selecionadas
- `Ctrl` com uma seta: até o fim da tabela; com `Shift`, tudo até lá é selecionado
- `Ctrl+Space`, `Shift+Space`: a coluna inteira, a linha inteira; `Ctrl+A` a tabela
- `Ctrl+D`, `Ctrl+R`: copia a primeira célula para baixo, ou para o lado
- `Ctrl+Shift+V`: cola só os valores
- `Ctrl+Z`, `Ctrl+Y`: desfaz o que você fez por último, e faz de novo
- `Ctrl+F`, `F3`: procura, e procura o próximo; `Ctrl+H` substitui
- `Ctrl+G`: vai para uma célula, como `C200`
- `Ctrl+Page Down`, `Ctrl+Page Up`: a próxima planilha, a anterior
- `Ctrl+1`: tudo sobre a aparência das células
- `Ctrl+B`, `Ctrl+I`, `Ctrl+U`: negrito, itálico, sublinhado
- `Ctrl++`, `Ctrl+-`: acrescenta células, remove células
- `Ctrl+;`: a data de hoje
- `F6`: da tabela para as ferramentas, a barra de fórmulas e as planilhas, e de volta

## Com o mouse

Arraste sobre as células para selecioná-las. A soma delas aparece embaixo na janela. Arraste o quadradinho
no canto das células selecionadas para continuá-las: `1` e `2` seguem com 3, 4, 5, uma fórmula é copiada,
uma data avança dia a dia. Arraste a borda do que está selecionado para movê-lo.

Arraste a linha entre duas letras no alto para alargar uma coluna. Dois cliques ali deixam a coluna com a
largura necessária.

## Classificar e filtrar

O menu “Dados” classifica uma tabela pela coluna em que você está, ou com “Classificar…” por até três
delas. “Filtro” põe um botão em cada coluna. A lista dele diz quais linhas são mostradas; as outras ficam
só ocultas, e “Mostrar todas as linhas” as traz de volta. Na primeira linha, `Alt+Down` abre essa lista.
Nas outras células, oferece os textos que já estão na coluna.

“Manter linhas e colunas à vista”, no menu “Exibir”, segura o que está acima e ao lado da célula em que
você está, para que os nomes das colunas continuem ali quando você desce.

## Formatação condicional

As células podem ganhar uma cor conforme o que há nelas: vermelho para tudo o que está abaixo de zero, ou
verde para os dez maiores valores. Selecione as células e escolha “Novo…” em “Formatação condicional”, no
menu “Formatar”. Ali você diz quando a regra vale e que aparência as células têm então. Quando um valor
muda, a cor muda também. O mesmo menu tem ainda:

- “Cores do menor ao maior”: valores pequenos têm uma cor, os grandes outra, e os demais uma cor
  intermediária
- “Barras proporcionais ao valor”: uma barra em cada célula
- “Imagens pequenas”: uma seta, um semáforo ou uma bandeira que diz se o valor é grande ou pequeno

Com uma fórmula, a cor pode depender de outra célula. Para as células de `A2` a `D9`, `=$C2>100`
colore uma linha inteira quando a célula dela na coluna `C` é maior que 100. A fórmula é a da
primeira célula, e as outras usam as células ao lado delas, como quando ela é copiada.

“Todas as regras desta planilha…” mostra a lista das regras, para alterá-las ou removê-las. Quando
duas valem para uma célula, a de cima tem prioridade; “Mover para cima” e “Mover para baixo” mudam a
ordem delas.

## Imprimir

“Página…”, no menu “Arquivo”, tem o papel, o que fica em cima e embaixo de cada página, e as linhas que
se repetem em todas as páginas. Ali, “Em um número fixo de páginas” reduz uma tabela larga até caber em uma
só. Também dá para [imprimir](print.md) só uma parte de uma planilha: selecione antes as células, e escolha
“Só as células selecionadas”.

## Arquivos de outros programas

Outros programas sabem fazer coisas que este não sabe, como gráficos. Quando um arquivo tem algo disso, uma
linha acima da tabela diz o que é. Tudo continua no arquivo até você salvá-lo.

Quando algo fosse se perder, a janela diz o que é antes de salvar. Salve então com outro nome, e o primeiro
arquivo fica como está. Um arquivo `.csv` guarda só uma planilha e só o que as células mostram, sem fórmulas
e sem cores.

Quando um arquivo `.csv` não aparece direito, escolha “Como o arquivo é escrito…” no menu “Arquivo”. Ali
você diz o que fica entre as colunas, e que letras ele usa.

## Seguro de abrir

Uma tabela pode vir de qualquer pessoa. As macros dela nunca são executadas, uma fórmula não pode abrir
programas nem buscar nada na internet, e uma fórmula em um arquivo `.csv` continua sendo texto. Um link só
abre depois de uma pergunta que mostra o endereço dele.

## Depois de uma falha

O que você não salvou é guardado a cada poucos segundos. Se o programa ou o computador parar, a tabela
estará ali de novo na próxima vez que você abrir a planilha. Salve-a então, se quiser ficar com ela.

## O que ela ainda não sabe fazer

Ela não desenha gráficos, não mostra imagens e não tem tabelas dinâmicas. Regras para o que pode ser
digitado não são reconhecidas. Tabelas de antes de 2007 (`.xls`) e as que têm senha não podem ser abertas.
