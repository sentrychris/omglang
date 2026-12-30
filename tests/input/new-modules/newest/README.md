# Tests for the newest modules (tried at bb2e2736d, claude/project-thread-5ng7ki)

| Module | Programs | Compared with |
| --- | --- | --- |
| xml | gen.py makes documents, x.omg reads them, cmp.py compares; h.omg, h3.omg: hostile sizes | expat |
| unicode | u.omg: sizes | |
| template | xss.omg SEED COUNT SHOWN, xss2.omg (without the kinds that are known), esc.omg | the page with "x" in place of the hostile value |
| text | tx.omg SEED COUNT > F, tx.py F; df.omg SEED COUNT > F, df.py F (needs a copy text3.omg with `steps >= 3`); big.omg: sizes | shlex, sh, own models |
| ini | in.omg SEED COUNT; incmp.py, inc.omg, incmp2.py | what was written is read again; configparser |
| config, log | cf.omg, cyc.omg | |
| yaml, uuid (fbb423e54) | yh.omg SIZE: hostile texts; yr.omg SEED COUNT: random values and texts written and read again, on all four ways | |
| decimal | dh.omg: hostile sizes | |
| sqlite | sq.omg SEED COUNT FILE.db, sq.py FILE.db; sh.omg: sizes, damaged files (needs q1.db of sq.omg) | Python's sqlite3 |
| crypto | cr.omg SEED COUNT, cr.py | hashlib, hmac, zlib |
| charset (55e184f07) | cs.omg SEED COUNT: random bytes in every set, cut anywhere; cs2.omg SIZE | decode against Decoder |
| mail (85d015025) | mail_read.omg SEED COUNT: damaged mails read, written, read again (names of mails and boxes as files that cannot be written are left out); mail_write.omg SEED COUNT: hostile fields; mail_sizes.omg SIZE [NAME]. Findings: findings/mail.md | the author's read.py and written.py with other seeds: Python's email |
| mail, collections | mail_corpus.omg (built) and mail_corpus.py BUILT FILES...: the mails in python's package libpython3.12-testsuite; mail_dates.omg (built), mail_dates.py BUILT | Python's email |
| smtp (fcca64d50) | smtp_servers.omg SEED COUNT: servers that answer anything. Findings: findings/smtp.md | |
