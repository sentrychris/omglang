import re
s=open('/tmp/w/refdv.c').read()
i=s.index('GB_get_apu') if 'GB_get_apu' in s else -1
print(len(s),i)
