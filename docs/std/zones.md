<!-- Made from std/zones.omg by tools/doc/omg-doc.omg. Change the comments there, not this page. -->

# std/zones

The rules of the world's time zones, for `std/time`.

```omg
import "std/zones" as zones
```

Programs use `std/time`. This is for machines without /usr/share/zoneinfo: the clock of
each place as it is now and will be, as a POSIX rule, and not as it was in the past.
Written by tools/lib/make_zones.omg from release 2026f of the IANA time zone database,
which is in the public domain.

| | |
| --- | --- |
| [`rule_of`](#rule_of) | The rule for a name, or "". |
| [`names`](#names) | All names, in the order of the alphabet. |

## rule_of

```omg
zones.rule_of(name)
```

The rule for a name, or "".

```omg
zones.rule_of("Europe/Berlin")             # "CET-1CEST,M3.5.0,M10.5.0/3"
```

## names

```omg
zones.names()
```

All names, in the order of the alphabet.

```omg
zones.names()[0]                           # "Africa/Abidjan"
```
