// Every program that a page offers to run, in the way the page runs it, and
// with the library as the page fetches it. Where the page says what a program
// prints, it has to print that. A snippet with data-fails is there to show an
// error, and has to stop with one.
//   node web/tests/examples.js SITE
const fs = require('fs'),
  path = require('path');
const site = process.argv[2];
const read = (name) => fs.readFileSync(path.join(site, name), 'utf8');

const it = { exports: {} };
new Function('module', read('assets/omg-worker.js'))(it);
const { compileBundle, runBundle, stdFiles, Conversation } = it.exports;
const vm = compileBundle(read('assets/omg-web.js'), 'vm');
const library = async (name) => (fs.existsSync(path.join(site, `assets/std/${name}.omg`)) ? read(`assets/std/${name}.omg`) : null);

// A page's <textarea> has no tags, so a < in one is a < of the program.
const plain = (html) =>
  html
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&amp;/g, '&');

const text = (html) => plain(html.split('<').map((part, i) => (i ? part.slice(part.indexOf('>') + 1) : part)).join(''));

const pages = [];
(function walk(at) {
  for (const e of fs.readdirSync(path.join(site, at), { withFileTypes: true })) {
    if (e.isDirectory() && at + e.name !== 'assets') walk(`${at}${e.name}/`);
    else if (e.name === 'index.html') pages.push(at + e.name);
  }
})('');

(async () => {
  let count = 0,
    compared = 0,
    bad = 0;
  for (const page of pages) {
    const html = read(page);
    // Examples in the pages of the library: the program that their button runs.
    for (const [, inside] of html.matchAll(/<pre [^>]*data-try="([^"]*)"/g)) {
      const program = plain(inside);
      const result = runBundle(vm, ['<playground>', program], { files: await stdFiles([program], library), onOutput: () => {} });
      count++;
      if (!result.ok) {
        bad++;
        console.log(`${page}: an example stops: ${String(result.error).trim().split('\n').slice(-1)[0]}\n${program.replace(/^/gm, '    ')}`);
      }
    }
    // An editor, and perhaps what it prints right behind it.
    const editors =
      /<div class="snippet"([^>]*)>\s*<textarea[^>]*>\n?([^]*?)<\/textarea>\s*<\/div>(?:\s*<pre class="code out"><span class="out-label">It prints<\/span>([^]*?)<\/pre>)?/g;
    // Files that the page shows, for programs that import them.
    const shown = {};
    for (const [, name, inside] of html.matchAll(/<pre data-omg-file="([^"]*)">([^]*?)<\/pre>/g)) shown[name] = text(inside);
    for (const [, name, inside] of html.matchAll(/<div class="snippet" data-file="([^"]*)"[^>]*>\s*<textarea[^>]*>\n?([^]*?)<\/textarea>/g))
      shown[name] = plain(inside);
    for (const [, about, inside, says] of html.matchAll(editors)) {
      const program = plain(inside);
      // Where it asks for a line it gets what the page's text has typed there.
      const types = (about.match(/data-types="([^"]*)"/) || [, ''])[1];
      const lines = types ? plain(types).split('\n') : [];
      const talk = new Conversation();
      const files = { ...shown, ...(await stdFiles([program, ...Object.values(shown)], library)) };
      let printed = '';
      let result;
      for (;;) {
        result = runBundle(vm, ['<playground>', program], { files, talk, onOutput: (part) => (printed += part) });
        if (!result.asks) break;
        const line = lines.length ? lines.shift() : null;
        talk.answer(line);
        // On the page, and in a terminal, what is typed stands behind the question.
        if (line !== null) printed += line + '\n';
      }
      count++;
      const first = program.split('\n').find((line) => line.trim() && line !== ';;;omg');
      if (!result.ok && !about.includes('data-fails')) {
        bad++;
        console.log(`${page}: "${first}" stops: ${String(result.error).split('\n')[0]}`);
      } else if (result.ok && about.includes('data-fails')) {
        bad++;
        console.log(`${page}: "${first}" was meant to stop with an error`);
      }
      if (says !== undefined) {
        compared++;
        if (printed.trimEnd() !== text(says).trimEnd()) {
          bad++;
          console.log(`${page}: "${first}" prints\n${printed}and the page says\n${text(says)}`);
        }
      }
    }
  }
  console.log(`${count} programs on ${pages.length} pages, ${compared} compared with what the page says: ${bad} wrong`);
  process.exitCode = bad ? 1 : 0;
})();
