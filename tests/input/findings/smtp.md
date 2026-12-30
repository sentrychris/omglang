# std/smtp at fcca64d50: what servers that answer anything found (2026-12-30, 00:50 UTC)

**Repaired since, says its author** (commits 03b3dcc88 and 360c610f7 on claude/project-thread-afch99). Run again there: the random mails, the hostile fields and the servers, with nothing left but what is meant so. The hostile sizes (mail_sizes.omg) were not run again.

Tried: 160,000 connections to servers (a class, as in smtp_test.omg) that answer with wrong numbers, half lines, nothing, 70,000 letters without an
end, 1,100 lines, errors of the connection, in pieces of 1, 5, 100 or 70,000 bytes; three mails each with single CR, LF, dots and commands in them. The program:
tools/new-modules/newest/smtp_servers.omg SEED COUNT.

What holds: only MailError and NetError come. No line end and no byte below 32 gets into an error. After MailError.Unsure nothing more is written. No
mail holds a second one, also for a server that takes a single CR or LF as the end of a line. The password is never told to `trace`.

What does not:

1. **Two errors are not shortened.** The words behind AUTH go into "knows no way to say a password (it has ...)" and "takes no token (it has ...)" as long as
   they are, up to 64 KB. And when people are refused, each reason is shortened but not all of them together: 1,000 people with 1,200 letters each make an
   error of 1,016,918 letters. (The first five and how many more there are, say. `refused` has them all when `partly` is set.)
2. **An answer of 2xx or 3xx other than 250 to the mail itself is MailError.Server.** The server has the mail then and nobody knows what it did with it: that
   is what Unsure is for. Now a program may take it for a wrong setting and send it again.
3. **What a server says too much is taken for the answer to the next line.** "250 ok", then "354 go" and "250 ok" without being asked: the mail is written while the
   server still waits for commands, and send says that it was taken. Bytes that are there before something is said could be MailError.Server, as they are
   after STARTTLS. (Only a wrong or hostile server does it.)
4. Smaller: a line in pieces of one byte is looked through from its beginning each time, 60 KB take 0.7 s of the processor, and an answer may have 1,000 such lines. 65,536
   letters for a line are many, RFC 5321 has 512. C1 signs ("\x9B" is the beginning of a command for some terminals) and "\u202E" stay in errors and in `trace`.
