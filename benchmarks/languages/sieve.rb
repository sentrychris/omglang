require_relative "bench"

def sieve(n)
  composite = "\0".b * (n + 1)
  count = 0
  2.upto(n) do |i|
    next if composite.getbyte(i) != 0

    count += 1
    j = i * i
    while j <= n
      composite.setbyte(j, 1)
      j += i
    end
  end
  count
end

Bench.finish(sieve(Bench.size(20000000)))
