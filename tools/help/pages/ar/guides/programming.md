<!-- Translated from English page 7a98ea17. -->

# كتابة البرامج

لغة هذا النظام اسمها OMG، وكل ما يلزم للعمل بها مثبّت.

اكتب هذا في [محرر النصوص](../programs/edit.md) داخل ملف `hello.omg`:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

يشغّله `F5`، وكذلك الطرفية:

    omg hello.omg

يصنع `omg --build hello.omg hello` منه برنامجًا يعمل وحده.

## اللغة في دقيقة

- `alloc x := 1` ينشئ متغيرًا، و `x := 2` يغيّره
- `emit x` يكتب سطرًا
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`، `for i in 0..10 { }`، `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` قائمة، و `{name: "Ada", age: 36}` قاموس: `d.name`
- `f"{name} is {age}"` يضع قيمًا في نص
- `and`، `or`، `not`، `none`، `true`، `false`
- `cond ? a : b` واحد من اثنين
- `try { } except e { }`، و `raise ValueError("no")`
- `# ...` لمن يقرأ

يمكن كتابة الأنواع، وحينها تسري: `proc add(a: Int, b: Int): Int`.

## الوحدات

    import "std/str" as str
    emit str.split("a,b,c", ",")

في `/bin/std` وحدات للنصوص والقوائم والملفات والمسارات والبرامج الأخرى والأعداد و JSON و TOML و CSV والتعابير النمطية والاختبارات وغير ذلك. وتقول كل
واحدة في أولها ما فيها.

## العثور على الأخطاء

- `omg --check hello.omg` يبحث عنها دون تشغيل البرنامج، ويفعل المحرر ذلك كلما حفظت
- الخطأ أثناء التشغيل يذكر الملف والسطر ومن استدعى من
- `omg` وحده يتيح لك تجربة الأشياء سطرًا سطرًا
- `omg --profile hello.omg` يقول أين يذهب الوقت
- `omg --test tests` يشغّل الاختبارات: انظر [omg](../commands/omg.md)

للبرامج المكونة من عدة ملفات يوجد [OMG Code](../programs/code.md). يقول ما الخطأ وأنت تكتب،
ويتتبّع البرنامج سطرًا سطرًا.

## برنامج لسطح المكتب

تعرضه قائمة البرامج حين يوجد ملف `~/.local/share/applications/hello.desktop`:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

وصفحة من هذه المساعدة هي ملف نصي في `~/.local/share/omg/help/en/programs/hello.md`.
