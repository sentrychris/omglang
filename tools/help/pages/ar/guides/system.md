<!-- Translated from English page 413bdeec. -->

# ما الذي يوجد وأين

مجلدات النظام، والخدمات التي تعمل، وأين تقرأ ما حدث.

- `/home`: مجلد لكل شخص
- `/bin`: برامج النظام
- `/usr/share`: ما تحتاج إليه: خطوط وصور وهذه المساعدة
- `/opt`: برامج يثبّتها الناس
- `/etc`: إعدادات الحاسوب: اسمه ومستخدموه وشبكته
- `/var/log`: ما دوّنته الخدمات
- `/media`: وحدات USB وبطاقات الذاكرة
- `/tmp`: للحظة؛ وهو فارغ بعد كل تشغيل
- `/proc`، `/dev`: ليسا على القرص: ما يقوله النظام عن نفسه، والأجهزة

يستبدل [التحديث](../commands/omg-update.md) `/bin` و `/usr`. وتبقى `/home` و `/etc` و `/opt` و `/var`.

## الخدمات

الخدمة برنامج يعمل بلا نافذة، مثل البرنامج المسؤول عن الصوت. ويسردها [service](../commands/service.md):

    service
    service log sound
    admin service restart sound

كل واحدة منها ملف صغير مثل `/usr/lib/services/sound.toml`. أما خدماتك أنت فهي في `/etc/services`:

    run = ["/home/ada/clock"]
    user = "ada"

الملف الذي في `/etc` مقدّم على الذي في `/usr`، سطرًا بسطر.

## ما يحدث

- يعرض [السجلات](../programs/logs.md) ما كتبته الخدمات والنواة، مع علامة عند الأخطاء
- يعرض [مراقب النظام](../programs/monitor.md) ما يعمل، وما يستهلكه
- تفعل [ps](../commands/ps.md) و [top](../commands/top.md) و [free](../commands/free.md) و [df](../commands/df.md) و [dmesg](../commands/dmesg.md) ذلك في الطرفية
