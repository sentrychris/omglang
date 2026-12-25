# The fonts that come with OMG

Free fonts, so that text looks the same on every machine and OMG OS has
any at all. `font.own()` in [`font.omg`](../font.omg) hands them out.

| `font.own` | Files | Font | Licence |
| ---------- | ----- | ---- | ------- |
| `"ui"` | `Inter-Regular`, `Inter-SemiBold` (which is what bold gives) | [Inter](https://rsms.me/inter/) 4.001, made for screens | SIL Open Font License 1.1, [`Inter-LICENSE.txt`](Inter-LICENSE.txt) |
| `"sans"`, `"serif"`, `"mono"` | `LiberationSans`, `LiberationSerif`, `LiberationMono`: regular, bold, italic, bold italic | [Liberation](https://github.com/liberationfonts/liberation-fonts) 2.1.5, whose letters are as wide as those of Arial, Times New Roman and Courier New, which web pages are laid out for | SIL Open Font License 1.1, [`Liberation-LICENSE.txt`](Liberation-LICENSE.txt) |

| any of them, for text in Arabic, Hebrew and Thai | `NotoSansArabic`, `NotoSansHebrew`, `NotoSansThai`: `-Regular` and `-Bold` | [Noto](https://fonts.google.com/noto) Sans 2.005, 3.000 and 2.000 | SIL Open Font License 1.1, [`Noto-LICENSE.txt`](Noto-LICENSE.txt) |

The licence lets anyone pass the fonts on, with software too, as long as
the licence goes with them and they are not sold by themselves. **Do not
change these files**: a changed Liberation font may not be called
Liberation.

Where they came from, unchanged:

- Inter: the npm package `@expo-google-fonts/inter` 0.4.3
  (`400Regular/Inter_400Regular.ttf`, `600SemiBold/Inter_600SemiBold.ttf`),
  which holds the files that Google Fonts serves.
- Liberation: the Debian package `fonts-liberation` 1:2.1.5-3.
- Noto: the Debian package `fonts-noto-core` 20201225-2.
