<!-- Translated from English page 87373059. -->

# Pessoas e senhas

Várias pessoas podem usar o computador, cada uma com seus próprios arquivos, configurações e
programas.

A primeira é criada quando o sistema inicia pela primeira vez. Essa pessoa pode mudar o
sistema. Outras são adicionadas na página “Pessoas” das
[configurações](../programs/settings.md), onde você também diz quem mais pode fazer isso.

- Ninguém pode ler os arquivos dos outros, a menos que eles permitam: veja
  [chmod](../commands/chmod.md).
- Sua senha é mudada na mesma página, ou com [passwd](../commands/passwd.md).
- Um computador com uma só pessoa sem senha inicia sem perguntar.
- A tecla do logotipo e `L` bloqueiam a tela. Ela se bloqueia sozinha depois de dez minutos,
  se você tiver uma senha.

## Para o sistema todo

Instalar o sistema, os serviços e os arquivos dos outros exigem mais permissões do que o
trabalho de todo dia. Os programas então pedem a **sua** senha, que vale só para aquela vez.
No terminal, o comando [admin](../commands/admin.md) faz isso:

    admin service restart sound

Digite sua senha só quando tiver acabado de pedir algo que precisa dela.

## Uma senha esquecida

Alguém que pode mudar o sistema pode lhe dar uma nova, na página “Pessoas”. Quando não há
mais ninguém, os arquivos do disco só podem ser alcançados a partir de outro sistema: na
tela de entrada não há como contornar a senha.
