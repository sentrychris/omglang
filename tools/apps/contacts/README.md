# Contacts

The people in all address books: names, numbers, addresses, birthdays, groups and pictures. How somebody uses it is in the help:
[Contacts](../../help/pages/en/programs/contacts.md). The cards, the disk and the servers are in
[`tools/calendar`](../../calendar/README.md), and the dialogs about address books and accounts are those of
[the calendar](../calendar/README.md).

```sh
bin/omg --build tools/apps/contacts/contacts.omg omg-contacts

./omg-contacts
./omg-contacts --show 9f31c2a7       # who has this UID
./omg-contacts friends.vcf           # asks first
```

| | |
| --- | --- |
| [`contacts.omg`](contacts.omg) | the program. It starts itself once more to read a picture, so that a broken one takes nothing with it |
| [`window.omg`](window.omg) | the window: groups, address books and names |
| [`detail.omg`](detail.omg), [`face.omg`](face.omg) | all about somebody; the picture or the first letters |
| [`editing.omg`](editing.omg) | the dialog for somebody |

- What is on a card and has no field here stays on it.
- A group is a word on the cards of those in it (`CATEGORIES`). Servers of Apple have a card for each group instead: those groups are
  shown and cannot be changed.
- A card can say where on the web a picture is. It is not fetched, because whoever keeps it would hear when somebody
  looks.
- 5,000 contacts: 0.35 s until they are there, 25 to 70 ms for a search.

Tests: `tests/run.sh calendar`, `tests/calendar/contacts_test.omg`.
