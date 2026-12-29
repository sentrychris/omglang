# Mail

Reads and writes mails with the account that you have with a provider, or on a server of your
own.

## Your account

The first time it asks for your name, your address and your password, and looks for the
servers that belong to the address. It shows their names before it sends the password
there. If it does not find them, your provider says on its help pages what they are called: look
for "IMAP" and "SMTP".

- Many providers want a password that is made only for a mail program, an "app
  password". You make it on their page, where you change your password. Google, Apple, Yahoo
  and Fastmail do so
- Outlook.com and Hotmail let nobody in with a password any more, and Proton Mail only with a
  program of its own. They do not work here
- "Keep the password": it is kept encrypted, and opens when you log in with your password.
  Without that you are asked each time

"File" has the settings of each account, and "Another account…".

If mails to other addresses come into the same account, write these into "Your other addresses" in its
settings. Then "From" offers them when you write, and an answer goes out from the address that the
mail was written to. Your provider has to allow it.

## Reading

At the left are the folders, with the number of mails that you have not read. The mail that you
choose is shown below the list, and counts as read after a second.

- `Up`, `Down`: another mail; `Enter` opens it in a window of its own
- `Ctrl+J`: the next one that is not read
- `Ctrl+M`: marks it as not read, or as read
- `Ctrl+D`: gives it a star, or takes the star away
- `Ctrl+E`: into the archive, if your provider has one
- `Delete`: into the trash. What is deleted there is gone for good
- `Shift` or `Ctrl` with a click chooses several. You can drag them to a folder
- `F5`: looks for new mails. They also come by themselves

"Search" finds names, addresses and subjects while you type. `Enter` looks into the texts of the mails
too, first on this computer and then on the server. All words have to be in the mail. Words that
belong together stand in quotation marks: `"cup of tea"`.

Mails that you have opened, and those of the last 30 days, are on this computer, and can be read
without a network. What you do with them meanwhile is done at the server later.

## Sorting new mails

"Rules for new mails…" in the menu "File" puts new mails into folders, marks them as read or gives
them a star. A rule names words from the sender, the receiver or the subject, and the first one that
fits counts. "Sort mails like this one…" in the menu "Mail" begins a rule with the sender of the mail
on show.

Rules work while the mail program is running. A mail that you take back into the inbox stays there.

## Invitations

A mail with an invitation shows what it is for, when and where, and asks "Yes", "Maybe" or "No".
Your answer is sent to the one who invites you, and a yes or maybe stands in your calendar. You can
change your answer later in the same mail. Until you push a button nothing is written down, and
nobody hears that you have read it.

When something is called off, or somebody answers an invitation of yours, one button brings your
calendar up to date. If the mail comes from somebody else than the invitation does, that is
said above the buttons.

## Writing

`Ctrl+N` begins a mail, `Ctrl+R` answers the one on show, `Ctrl+Shift+R` answers all who got it, and
`Ctrl+L` forwards it. While you type a name, people are offered from your contacts, and those whom you have had
mails from or written to: `Down` and `Enter` take one. "Add the sender to the contacts" in the menu
"Mail" keeps somebody.

- `Ctrl+Enter`: sends it. Without a network it waits, and is sent as soon as there is one
- `Ctrl+S`: keeps it with your drafts. Open it there to go on with it
- "Attach a file…": you can also drag files into the window
- "Copies…": others who get it too. Nobody sees the names in "Hidden copy to"

What you write is saved while you write it. If the computer goes off, the window is there again when
you open the program the next time.

A mail that the server refuses stays in "Waiting to be sent", with the reason. Open it to
change it, and send it again.

## Signed and encrypted mails

A signed mail shows whose it is, and that nobody has changed it. An encrypted one can only be read by
those who get it; any other can be read by everybody who runs a server on the way. For both you need a
key: "Your keys…" in the menu "File", below your address, makes one or brings one from a file. That
can be a certificate from your company (S/MIME) or a key of another program (OpenPGP).

- "Sign", when you write a mail: your key goes along, so that others can write back encrypted
- "Encrypt": this needs a key of everybody who gets the mail. It comes with a mail that they have
  signed, or from a file, with "Keys of others…" in the menu "File"
- Above a mail that is signed stands who has signed it, or what is wrong. "Details…" says more
- Anybody can make a key with any name. To be sure, ask its owner for the number, by telephone for
  example, and compare it: "Compare the number…"
- "Save a copy…", with your keys: without your key nobody can read the mails that were encrypted for
  you, not even you

Others can still see who writes to whom, and when. "Search" does not find what stands in encrypted
mails.

## What is not shown

- Pictures that are not in the mail are never fetched: the sender would see when and where you
  read it
- Nothing in a mail is run, and what is designed as a page is drawn by a process that can do
  nothing else
- A link says where it leads, and asks before it opens the browser. The name in the text can be
  another one than that of the page: read the one in the question
- A file that could be a program is not opened from here. You can save it if you know who sent
  it and why
- An encrypted mail that was changed on the way is not shown, and neither is one for a key that you do
  not have. It says so instead

## Is it safe?

What goes to your servers is encrypted, and a server has to show who it is. If it cannot, you
are asked. Only go on when you run that server yourself, or when who runs it has told you the same
numbers.

But this program and its encryption were made as part of OMG, and nobody outside of the project
has checked them. Do not use it for what must stay secret at any price.

In the terminal there is the command [mail](../commands/mail.md).
