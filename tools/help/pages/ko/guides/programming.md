<!-- Translated from English page 7a98ea17. -->

# 프로그램 만들기

이 시스템의 언어는 OMG라고 하며, 그것으로 일하는 데 필요한 것이 모두 설치되어 있습니다.

[텍스트 편집기](../programs/edit.md)로 이것을 `hello.omg` 파일에 적으세요.

    ;;;omg
    proc greet(name) {
        return "Hello, " + name
    }

    alloc names := ["Ada", "Linus"]
    for n in names {
        emit greet(n)
    }

`F5`로 실행하고, 터미널에서도 됩니다.

    omg hello.omg

`omg --build hello.omg hello`는 그것으로 혼자 돌아가는 프로그램을 만듭니다.

## 1분 만에 보는 언어

- `alloc x := 1`은 변수를 만들고, `x := 2`는 그것을 바꿉니다
- `emit x`는 한 줄을 씁니다
- `if x > 1 { } elif x == 1 { } else { }`
- `for n in list { }`, `for i in 0..10 { }`, `loop x < 10 { }`
- `proc add(a, b) { return a + b }`
- `[1, 2, 3]`은 목록, `{name: "Ada", age: 36}`은 사전입니다. `d.name`
- `f"{name} is {age}"`는 글에 값을 넣습니다
- `and`, `or`, `not`, `none`, `true`, `false`
- `cond ? a : b`는 둘 중 하나입니다
- `try { } except e { }`, 그리고 `raise ValueError("no")`
- `# ...`는 읽는 사람을 위한 것입니다

형을 적을 수 있고, 적으면 지켜집니다. `proc add(a: Int, b: Int): Int`

## 모듈

    import "std/str" as str
    emit str.split("a,b,c", ",")

`/bin/std`에는 글, 목록, 파일, 경로, 다른 프로그램, 수, JSON, TOML, CSV, 정규식, 테스트 등을 위한 모듈이 있습니다. 모듈마다 맨 위에 무엇이
들어 있는지 적혀 있습니다.

## 잘못 찾기

- `omg --check hello.omg`는 실행하지 않고 잘못을 찾고, 편집기도 저장할 때마다 그렇게 합니다
- 실행 중의 잘못은 파일과 줄, 그리고 무엇이 무엇을 불렀는지 알려 줍니다
- `omg`만 쓰면 한 줄씩 해 볼 수 있습니다
- `omg --profile hello.omg`는 시간이 어디에 드는지 알려 줍니다
- `omg --test tests`는 테스트를 실행합니다. [omg](../commands/omg.md)를 보세요

파일이 여러 개인 프로그램에는 [OMG Code](../programs/code.md)가 있습니다. 쓰는 동안 잘못된 곳을 알려 주고, 프로그램을 한 줄씩 따라가며 살펴봅니다.

## 바탕 화면을 위한 프로그램

`~/.local/share/applications/hello.desktop` 파일이 있으면 프로그램 목록에 나타납니다.

    [Desktop Entry]
    Type=Application
    Name=Hello
    Comment=Says hello
    Exec=/home/ada/hello

이 도움말의 페이지도 `~/.local/share/omg/help/en/programs/hello.md`에 있는 텍스트 파일입니다.
