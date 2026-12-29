<!-- Translated from English page 4c6983a3. -->

# Pastas de rede

Abre pastas de outros computadores: do Windows, de um NAS, e de computadores com SSH.

A janela lista os computadores da sua rede que têm pastas para os outros. Dois cliques em um mostram as
pastas dele, e dois cliques em uma pasta a abrem. Então o [gerenciador de arquivos](files.md) a mostra, e
qualquer programa pode abrir e salvar arquivos ali. No gerenciador de arquivos ela fica à esquerda, e
“Pastas de rede…”, no menu “Ir” dele, abre esta janela.

- Um computador que não está na lista pode ser aberto pelo endereço, como `smb://nas/photos` ou
  `sftp://ada@nas/srv/music`
- Na primeira vez, um computador com SSH mostra a sua chave. Compare-a com a que o próprio computador
  mostra. Você só é perguntado uma vez
- “Como convidado”: sem nome, onde o outro computador permite isso
- “Remover da lista”: esquece um endereço que você abriu antes

A sua senha não é guardada em lugar nenhum: depois que esta janela é fechada, ela é pedida de novo para a
próxima pasta. Quando você sai da sessão, todas as pastas são fechadas.

## Quando algo não funciona

- **Ninguém é encontrado**: muitos computadores não dizem que estão ali. Tente o endereço
- **O nome ou a senha não está certo**: o que conta é o seu nome no outro computador. No Windows costuma
  ser o endereço de e-mail da sua conta lá
- **Ele só conhece o antigo SMB 1**: esse caminho não é seguro, e não é oferecido aqui. Muitas vezes dá
  para escolher um mais novo nas configurações do outro computador
- **Ele não responde mais**: os programas recebem um erro depois de alguns segundos. A pasta volta a
  funcionar quando o computador está de volta

Ainda não dá para compartilhar pastas daqui. Com SSH, outros computadores podem chegar às suas: veja
[sshd](../commands/sshd.md). Em um terminal há [omg-folder](../commands/omg-folder.md).
