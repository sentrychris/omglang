# The network

How the computer gets on the network, and who may call it.

With a cable to a router nothing is to be done: the router gives the computer an
address. Without a cable there is Wi-Fi, with the cards and adapters that OMG OS
knows.

- The page "Network" of the [settings](../programs/settings.md) shows how the computer is
  connected. There you also give it an address by hand, if somebody has told you to.
- The [web browser](../programs/browser.md) opens pages.
- When it does not work, see [When something goes wrong](trouble.md).

## Wireless networks

With a card or an adapter for Wi-Fi that OMG OS knows there is a sign in the bar. A click on it lists
the networks that are here; choose yours, type its password, and the computer joins it from
then on by itself. "Forget" makes it forget the network and the password. The page "Network"
of the settings has the same list, and in the terminal it is [omg-wifi](../commands/omg-wifi.md).

- The computer knows two kinds so far: the Intel Wireless-AC 9461, 9462 and 9560, AX101, AX201
  and AX211 inside of notebooks with an Intel processor of the 10th to 14th generation and the
  AX200 and AX210 in any computer, and adapters on USB with the chip MT7601U. **A real 9461 has joined one network so
  far**, the hotspot of a phone; nobody has tried an adapter on USB. Please tell us
  how it went with yours.
- Both need a file of their maker. OMG OS has it, so there is nothing to do.
- WPA2 and WPA3 with a password work, and networks without one. Those of companies, where
  each person has a name and a password, do not yet, and WEP never will: it protects nothing.
- When a cable is in the computer too, the cable is used.

**The password is right, and the computer does not get in.** Tick "Show the password" and
look at it. "Keyboard" beside it says which keys the computer thinks you have: with another
keyboard `@`, `"` and `#` are elsewhere. Some networks, in blocks of flats and hotels, only let
in devices that they know. The page "Network" of the settings shows the MAC address that you
enter there, in their app or on their page.

## Who may call

Other computers cannot begin anything with this one: everybody is turned away, and
only a ping from the same network is answered. That does not matter for what you
begin yourself, such as opening a page.

A program that others are to reach needs a rule. This one, `hello.omg`, answers every
web browser with a line:

    ;;;omg
    alloc door := tcp_listen("0.0.0.0", 8000)
    loop true {
        alloc caller := tcp_accept(door)
        tcp_write(caller, string_bytes("HTTP/1.0 200 OK\r\n\r\nHello\n"))
        tcp_close(caller)
    }

Start it with `omg hello.omg`. The page "Firewall" of the settings has the button "Add…":
choose "Another port" and type 8000. In a second terminal it is

    admin firewall allow tcp 8000 from network

Other computers in the house now find it at `http://ADDRESS:8000`, with the address
that the page "Network" of the settings shows.

The page lists the rules, and below them who wanted to reach a program here and was turned
away; the command is [firewall](../commands/firewall.md). `admin firewall remove 1` takes the first rule away again.

To log in to this computer from another one, or to copy files, switch on "Others can log in
here" on the page "Remote login" of the settings. It opens the firewall for that as well, and
says what to type on the other computer. See also [sshd](../commands/sshd.md).
