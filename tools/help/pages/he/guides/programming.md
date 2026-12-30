<!-- Translated from English page 7a98ea17. -->

# כתיבת תוכניות

שפת התכנות של המערכת הזאת נקראת OMG, וכל מה שצריך כדי לעבוד איתה מותקן.

כותבים את זה עם [עורך הטקסט](../programs/edit.md) בקובץ `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` מריץ אותו, וגם המסוף:

    omg hello.omg

`omg --build hello.omg hello` עושה ממנו תוכנית שפועלת בפני עצמה.

## השפה בדקה

- `alloc x := 1` יוצר משתנה, `x := 2` משנה אותו
- `emit x` כותב שורה
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` היא רשימה, `{name: "Ada", age: 36}` הוא מילון: `d.name`
- `f"{name} is {age}"` מכניס ערכים לטקסט
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` אחד מתוך שניים
- `try { } except e { }`, ו־`raise ValueError("no")`
- `# ...` נועד למי שקורא

אפשר לכתוב סוגים, ואז הם מחייבים: `proc add(a: Int, b: Int): Int`.

## מודולים

    import "std/str" as str
    emit str.split("a,b,c", ",")

ב־`/bin/std` יש מודולים לטקסטים, לרשימות, לקבצים, לנתיבים, לתוכניות אחרות, למספרים, ל־JSON, ל־TOML, ל־CSV, לביטויים רגולריים, לבדיקות ועוד. כל אחד אומר
בתחילתו מה יש בו.

## מציאת שגיאות

- `omg --check hello.omg` מחפש אותן בלי להריץ את התוכנית, והעורך עושה זאת בכל שמירה
- שגיאה בזמן ריצה מציינת את הקובץ, את השורה, ומי קרא למי
- `omg` לבדו מאפשר לנסות דברים, שורה אחר שורה
- `omg --profile hello.omg` אומר לאן הולך הזמן
- `omg --test tests` מריץ בדיקות: ראו [omg](../commands/omg.md)

לתוכניות שיש בהן כמה קבצים יש את [OMG Code](../programs/code.md). הוא אומר מה לא בסדר עוד בזמן
הכתיבה, ועובר על תוכנית שורה אחר שורה.

## תוכנית לשולחן העבודה

רשימת התוכניות מציגה אותה כשיש קובץ `~/.local/share/applications/hello.desktop`:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

ודף של העזרה הזאת הוא קובץ טקסט ב־`~/.local/share/omg/help/en/programs/hello.md`.
