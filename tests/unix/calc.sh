# calc: bc, the calculator. The answers are those of GNU's bc 1.07.1.
b() { printf '%s\n' "> $1"; printf '%s\n' "$1" | bc; echo "= $?"; }
l() { printf '%s\n' "> $1 (-l)"; printf '%s\n' "$1" | bc -l; echo "= $?"; }
echo "-- numbers"
b '1+2*3; 2^10; -7/2; -7%2; 7%-2; 2^3^2; (1+2)*3'
b '1/3; scale=5; 1/3; 2/3; -2/3; 10/4; 1.5*2.25; 1.50+2.250'
b 'scale=3; 7%2.5; 2^-2; 1.1^5; sqrt(2); sqrt(16); 0.5^3'
b '2^200; 3^100-1; 10^50/7; 99999999999*99999999999'
b '.5; -.25; 0; 0.00; 1.000; 00012; scale(1.250); length(1234.5); length(.001)'
b '1/0; 5%0; 3'
b 'sqrt(-1); 7'
b '1.5^1.5; 2'
echo "-- names, comparisons, assignments"
b 'a=3; a; a+=4; a; a*=2; a-=1; a/=2; a; a^=2; a; a%=5; a; b; last; .+1'
b 'a=5; a++; a; ++a; a--; --a; -a'
b '1<2; 2<1; 1==1; 1!=1; 3>=3; 1&&0; 1||0; !0; !5; 1<2&&2<3'
b 'x_1=4;x_1;ab=5;ab*x_1'
b 'a[0]=1;a[1]=2;a[5]=7;a[0]+a[1]+a[5];a[2];i=1;a[i+4]'
echo "-- statements"
b 'for(i=1;i<4;i++) i^2'
b 'i=5; while(i>0) { i; i-=2; if (i<2) break }'
b 'if (1) 5; if (0) 6 else 7; if (2>1) { 8; 9 }'
b 'for(i=0;i<5;i++) { if (i==2) continue; i }'
b 'print "a", 1+1, "\n"; print "tab\tq\qx\n"; "text"; 3'
b '/* a remark
over two lines */ 4 # and one to the end
5'
b '1+\
2'
echo "-- functions"
b 'define f(x) { return (x*x); }
f(3); f(f(2))'
b 'define f(n) { if (n<2) return (1); return (n*f(n-1)); }
f(30)'
b 'define g(a,b) { auto c; c=a; a=b; b=c; return(a-b); }
c=9; g(1,5); c'
b 'define z() { x=7; }
z(); x'
b 'define s(a[],n) { auto i,t; for(i=0;i<n;i++) t+=a[i]; return(t); }
q[0]=3;q[1]=4;s(q[],2)'
b 'define r(*a[]) { a[0]=5; }
q[0]=1; r(q[]); q[0]'
b 'define void p(x) { x*2; }
p(4)'
echo "-- bases"
b 'obase=16; 255; 256; 4095.5; obase=2; 10; -5; .5'
b 'ibase=16; FF; A; 10; ibase=A; 10; ibase=2; 1011; 1.1'
b 'obase=20; 399; 8000; obase=100; 12345'
b 'obase=8; ibase=8; 17; 777+1; ibase'
b 'ibase=1; obase=1; ibase; obase'
echo "-- the library"
l 's(1); c(1); a(1)*4; l(2); e(1); j(0,1)'
l 'scale=50; 4*a(1); e(1); l(10)'
l 'scale=5; s(3.14159); e(-1); l(.5); a(-1); j(1,2.5); e(0); l(0)'
l 'scale; 1/7; 2/3'
echo "-- long numbers"
b '2^400'
echo '2^400' | BC_LINE_LENGTH=0 bc; echo '2^400' | BC_LINE_LENGTH=40 bc
echo "-- files and mistakes"
printf 'define d(x) { return (2*x); }\nd(4)\n' > one; printf 'd(5)\nquit\nd(6)\n' > two
bc one two < /dev/null; echo "= $?"
bc -q one two; echo "= $?"
b '1+; 2'
b '(3
4'
b 'f(1); 2'
b 'define f(x) { return (x) }
f(1,2); 3'
b 'halt; 3'
b 'warranty' | head -n 1
printf '5\n' | bc nothing; echo "= $?"
