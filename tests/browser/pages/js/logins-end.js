// The page that logins.html leads to: its address had a login in it.
(async () => {
    console.log(document.referrer);
    for (const path of ['page/2', 'page/3', 'elsewhere', 'page/4']) {
        const got = await fetch(`http://www.example.com/say/${path}?who=${path === 'page/3' ? 'other' : 'page'}-sha`);
        console.log(path, got.status);
    }
    const text = await (await fetch('http://www.example.com/heard')).text();
    for (const line of text.split('\n')) console.log('> ' + line.replace(/ Referer=\S+/, '').replace(/&(h|b)=[^&\s]*/g, '').replace(/(response|cnonce)="[^"]*"/g, '$1'));
})();
