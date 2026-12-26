cd /tmp/w/psl
/tmp/w/sopdiff/server 18556 & s=$!
sleep 0.3
E="env -u HTTPS_PROXY -u https_proxy -u HTTP_PROXY -u http_proxy -u ALL_PROXY -u all_proxy"
A="http://www.example.com/say/1?h=Content-Type:%20text/html&b=%3Cscript%20src%3D%22/page/back.js%22%3E%3C/script%3E"
$E timeout 40 node /tmp/w/sopdiff/page.js "$A" 18556
echo ======
curl -s http://127.0.0.1:18556/heard >/dev/null
$E timeout 40 /tmp/w/sopdiff/browser --console --dump --wait 3000 --proxy 127.0.0.1:18556 "$A" 2>&1
kill $s
