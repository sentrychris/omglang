<!-- Translated from English page 7a98ea17. -->

# प्रोग्राम लिखना

इस सिस्टम की भाषा का नाम OMG है, और उसमें काम करने के लिए जो चाहिए, सब इंस्टॉल है।

इसे [टेक्स्ट एडिटर](../programs/edit.md) से `hello.omg` नाम की फ़ाइल में लिखें:

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5` उसे चलाता है, और टर्मिनल भी:

    omg hello.omg

`omg --build hello.omg hello` उससे ऐसा प्रोग्राम बनाता है जो अपने आप चलता है।

## एक मिनट में भाषा

- `alloc x := 1` एक चर बनाता है, `x := 2` उसे बदलता है
- `emit x` एक पंक्ति लिखता है
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]` एक सूची है, `{name: "Ada", age: 36}` एक शब्दकोश: `d.name`
- `f"{name} is {age}"` पाठ में मान डालता है
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b` दो में से एक
- `try { } except e { }`, और `raise ValueError("no")`
- `# ...` पढ़ने वाले के लिए है

प्रकार लिखे जा सकते हैं, और तब वे लागू होते हैं: `proc add(a: Int, b: Int): Int`।

## मॉड्यूल

    import "std/str" as str
    emit str.split("a,b,c", ",")

`/bin/std` में पाठ, सूचियों, फ़ाइलों, पथों, दूसरे प्रोग्रामों, संख्याओं, JSON, TOML, CSV, रेगुलर एक्सप्रेशन, परीक्षणों और बहुत कुछ के लिए मॉड्यूल हैं। हर एक अपनी शुरुआत में बताता है कि उसमें क्या है।

## ग़लतियाँ ढूँढना

- `omg --check hello.omg` प्रोग्राम चलाए बिना उन्हें खोजता है, और एडिटर हर बार सहेजने पर यही करता है
- चलते समय की ग़लती फ़ाइल, पंक्ति और यह बताती है कि किसने किसे बुलाया
- `omg` अकेला आपको चीज़ें आज़माने देता है, एक-एक पंक्ति
- `omg --profile hello.omg` बताता है कि समय कहाँ जाता है
- `omg --test tests` परीक्षण चलाता है: देखें [omg](../commands/omg.md)

कई फ़ाइलों वाले प्रोग्रामों के लिए [OMG Code](../programs/code.md) है। यह लिखते समय ही बता देता
है कि क्या ग़लत है, और प्रोग्राम को पंक्ति-दर-पंक्ति चलाकर दिखाता है।

## डेस्कटॉप के लिए एक प्रोग्राम

प्रोग्रामों की सूची उसे तब दिखाती है जब `~/.local/share/applications/hello.desktop` फ़ाइल हो:

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

और इस मदद का एक पेज `~/.local/share/omg/help/en/programs/hello.md` में एक पाठ फ़ाइल है।
