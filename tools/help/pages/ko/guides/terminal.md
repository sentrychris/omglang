<!-- Translated from English page 98553190. -->

# 터미널

명령을 입력하면 컴퓨터가 글자로 대답하는 창입니다.

프로그램 목록에서 “터미널”을 여세요. 입력을 기다리는 줄은 `$`로 끝납니다. 이렇게 입력하고 `Enter`를 누르세요.

    ls

이것이 내 파일의 이름입니다. 명령은 낱말 하나이고, 뒤에 오는 것이 더 자세히 말합니다. `ls -l Pictures`는 Pictures 폴더를 크기와 날짜와 함께
보여 줍니다.

## 처음 열 가지

- [ls](../commands/ls.md): 폴더에 무엇이 있는지
- [cd](../commands/sh.md): 폴더로 들어갑니다. `cd Pictures`, 밖으로 나오려면 `cd ..`, 홈으로는 `cd`
- [pwd](../commands/pwd.md): 지금 어디에 있는지
- [cat](../commands/cat.md), [less](../commands/less.md): 글을 보여 줍니다; less는 `q`로 끝냅니다
- [cp](../commands/cp.md), [mv](../commands/mv.md), [rm](../commands/rm.md): 복사, 옮기기, 지우기;
  여기에는 휴지통이 없습니다
- [mkdir](../commands/mkdir.md): 폴더를 만듭니다
- [grep](../commands/grep.md): 어떤 낱말이 들어 있는 줄
- [nano](../commands/nano.md): 바로 여기에서 글을 고칩니다. [vi](../commands/vi.md)도 있습니다
- [man](../commands/man.md): 명령에 대한 페이지. `man cp`

## 덜 입력하기

- `Tab`은 이름을 채워 주고, 두 번 누르면 가능한 것을 보여 줍니다
- `Up`은 바로 앞의 명령을 불러오고, `Ctrl+R`은 더 오래된 것을 찾습니다
- `!!`는 마지막 명령을 대신합니다. `admin !!`는 그 명령을 관리자로 다시 실행합니다
- `*`는 아무 글자나 대신합니다. `ls *.jpg`
- 파일 프로그램에서 터미널로 파일을 끌어 올 수 있습니다

이름에 빈칸이 있으면 따옴표가 필요합니다. `cat "my letter.txt"`.

## 멈추기

- `Ctrl+C`는 실행 중인 프로그램을 끝냅니다
- `Ctrl+Z`는 잠시 멈춥니다; `fg`는 다시 이어 가고, `bg`도 이어 가지만 뒤에서 합니다
- `Ctrl+D`는 빈 줄에서 누르면 나갑니다

## 명령을 이어 붙이기

명령 사이에 `|`를 두면 한 명령이 쓴 것을 다음 명령이 읽습니다. 폴더에서 가장 큰 파일 다섯 개는 이렇게 찾습니다.

    du -a Pictures | sort -n -r | head -n 5

`>`는 그것을 파일에 씁니다.

    ls -l > list.txt

그러면 `list.txt`에 있던 것은 사라집니다. `>>`는 끝에 이어 씁니다.

## 직접 만든 명령

파일에 이 줄들을 쓰세요. 이름은 예를 들어 `hello`로 합니다.

    #!/bin/sh
    echo "Hello, $1. It is $(date +%H:%M)."

그리고 프로그램으로 만듭니다.

    chmod +x hello
    ./hello Ada

[sh](../commands/sh.md)에 이 언어 전체가 짧게 정리되어 있습니다.
