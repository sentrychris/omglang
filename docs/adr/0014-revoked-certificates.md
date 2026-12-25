# 14. The browser looks for revoked certificates on the authorities' lists

2026-12-25. Accepted.

## Context

An authority can take a certificate back before it runs out, because its
key was stolen or the site was sold. A browser that does not find out
trusts the thief until the last day of the certificate. There are three
ways to find out in 2026:

- **Ask the authority** about one certificate (OCSP). The authority then
  learns who visits which site. Let's Encrypt, the largest, has not
  answered since August 2025, and the rules for public authorities no
  longer ask for it.
- **An answer that the server sends along** ("stapling"). It costs
  nothing and tells nobody anything, but few servers do it.
- **The authority's lists** (CRLs), which the same rules demand. They are
  signed and come over plain HTTP. The large authorities cut them into
  pieces of about 150 KB, and a certificate names its piece.

Chrome and Firefox get a digest of all lists from their makers every few
hours. That needs somebody who collects the lists all day and serves the
result to everybody.

## Decision

The browser asks servers for a stapled answer. A good one from the last 24
hours is enough. Otherwise it fetches the lists that the certificates of
the chain name, before it asks for the page, and keeps each for a day. A
certificate that was revoked is refused, with no way round it. When it is
an issuer's, another way up to a trusted authority is looked for first.

When it cannot find out, the page is shown. All lists of a connection
together may take five seconds, each certificate having its share, and one that could not be had is left
alone for ten minutes. The only exception is a certificate that itself
promises a stapled answer ("must staple"): without one it is refused.

The browser never asks an authority about a certificate.

## Why not something else

- **Refuse when nothing can be found out.** Every authority's list server
  would become a part of every site, and a network that lets only port
  443 through would lose all of HTTPS. The large browsers do not do that
  either.
- **A digest of all lists, as the large browsers have.** It needs a
  server that runs for ever, and somebody who pays for it.
- **Look after the page is shown.** Quicker, but then the cookies and the
  password are already with the thief.

## Consequences

- Who controls the line between browser and authority can keep a list
  away, and the browser goes on as if nothing were wrong. A stolen
  certificate is refused only as long as its thief does not do that too.
  A list that the browser has is not traded for an older one.
- An authority has 24 hours to put a certificate on its list, and a list
  or an answer is believed for another day. So a stolen certificate can
  work for two days after it was reported.
- The first page of a site takes a list longer: 0.1 seconds on a good
  line, and 40 ms to check 300 KB.
- Whoever serves the lists sees an address asking for one, together with
  thousands of certificates that are on the same list.
- Certificates of authorities that publish no list and whose servers send
  no answer stay unchecked. In a sample of 509 from the public logs in
  December 2026 these were 42.
