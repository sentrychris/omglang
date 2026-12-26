# only.sh SEED NUMBER: that program alone, with the messages of errors
(sed '/^(async/,$d' p$1.js; echo "(async()=>{"; grep "console.log($2,out" p$1.js; echo "})()") | sed "s/l('DX',e)/l('DX',e,e\&\&e.message)/;s/l('AX',e)/l('AX',e,e\&\&e.message)/"
