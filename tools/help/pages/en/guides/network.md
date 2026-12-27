# The network

How the computer gets on the network, and who may call it.

With a cable to a router nothing is to be done: the router gives the computer an
address. The wireless cards inside of computers do not work yet, but there is
Wi-Fi with an adapter for USB, see below.

- The page "Network" of the [settings](../programs/settings.md) shows how the computer is
  connected. There you also give it an address by hand, if somebody has told you to.
- The [web browser](../programs/browser.md) opens pages.
- When it does not work, see [When something goes wrong](trouble.md).

## Wireless networks

With an adapter for Wi-Fi that OMG OS knows there is a sign in the bar. A click on it lists
the networks that are here; choose yours, type its password, and the computer joins it from
then on by itself. "Forget" makes it forget the network and the password. The page "Network"
of the settings has the same list, and in the terminal it is [omg-wifi](../commands/omg-wifi.md).

- The computer knows two kinds so far: the Intel Wireless-AC 9461, 9462 and 9560 inside of
  notebooks with an 11th-generation Intel processor, and adapters on USB with the chip
  MT7601U. **A real 9461 has joined one
  network so far**, the hotspot of a phone; nobody has tried an adapter on USB. Please tell us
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

Start it with `omg hello.omg`, and in a second terminal open port 8000:

    admin firewall allow tcp 8000 from network

Other computers in the house now find it at `http://ADDRESS:8000`, with the address
that the page "Network" of the settings shows.

[firewall](../commands/firewall.md) lists the rules, and who was turned away. `admin firewall remove 1`
takes the first of them away again.
