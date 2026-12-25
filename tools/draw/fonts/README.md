# The fonts that come with OMG

Free fonts, so that text looks the same on every machine and OMG OS has
any at all. `font.own()` in [`font.omg`](../font.omg) hands them out.

| `font.own` | Files | Font | Licence |
| ---------- | ----- | ---- | ------- |
| `"ui"` | `Inter-Regular`, `Inter-SemiBold` (which is what bold gives) | [Inter](https://rsms.me/inter/) 4.001, made for screens | SIL Open Font License 1.1, [`Inter-LICENSE.txt`](Inter-LICENSE.txt) |
| `"sans"`, `"serif"`, `"mono"` | `LiberationSans`, `LiberationSerif`, `LiberationMono`: regular, bold, italic, bold italic | [Liberation](https://github.com/liberationfonts/liberation-fonts) 2.1.5, whose letters are as wide as those of Arial, Times New Roman and Courier New, which web pages are laid out for | SIL Open Font License 1.1, [`Liberation-LICENSE.txt`](Liberation-LICENSE.txt) |
| any of them, for text in Arabic, Hebrew and Thai | `NotoSansArabic`, `NotoSansHebrew`, `NotoSansThai`: `-Regular` and `-Bold` | [Noto](https://fonts.google.com/noto) Sans 2.005, 3.000 and 2.000 | SIL Open Font License 1.1, [`Noto-LICENSE.txt`](Noto-LICENSE.txt) |
| ... in the scripts of India, Sri Lanka and their neighbours | `NotoSans` and `Devanagari` (Hindi, Marathi, Nepali), `Bengali`, `Gurmukhi` (Punjabi), `Gujarati`, `Oriya`, `Tamil`, `Telugu`, `Kannada`, `Malayalam`, `Sinhala`, `Khmer`, `Myanmar` (Burmese), `Lao`, `Armenian`, `Georgian`, `Ethiopic` (Amharic): `-Regular` and `-Bold` | Noto Sans | the same |
| ... in scripts of fewer readers | `NotoSans` and `Adlam`, `CanadianAboriginal` (Inuktitut, Cree), `Cherokee`, `Javanese`, `MeeteiMayek` (Manipuri), `NKo`, `OlChiki` (Santali), `Syriac`, `Thaana` (Dhivehi), `Tifinagh` (Tamazight), and `NotoSerifTibetan`: `-Regular`, from which bold is made | Noto | the same |
| any of them, for text in Chinese, Japanese and Korean | `DroidSansFallback`: 20,902 Han characters, kana, bopomofo and all 11,172 syllables of Korean, in one weight (bold is made from it) | Droid Sans Fallback | Apache License 2.0, [`Droid-LICENSE.txt`](Droid-LICENSE.txt) |

A Han character looks a little different in China, Taiwan, Japan and
Korea: this font has the forms of China for all of them.

The licences let anyone pass the fonts on, with software too, as long as
they go with them, and as long as those under the Open Font License are
not sold by themselves. **Do not change these files**: a changed Liberation font may not be called
Liberation.

Where they came from, unchanged:

- Inter: the npm package `@expo-google-fonts/inter` 0.4.3
  (`400Regular/Inter_400Regular.ttf`, `600SemiBold/Inter_600SemiBold.ttf`),
  which holds the files that Google Fonts serves.
- Liberation: the Debian package `fonts-liberation` 1:2.1.5-3.
- Noto: the Debian package `fonts-noto-core` 20201225-2.
- Droid Sans Fallback: the Debian package `fonts-droid-fallback`
  1:8.1.0r7-1~1.gbp36536b (the smaller of its two).
