"""publish-guide.py SITE: the menu, front page and tour of the site when the guide
(docs/guide) and the library's pages (docs/std) are on main. Run once, before
scripts/update-site.sh, which copies head and foot to all other pages."""
import pathlib, re, sys

site = pathlib.Path(sys.argv[1])
modules = int(sys.argv[2])  # how many library/ pages there are


def change(name, pairs):
    file = site / name
    text = file.read_text()
    for old, new in pairs:
        if text.count(old) != 1:
            sys.exit(f"{name}: {text.count(old)} times: {old}")
        text = text.replace(old, new)
    file.write_text(text)


change("index.html", [
    ('          <a class="nav-link" href="learn/">Learn</a>\n',
     '          <a class="nav-link" href="guide/">Learn</a>\n          <a class="nav-link" href="library/">Library</a>\n'),
    ('          <a class="nav-link" href="internals/">How it works</a>\n', ''),
    ('          <a href="learn/">Learn</a>\n',
     '          <a href="guide/">Learn</a>\n          <a href="learn/">The tour</a>\n          <a href="library/">Library</a>\n'),
    ('<a class="btn btn-primary" href="learn/">Take the tour</a>\n              <a class="btn" href="manual/">Read the manual</a>',
     '<a class="btn btn-primary" href="guide/">Learn OMG</a>\n              <a class="btn" href="learn/">Take the tour</a>'),
    ('<a class="card" href="learn/#stdlib">', '<a class="card" href="library/">'),
    ('<p>21 modules, all in OMG:', f'<p>{modules} modules, all in OMG:'),
    ('aria-label="Search the manual"', 'aria-label="Search this site"'),
])
file = site / "assets/site.js"
file.write_text(file.read_text().replace("Search the manual", "Search the guide, library and manual"))
change("learn/index.html", [
    ('          <h1>Learn OMG</h1>\n', '          <h1>A tour of OMG</h1>\n'),
    ('            A tour of the language, from the first line to closures, types, classes, pipes and error handling. Every\n'
     '            example is live: change it, press <strong>Run</strong> (or <kbd>Ctrl</kbd> <kbd>Enter</kbd>) and see what\n'
     '            happens. Breaking things is the point.\n          </p>\n',
     '            The whole language on one page, for people who have programmed before. Every example is live: change it,\n'
     '            press <strong>Run</strong> (or <kbd>Ctrl</kbd> <kbd>Enter</kbd>) and see what happens. Breaking things is\n'
     '            the point.\n          </p>\n'
     '          <p>\n            New to programming, or would you rather go step by step? Begin with <a href="../guide/">the guide</a>.\n          </p>\n'),
    ('            <a class="card" href="../manual/">\n              <div class="card-body">\n                <h3>The manual</h3>',
     '            <a class="card" href="../guide/">\n              <div class="card-body">\n                <h3>The guide</h3>\n'
     '                <p>Step by step to programs that are worth keeping: a tool for the command line, files, a window.</p>\n'
     '              </div>\n            </a>\n'
     '            <a class="card" href="../library/">\n              <div class="card-body">\n                <h3>The library</h3>\n'
     '                <p>Every module that comes with OMG, and every function in it, with examples that run in the page.</p>\n'
     '              </div>\n            </a>\n'
     '            <a class="card" href="../manual/">\n              <div class="card-body">\n                <h3>The manual</h3>'),
])
