<!-- Translated from English page 413bdeec. -->

# 무엇이 어디에 있는지

시스템의 폴더, 돌아가는 서비스, 그리고 무슨 일이 있었는지 읽을 수 있는 곳입니다.

- `/home`: 사람마다 폴더 하나
- `/bin`: 시스템의 프로그램
- `/usr/share`: 프로그램에 필요한 것: 글꼴, 그림, 이 도움말
- `/opt`: 사람들이 설치한 프로그램
- `/etc`: 컴퓨터의 설정: 이름, 사용자, 네트워크
- `/var/log`: 서비스가 적어 둔 것
- `/media`: USB 메모리와 메모리 카드
- `/tmp`: 잠깐 쓰는 곳. 시작할 때마다 비어 있습니다
- `/proc`, `/dev`: 디스크에 없는 것: 시스템이 자기에 관해 말하는 것과 장치

[업데이트](../commands/omg-update.md)는 `/bin`과 `/usr`을 바꿉니다. `/home`, `/etc`, `/opt`, `/var`은 그대로 있습니다.

## 서비스

서비스는 소리를 맡은 것처럼 창 없이 일하는 프로그램입니다. [service](../commands/service.md)가 목록을 보여 줍니다.

    service
    service log sound
    admin service restart sound

각각은 `/usr/lib/services/sound.toml` 같은 작은 파일입니다. 직접 만든 것은 `/etc/services`에 있습니다.

    run = ["/home/ada/clock"]
    user = "ada"

`/etc`에 있는 것이 한 줄씩 `/usr`에 있는 것보다 앞섭니다.

## 무슨 일이 일어나는지

- [기록](../programs/logs.md)은 서비스와 커널이 쓴 것을 보여 주고, 오류에는 표시를 붙입니다
- [시스템 모니터](../programs/monitor.md)는 무엇이 돌아가고 무엇을 얼마나 쓰는지 보여 줍니다
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md), [dmesg](../commands/dmesg.md)는 터미널에서 그렇게 합니다
