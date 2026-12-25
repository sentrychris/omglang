# 17. The browser keeps pages apart as the standards say

2026-12-25. Accepted; built.

## Context

The browser ran the scripts of pages before it had any rule about what
they may do outside of the page. A page could read the user's files, read
what other sites have with the user's cookies, and show the address of a
bank above its own content. All of that was tried and worked.

What pages may do is written down in several standards: Fetch, HTML,
RFC 6265bis for cookies, Referrer Policy, Mixed Content. They are long,
and where they allow something odd it is because the web depends on it.

## Decision

The browser follows those standards and invents nothing of its own. Where
one leaves a choice, or is not clear, it does what Chromium does, because
sites are tried with that.

- The rules are in one file, `tools/browser/site.omg`, as questions with an
  answer and no memory. `net.fetch` asks them for each request and each
  redirect. Nothing else in the browser decides about sites.
- Every request says what it is for and which page wants it. No page means
  the user, who may do everything. Going back and loading again count as
  asked for by whoever asked the first time.
- Files are for the user. A page from the web has no way to them, and
  scripts never read one, whatever page they are in.
- Who owns a name is looked up in the Public Suffix List, which is part of
  the browser. It is made new by hand, with `mksuffixes.omg`.
- Cookies of other sites are taken and sent when they say
  `SameSite=None; Secure`, as in Chromium.

## Why not something else

- **A simple rule: scripts talk to their own site only.** Safe and short,
  but many sites keep their data under another name, and would be empty.
- **No cookies of other sites at all**, as in Safari. Better for the user's
  privacy. It breaks some ways to sign in, and then it can no longer be
  compared with Chromium, which is how the mistakes were found. It is one
  line in `net.fetch` for whoever wants it later.
- **Fetch the list of names from the network.** It changes a few times a
  week, but what is new in it are mostly names that companies give away.
  A list that is some months old lets one customer of a new service set
  cookies for another. The large browsers also carry theirs with them.

## Consequences

- Anything that fetches for a page has to say so. A forgotten page means
  "the user", and that is the dangerous side. There are four such places:
  pages, style sheets, pictures, and what scripts ask for.
- The list ages. It should be made new before each release.
- Everything that links `net.omg` carries the list, 180 KB: `fetch` on
  OMG OS too.
- A page's own rules (`Content-Security-Policy`) are in `csp.omg`, which
  remembers those of the page on show. `net.fetch` asks them through `may`,
  for each redirect as well.
- Requests to the home network are not covered.
