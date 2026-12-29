<!-- Translated from English page 8109f095. -->

# E-mail

Lê e escreve e-mails com a conta que você tem em um provedor ou em um servidor próprio.

## Sua conta

Na primeira vez, o programa pergunta seu nome, seu endereço e sua senha, e procura os servidores que
pertencem ao endereço. Ele mostra os nomes deles antes de mandar a senha para lá. Se não os encontrar, seu
provedor diz nas páginas de ajuda como eles se chamam: procure por “IMAP” e “SMTP”.

- Muitos provedores querem uma senha feita só para um programa de e-mail, uma “senha de app”. Você a cria
  na página deles, onde muda a sua senha. Google, Apple, Yahoo e Fastmail fazem assim
- Outlook.com e Hotmail não deixam mais ninguém entrar com uma senha, e o Proton Mail só com um programa
  próprio. Eles não funcionam aqui
- “Guardar a senha”: ela é guardada criptografada, e se abre quando você entra com a sua senha. Sem isso,
  ela é pedida todas as vezes

Em “Arquivo” estão as configurações de cada conta e “Outra conta…”.

Se na mesma conta chegam e-mails para outros endereços, escreva-os em “Seus outros endereços”, nas
configurações da conta. Então “De” os oferece quando você escreve, e uma resposta sai do endereço para
o qual o e-mail foi escrito. Seu provedor precisa permitir isso.

## Ler

À esquerda ficam as pastas, com o número de e-mails que você não leu. O e-mail que você escolhe aparece
abaixo da lista, e conta como lido depois de um segundo.

- `Up`, `Down`: outro e-mail; `Enter` o abre em uma janela própria
- `Ctrl+J`: o próximo não lido
- `Ctrl+M`: marca como não lido, ou como lido
- `Ctrl+D`: dá uma estrela, ou tira a estrela
- `Ctrl+E`: para o arquivo morto, se o seu provedor tiver um
- `Delete`: para a lixeira. O que é excluído lá some para sempre
- `Shift` ou `Ctrl` com um clique escolhe vários. Você pode arrastá-los para uma pasta
- `F5`: procura e-mails novos. Eles também chegam sozinhos

“Pesquisar” encontra nomes, endereços e assuntos enquanto você digita. `Enter` procura também nos
textos dos e-mails, primeiro neste computador e depois no servidor. Todas as palavras precisam estar
no e-mail. Palavras que ficam juntas vão entre aspas: `"cup of tea"`.

Os e-mails que você abriu e os dos últimos 30 dias ficam neste computador, e podem ser lidos sem rede. O que
você fizer com eles nesse meio-tempo é feito depois no servidor.

## Organizar os e-mails novos

“Regras para e-mails novos…”, no menu “Arquivo”, põe os e-mails novos em pastas, marca-os como lidos
ou dá uma estrela a eles. Uma regra traz palavras do remetente, do destinatário ou do assunto, e vale
a primeira que corresponder. “Organizar e-mails como este…”, no menu “E-mail”, começa uma regra com o
remetente do e-mail mostrado.

As regras funcionam enquanto o programa de e-mail está em execução. Um e-mail que você traz de volta
para a caixa de entrada fica lá.

## Convites

Um e-mail com um convite mostra para que é, quando e onde, e pergunta “Sim”, “Talvez” ou “Não”. Sua resposta é
enviada a quem convida você, e com um sim ou um talvez o evento fica no seu calendário. Você pode mudar a
resposta depois, no mesmo e-mail. Enquanto você não apertar um botão, nada é anotado, e ninguém fica sabendo que
você o leu.

Quando algo é cancelado, ou alguém responde a um convite seu, um botão atualiza o seu calendário. Se o e-mail
vem de alguém diferente do convite, isso é dito acima dos botões.

## Escrever

`Ctrl+N` começa um e-mail, `Ctrl+R` responde ao que está aberto, `Ctrl+Shift+R` responde a todos que o
receberam, e `Ctrl+L` o encaminha. Enquanto você digita um nome, são oferecidas pessoas dos seus contatos e
aquelas de quem você recebeu e-mails ou a quem escreveu: `Down` e `Enter` escolhem uma. “Adicionar o remetente aos
contatos”, no menu “E-mail”, guarda alguém.

- `Ctrl+Enter`: envia. Sem rede ele espera, e é enviado assim que houver uma
- `Ctrl+S`: guarda com os seus rascunhos. Abra-o lá para continuar
- “Anexar um arquivo…”: você também pode arrastar arquivos para a janela
- “Cópias…”: outros que também recebem. Ninguém vê os nomes em “Cópia oculta para”

O que você escreve é salvo enquanto você escreve. Se o computador desligar, a janela estará lá de novo quando
você abrir o programa da próxima vez.

Um e-mail que o servidor recusa fica em “Aguardando envio”, com o motivo. Abra-o para mudá-lo, e envie de novo.

## E-mails assinados e criptografados

Um e-mail assinado mostra de quem é e que ninguém o alterou. Um criptografado só pode ser lido por
quem o recebe; qualquer outro pode ser lido por todos os que cuidam de um servidor no caminho. Para as
duas coisas você precisa de uma chave: “Suas chaves…” no menu “Arquivo”, abaixo do seu endereço, cria
uma ou a traz de um arquivo. Pode ser um certificado da sua empresa (S/MIME) ou uma chave de outro
programa (OpenPGP).

- “Assinar”, quando você escreve um e-mail: sua chave vai junto, para que possam responder de forma
  criptografada
- “Criptografar”: é preciso uma chave de todos os que recebem o e-mail. Ela vem com um e-mail que eles
  assinaram, ou de um arquivo, com “Chaves de outras pessoas…” no menu “Arquivo”
- Acima de um e-mail assinado está escrito quem o assinou, ou o que está errado. “Detalhes…” diz mais
- Qualquer pessoa pode criar uma chave com qualquer nome. Para ter certeza, pergunte o número a quem
  ela pertence, por telefone, por exemplo, e compare: “Comparar o número…”
- “Salvar uma cópia…”, nas suas chaves: sem a sua chave ninguém consegue ler os e-mails criptografados
  para você, nem você

Outros ainda podem ver quem escreve para quem, e quando. “Pesquisar” não encontra o que está nos
e-mails criptografados.

## O que não é mostrado

- Imagens que não estão no e-mail nunca são buscadas: o remetente veria quando e onde você o lê
- Nada em um e-mail é executado, e o que é feito como uma página é desenhado por um processo que não pode fazer
  mais nada
- Um link diz aonde leva, e pergunta antes de abrir o navegador. O nome no texto pode ser outro que não o da
  página: leia o que está na pergunta
- Um arquivo que poderia ser um programa não é aberto daqui. Você pode salvá-lo se souber quem o enviou e por quê
- Um e-mail criptografado que foi alterado no caminho não é mostrado, nem um para uma chave que você
  não tem. No lugar dele, isso é dito

## É seguro?

O que vai para os seus servidores é criptografado, e um servidor precisa mostrar quem é. Se não puder, você é
perguntado. Só continue se esse servidor for seu, ou se quem cuida dele tiver dito a você os mesmos números.

Mas este programa e a criptografia dele foram feitos como parte do OMG, e ninguém de fora do projeto os verificou.
Não o use para o que precisa ficar em segredo a qualquer preço.

No terminal há o comando [mail](../commands/mail.md).
