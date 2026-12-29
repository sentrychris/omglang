<!-- Translated from English page 413bdeec. -->

# מה נמצא איפה

התיקיות של המערכת, השירותים שפועלים, והיכן קוראים מה קרה.

- `/home`: תיקייה לכל אדם
- `/bin`: התוכניות של המערכת
- `/usr/share`: מה שהן צריכות: גופנים, תמונות, העזרה הזאת
- `/opt`: תוכניות שאנשים התקינו
- `/etc`: ההגדרות של המחשב: השם שלו, המשתמשים, הרשת
- `/var/log`: מה שהשירותים רשמו
- `/media`: כונני USB וכרטיסי זיכרון
- `/tmp`: לרגע; היא ריקה אחרי כל הפעלה
- `/proc`, `/dev`: לא על הדיסק: מה שהמערכת אומרת על עצמה, וההתקנים

[עדכון](../commands/omg-update.md) מחליף את `/bin` ואת `/usr`. `/home`, `/etc`, `/opt` ו־`/var` נשארות.

## שירותים

שירות הוא תוכנית שעובדת בלי חלון, כמו זו של הקול. [service](../commands/service.md) מציגה אותם:

    service
    service log sound
    admin service restart sound

כל אחד הוא קובץ קטן כמו `/usr/lib/services/sound.toml`. אלה שלך נמצאים ב־`/etc/services`:

    run = ["/home/ada/clock"]
    user = "ada"

זה שב־`/etc` קודם לזה שב־`/usr`, שורה אחר שורה.

## מה קורה

- [יומנים](../programs/logs.md) מציגה מה שהשירותים והליבה כתבו, עם סימן ליד שגיאות
- [צג המערכת](../programs/monitor.md) מציג מה פועל, ובמה הוא משתמש
- [ps](../commands/ps.md), [top](../commands/top.md), [free](../commands/free.md), [df](../commands/df.md) ו־[dmesg](../commands/dmesg.md) עושות זאת במסוף
