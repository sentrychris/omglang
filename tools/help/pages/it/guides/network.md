<!-- Translated from English page 1267be56. -->

# La rete

Come il computer entra nella rete, e chi può chiamarlo.

Con un cavo verso un router non c’è nulla da fare: il router dà un indirizzo al computer. Senza cavo c’è il
Wi-Fi, con le schede e gli adattatori che OMG OS conosce.

- La pagina «Rete» delle [impostazioni](../programs/settings.md) mostra come è collegato il computer. Lì gli dà
  anche un indirizzo a mano, se qualcuno Le ha detto di farlo.
- Il [browser web](../programs/browser.md) apre le pagine.
- Quando non funziona, veda [Quando qualcosa non va](trouble.md).

## Reti senza fili

Con una scheda o un adattatore Wi-Fi che OMG OS conosce c’è un segno nella barra. Un clic mostra le reti che ci sono qui;
scelga la Sua, scriva la sua password, e da allora il computer si collega da solo. «Dimentica» gli fa dimenticare la rete e la
password. La pagina «Rete» delle impostazioni ha lo stesso elenco, e nel terminale è [omg-wifi](../commands/omg-wifi.md).

- Finora il computer ne conosce due tipi: le Intel Wireless-AC 9461, 9462 e 9560, AX101, AX201 e AX211 dentro i portatili con
  un processore Intel dalla decima alla quattordicesima generazione e le AX200 e AX210 in qualsiasi computer, e gli adattatori USB con il chip MT7601U. **Una vera 9461 si è collegata finora a una
  rete**, il punto di accesso di un telefono; nessuno ha provato un adattatore USB. Ci dica, per favore, come è andata con
  il Suo.
- Entrambi hanno bisogno di un file del loro produttore. OMG OS lo ha, quindi non c’è nulla da fare.
- Funzionano WPA2 e WPA3 con una password, e le reti senza. Quelle delle aziende, dove ogni persona ha un nome e una password,
  non ancora, e WEP mai: non protegge nulla.
- Quando nel computer c’è anche un cavo, si usa il cavo.

**La password è giusta, e il computer non entra.** Spunti «Mostra la password» e la guardi. «Tastiera», lì accanto, dice quali
tasti il computer crede che Lei abbia: con un’altra tastiera `@`, `"` e `#` sono altrove. Alcune reti, nei condomini e negli
alberghi, fanno entrare solo i dispositivi che conoscono. La pagina «Rete» delle impostazioni mostra l’indirizzo MAC da
inserire là, nella loro app o sulla loro pagina.

## Chi può chiamare

Gli altri computer non possono iniziare nulla con questo: tutti vengono respinti, e si risponde solo a un ping dalla stessa rete.
Questo non conta per ciò che inizia Lei, come aprire una pagina.

Un programma che altri devono raggiungere ha bisogno di una regola. Questo, `hello.omg`, risponde a ogni browser web con una
riga:

    ;;;omg
    alloc door := tcp_listen("0.0.0.0", 8000)
    loop true {
        alloc caller := tcp_accept(door)
        tcp_write(caller, string_bytes("HTTP/1.0 200 OK\r\n\r\nHello\n"))
        tcp_close(caller)
    }

Lo avvii con `omg hello.omg`. La pagina «Firewall» delle impostazioni ha il pulsante «Aggiungi…»: scelga «Un’altra porta» e
scriva 8000. In un secondo terminale è

    admin firewall allow tcp 8000 from network

Gli altri computer della casa ora lo trovano a `http://ADDRESS:8000`, con l’indirizzo che mostra la pagina «Rete» delle
impostazioni.

La pagina elenca le regole e, sotto, chi voleva raggiungere un programma qui ed è stato respinto; il comando è
[firewall](../commands/firewall.md). `admin firewall remove 1` toglie la prima regola.

Per accedere a questo computer da un altro, o per copiare file, attivi «Altri possono accedere qui» nella pagina «Accesso remoto»
delle impostazioni. Apre anche il firewall per questo, e dice che cosa scrivere sull’altro computer. Veda anche
[sshd](../commands/sshd.md).
