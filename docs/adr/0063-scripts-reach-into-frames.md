# 63. Scripts that reach into a frame of their own site ask its process

Accepted, December 2026. Changes a consequence of [ADR 53](0053-a-page-in-a-frame-is-a-page-of-its-own.md): one page may now need
the other one to answer.

## Context

Pages of the same origin may do with each other what they like: `frame.contentDocument.body.append(node)`, `parent.save()`,
`frames[0].Array`. Editors, print buttons, old menus and test runners live on that, and an empty `<iframe>` that a script writes into is a common way
to get a clean set of built-in functions. The standard assumes one place in which all of these scripts run, one after the
other. Here every page has a process of its own, one document and one global object.

## Decision

**The pages stay where they are, and what is done to an object of another page is done there.** In this page such an object is a
proxy ([near.omg](../../tools/browser/near.omg)). Each step of a script (read, write, call, `new`, `in`, `for`) goes over as a
message, and its result comes back: numbers and texts as they are, objects as numbers under which their page knows them. An object that comes home is the
one that went away, so `===` holds, and each object has one proxy only.

**The browser carries the messages** and passes them on only between pages whose origin it knows to be the same itself. Neither page can reach
one of another site, whatever it says of itself. Two pages of one origin trust each other, as everywhere. What comes from there is checked all the same,
since that process may no longer do what our programs say.

**One script at a time** ([turns.omg](../../tools/browser/turns.omg)). Pages that have reached into each other once take turns: a script begins when it has
the turn, and keeps it until it ends. So nobody sees another script half done. While one page waits for the answer, it does what the other
wants of it. That is how a function here can call one there that calls one here.

**A node that moves is made anew** in the page that it goes to ([moved.omg](../../tools/browser/moved.omg)), for each document is in one
process. The object by which scripts know it moves along with what they had put on it, and whoever held it holds it still.

**What two pages hold for each other** is counted: a page tells the other one when it needs an object no more. Circles through two pages are
never let go like that. When a page has lent many objects, and no script runs, the pages look together: each marks what it can reach, tells the others
which of their objects are among that, and when nothing new comes up all throw away the rest.

## Why not something else

- **All pages of one origin in one process, with several global objects.** This is what other browsers have, and each step would cost nothing. But every table
  of [dom.omg](../../tools/browser/dom.omg), the layout, the timers and the 24,000 lines of the engine would have to know which page is meant, and pages that never
  reach into each other would pay for it. A page that hangs would also hold up all others of its site.
- **Only what is used often** (`contentDocument.write()`, `body.innerHTML`). It works until a page does the next thing, and then breaks in a way
  that nobody can explain.
- **Copies instead of proxies.** Quick, and wrong as soon as one side changes something.

## Consequences

- A step costs about 0.1 ms: 10,000 calls into another page take two seconds. Lists that are copied go in one piece. An editor such as TinyMCE
  takes a second to start and some thousand steps for a command. A script that does millions of steps in a frame is too slow here. Scripts and pages without this are as fast as before.
- Whatever the engine does with an object has to go through the proxy's steps or `turn()`. A built-in function that looks into `H` itself sees nothing
  of a far object. When that is its `this` and it says "Illegal invocation", the same function there is called instead. For its arguments somebody has
  to think of it: `own_copy()`, `near.picture()` and `near.stand_for()` are there for that.
- The focus is one for all these pages. When a script moves it, the pages hear of it before the script goes on, and not when their turn comes.
- A page that ends takes its objects along: whoever holds one finds nothing in it any more, and calling a function that it has kept does nothing. In other browsers
  the objects of a removed frame live on.
- Before two pages have reached into each other their scripts run at the same time. The first reach waits for the script that is running there.
- What each new message lets a page do is tried by [pages that lie](../../tests/browser/lies.sh), also with answers and wishes made up at random.
