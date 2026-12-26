# The network

How the computer gets on the network, and who may call it.

With a cable to a router nothing is to be done: the router gives the computer an
address. Wireless cards do not work yet.

- The page "Network" of the [settings](../programs/settings.md) shows how the computer is
  connected. There you also give it an address by hand, if somebody has told you to.
- The [web browser](../programs/browser.md) opens pages.
- When it does not work, see [When something goes wrong](trouble.md).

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
