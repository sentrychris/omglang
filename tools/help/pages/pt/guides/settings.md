<!-- Translated from English page 4783ea64. -->

# Configurações

Cores, tamanho, teclado, relógio, som, rede e pessoas estão numa só janela, que o menu de programas chama de
Configurações.

O que você muda vale na hora, e só para você. A rede, a hora, o firewall e a lista de pessoas são do computador, por
isso ali o programa pede a sua senha.

- **Tudo é pequeno demais**: a página “Aparência” aumenta tudo, até três vezes.
- **Difícil de ver, de ouvir ou de pressionar**: a página “Acessibilidade”. Veja
  [Ver, ouvir e manusear](access.md).
- **O idioma errado**: a página “Idioma”. A área de trabalho muda na hora, e um programa quando é aberto de novo.
- **Claro ou escuro**, e uma cor ou uma imagem para o fundo: também “Aparência”.
- **Aparecem as letras erradas**: a página “Teclado” tem uma lista de 118 teclados. Veja
  [Idiomas e teclados](languages.md).
- **O relógio erra por horas**: escolha o seu lugar na página “Data e hora”. Quando a própria hora está errada,
  “Acertar data e hora…” na mesma página a acerta. Com uma rede isso não é preciso: lá há servidores que dizem que horas
  são.
- **Outro nome para o computador**: a página “Este computador”. Outros na rede o encontram por esse
  nome.
- **Para trabalhar aqui a partir de outro computador**: a página “Acesso remoto”.
- **Outros devem alcançar um programa daqui**: a página “Firewall”. Veja [A rede](network.md).
- **Um teclado, um mouse ou fones sem cabo**: a página “Bluetooth” os encontra e conecta.
- **Sem rede**: veja [Quando algo dá errado](trouble.md).
- **A tela é bloqueada** depois de dez minutos sem uma tecla, para quem tem senha. Em “Aparência” ainda não se pode
  mudar isso: escreva `lock = 30` no arquivo abaixo para meia hora, ou `0` para nunca.

Tudo isso está no arquivo `~/.config/omg/desktop.toml`, que você também pode mudar com um editor. Um segundo depois a área
de trabalho já o viu.
