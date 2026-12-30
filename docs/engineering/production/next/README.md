Harder tests than `tests/work`, run by hand. Those with the server on tasks need `claude/project-thread-j5kgmy`, pgpay.omg the first draft of std/postgres.

  programs with std/http in place of tools/lib/http.omg; the board, the receiver, the worker and the shipper over HTTPS with a certificate from
  work/pki; the shop with std/log and std/config and tests of its own, links.omg (finds broken links), bills.omg (exact decimals), site.omg. 92 checks. The import reads tables in old character sets with std/charset (afch99 484388ae1).
- bills.py: the bills of 100,000 orders with std/decimal (afch99 566c073f5) and with Python's decimal; same result.
- links-chromium.cjs: the same as work/links.omg in Chromium, to compare.
- zones-gen.py, zones-run.omg: 120,000 questions about dates in all time zones with Python's answers (q.txt, a.txt), and the program that answers them.
- search.omg, search.py: an index of 60,000 texts and a search in it; the same as in Python.
- chaos-server.py, chaos-client.omg: a server that misbehaves in 40 ways, and std/fetch asking it.
- renew.omg: a service with three copies that become a newer version under load (std/http with an option `listener`, not there yet, and std/workers of tasks-3).
- renew.sh: runs renew.omg and changes its version eight times under load. pay/: orders with a payment inside of the transaction, a client that notes what was promised (Go), and check.py, which compares it with the database.
- letters/: a program that sends bills by mail, none twice, and a mail server on a bad day (bad.py) to try it with; run.sh OMG.
