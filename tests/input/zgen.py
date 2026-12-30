import random,json,sys,zoneinfo
R=random.Random(int(sys.argv[1])); Z=sorted(z for z in zoneinfo.available_timezones() if not z.startswith(('right','posix')) and z not in('localtime','Factory'))
U=["years","months","weeks","days","hours","minutes","seconds","ms"]
for _ in range(int(sys.argv[2])):
    k=R.randrange(5)
    ms=R.randrange(-2**33,2**33)*1000 if k==0 else R.randrange(-62135596800000+10**9,253402300799999-10**12) if k==1 else R.randrange(0,2*10**12) if k==2 else 1798000000000+R.randrange(-10**10,10**10) if k==3 else R.randrange(946684800,4102444800)//1800*1800000
    z=R.choice(Z) if R.random()<.9 else R.choice(["UTC","+05:30","-0330","+01","-12:00"])
    print(json.dumps([ms,z,{u:R.choice([1,-1,2,5,-7,12,13,31,-400]) for u in R.sample(U,R.randrange(1,4))}]))
