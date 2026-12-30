import fcntl,socket,struct,os,sys
s=socket.socket(); r=struct.pack('16sH14s',b'lo',0x1|0x40,b'')
fcntl.ioctl(s,0x8914,r); s.close(); os.execvp(sys.argv[1],sys.argv[1:])
