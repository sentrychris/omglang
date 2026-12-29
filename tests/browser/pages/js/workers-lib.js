// for workers-make.html and workers-load.html: says where it is
postMessage(['lib', location.pathname, location.search])
postMessage('end')
