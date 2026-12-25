# killall

Ends all programs of a name, or sends them another signal.

    killall [-SIGNAL] [OPTIONS] NAME...

- `-SIGNAL`: which one, instead of TERM; see [kill](kill.md)
- `-I`: capital and small letters are the same
- `-u USER`: only those of this user
- `-w`: waits until they have ended
- `-q`: does not complain when there is none
- `-v`: says what it has done
- `-s SIGNAL`: another signal, as with a minus in front of it

[pkill](pgrep.md) takes a part of a name, and more conditions.
