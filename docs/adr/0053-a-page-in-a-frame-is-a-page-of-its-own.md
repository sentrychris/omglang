# 53. A page in a frame is a page of its own

Accepted, December 2026.

## Context

Logins and payments put a page of one site inside of a page of another one (`<iframe>`). The two do not trust each
other: the shop must not read the card's number, and the bank's form has to know who is around it. A
browser that keeps both in one program keeps them apart by its own checks only, and one mistake in the
engine undoes them all.

Each document already has a process without rights ([ADR 49](0049-pages-without-rights.md)).

## Decision

**Every page in a frame has a process of its own**, also one of the same site and one that a page has
written itself (`srcdoc`). It is the same program with the same messages, and what it asks for is judged by its own address.

**The browser puts the picture together** ([family.omg](../../tools/browser/family.omg)). The page around draws itself
with nothing where the frame is, and says where that is. When something is above a frame (a menu,
glass, a round corner, half see-through) it draws itself twice, with black and with white in all frames; from the two
follows how much of the frame shows at each point. Neither page sees the picture of the other.

**The mouse goes down through the pages, the keys go straight to one**
([hands.omg](../../tools/browser/hands.omg)). A click goes to the page of the window. That page knows what is where, and says that the
event with this number is for the frame with that number. The browser passes on its own event, once, and only when
the place is inside of the frame. Which page has the keys the browser alone knows. What is typed after a
click waits until it is clear whose the click was. A page gets the keys by asking only when
the user has touched it last.

**Scripts talk through the browser.** `postMessage()` and the ends of a `MessageChannel`
([wires.omg](../../tools/browser/wires.omg)) carry bytes. The browser puts the sender's origin on them, compares the one that
the sender wants, and does not read the rest. The page that gets them checks every value, for
the sender may no longer do what our programs say ([posts.omg](../../tools/browser/posts.omg)).

**What the page around cannot do**, the scripts of a frame are told as in other browsers: `window.top`, `parent`,
`frames`, `length`, `closed`, `location = …` and `postMessage()` work, everything else is a `SecurityError`.

**A frame in a page of another site is "far"**: it gets only cookies with `SameSite=None`, and its storage is
one for that pair of sites. Two sites could otherwise tell each other who the user is.

## Why not something else

- **Pages of one site in one process**, as others have it. Their scripts could then reach into each other, which
  some sites use (`contentDocument`, an empty frame that a script writes into). It needs an engine with several
  global objects, several documents in every table of [dom.omg](../../tools/browser/dom.omg), and a decision for each of them which
  one is meant. Those sites have since got what they need in another way ([ADR 63](0063-scripts-reach-into-frames.md)): the scripts ask
  the other page's process.
- **The browser finds out what a click is for.** It would have to know the boxes of all pages. The page around
  could lie about them as well, and what it can do with a click it can also do by laying the frame elsewhere. Against that
  servers have `frame-ancestors` and `X-Frame-Options`, which we heed.
- **The page around gets the picture of the frame** and draws it where it belongs. It would then see what is typed
  there.

## Consequences

- A frame costs 5 ms and 6 MB. A window has at most 60, eight inside of one another, and 150 million pixels for all of them.
- Whatever one page is to know of another needs a message, an answer to "what does somebody get who asks for the
  worst?" and a lie in [the tests](../../tests/browser/lies.sh). Questions of scripts about others are answered while they wait,
  so they must not need the other page: that can be busy, or wait for this one. (Pages of the same origin may need each other since
  [ADR 63](0063-scripts-reach-into-frames.md), which says how that ends well.)
- What several pages do at the same time has no order. Tests compare each page by itself.
- The user goes back and forward in the page of the window only. What a frame has gone through is not in the history.
- A page that is shown larger or smaller by `transform` is drawn at its own size and then stretched: letters are less sharp
  than in a browser that draws all at once. One that is turned shows upright.
