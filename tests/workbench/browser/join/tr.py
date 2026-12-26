import glob,os
EN=("Choose File","No file chosen","The scripts of this page were stopped, they took too much memory.","The scripts of this page were stopped. F5 loads it again.","A script of this page does not end. Escape stops it.")
T={
'ar':(None,None,"أُوقفت برامج هذه الصفحة النصية لأنها استهلكت ذاكرة كبيرة جدًا.","أُوقفت برامج هذه الصفحة النصية. اضغط F5 لتحميلها من جديد.","أحد البرامج النصية في هذه الصفحة لا ينتهي. اضغط Escape لإيقافه."),
'de':(None,None,"Die Skripte dieser Seite wurden beendet, sie brauchten zu viel Speicher.","Die Skripte dieser Seite wurden beendet. F5 lädt sie neu.","Ein Skript dieser Seite endet nicht. Escape hält es an."),
'es':(None,None,"Se detuvieron los scripts de esta página porque usaban demasiada memoria.","Se detuvieron los scripts de esta página. F5 la vuelve a cargar.","Un script de esta página no termina. Escape lo detiene."),
'fr':(None,None,"Les scripts de cette page ont été arrêtés, ils utilisaient trop de mémoire.","Les scripts de cette page ont été arrêtés. F5 la recharge.","Un script de cette page ne se termine pas. Échap l’arrête."),
'he':(None,None,"הסקריפטים של הדף הזה נעצרו כי השתמשו ביותר מדי זיכרון.","הסקריפטים של הדף הזה נעצרו. F5 טוען אותו מחדש.","סקריפט בדף הזה אינו מסתיים. Escape עוצר אותו."),
'hi':(None,None,"इस पेज की स्क्रिप्ट रोक दी गईं, वे बहुत ज़्यादा मेमोरी ले रही थीं।","इस पेज की स्क्रिप्ट रोक दी गईं। F5 इसे फिर से लोड करता है।","इस पेज की एक स्क्रिप्ट ख़त्म नहीं हो रही है। Escape उसे रोकता है।"),
'it':(None,None,"Gli script di questa pagina sono stati fermati perché usavano troppa memoria.","Gli script di questa pagina sono stati fermati. F5 la ricarica.","Uno script di questa pagina non termina. Esc lo ferma."),
'ja':(None,None,"このページのスクリプトは、メモリを使いすぎたため停止されました。","このページのスクリプトは停止されました。F5 で再読み込みします。","このページのスクリプトが終了しません。Escape で停止します。"),
'ko':(None,None,"이 페이지의 스크립트가 메모리를 너무 많이 사용하여 중지되었습니다.","이 페이지의 스크립트가 중지되었습니다. F5를 누르면 다시 불러옵니다.","이 페이지의 스크립트가 끝나지 않습니다. Escape를 누르면 중지됩니다."),
'nl':(None,None,"De scripts van deze pagina zijn gestopt, ze gebruikten te veel geheugen.","De scripts van deze pagina zijn gestopt. F5 laadt de pagina opnieuw.","Een script van deze pagina stopt niet. Escape breekt het af."),
'pl':(None,None,"Skrypty tej strony zostały zatrzymane, bo zajęły za dużo pamięci.","Skrypty tej strony zostały zatrzymane. F5 wczytuje ją ponownie.","Skrypt na tej stronie się nie kończy. Escape go zatrzymuje."),
'pt':(None,None,"Os scripts desta página foram interrompidos porque usavam memória demais.","Os scripts desta página foram interrompidos. F5 recarrega a página.","Um script desta página não termina. Escape o interrompe."),
'ru':(None,None,"Скрипты этой страницы остановлены: они заняли слишком много памяти.","Скрипты этой страницы остановлены. F5 загрузит её заново.","Скрипт на этой странице не завершается. Escape остановит его."),
'tr':(None,None,"Bu sayfanın betikleri çok fazla bellek kullandığı için durduruldu.","Bu sayfanın betikleri durduruldu. F5 sayfayı yeniden yükler.","Bu sayfadaki bir betik bitmiyor. Escape onu durdurur."),
'uk':(None,None,"Скрипти цієї сторінки зупинено: вони зайняли забагато пам’яті.","Скрипти цієї сторінки зупинено. F5 завантажить її знову.","Скрипт на цій сторінці не завершується. Escape зупинить його."),
'vi':(None,None,"Các tập lệnh của trang này đã bị dừng vì chiếm quá nhiều bộ nhớ.","Các tập lệnh của trang này đã bị dừng. F5 tải lại trang.","Một tập lệnh của trang này không kết thúc. Escape sẽ dừng nó."),
'zh':(None,None,"此页面的脚本占用内存过多，已被停止。","此页面的脚本已被停止。按 F5 重新加载。","此页面的一个脚本一直没有结束。按 Escape 停止它。"),
'zh-Hant':(None,None,"此頁面的指令碼佔用過多記憶體，已被停止。","此頁面的指令碼已被停止。按 F5 重新載入。","此頁面的一個指令碼一直沒有結束。按 Escape 停止它。")}
for f in glob.glob('/tmp/w/stack/tools/lang/data/*.po'):
    k=os.path.basename(f)[:-3]; s=open(f).read()
    for en,tr in zip(EN,T[k]):
        if tr is None: continue
        a=f'msgid "{en}"\nmsgstr ""\n'
        assert s.count(a)==1,(k,en,s.count(a)); s=s.replace(a,f'msgid "{en}"\nmsgstr "{tr}"\n')
    open(f,'w').write(s)
