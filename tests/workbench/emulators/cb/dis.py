import sys
d=open('/tmp/roms/hbgb/'+sys.argv[1]+'.gb','rb').read(); a=int(sys.argv[2],16); print(hex(a),d[a:a+int(sys.argv[3])].hex(' '))
