require_relative "bench"

def run(n)
  xs = []
  x = 42
  n.times do
    x = (x * 1103515245 + 12345) & 0x7fffffff
    xs << x
  end
  xs.sort! { |a, b| a <=> b }
  sum = 0
  xs.each_with_index do |v, i|
    return "not sorted" if i > 0 && xs[i - 1] > v

    sum = (sum * 31 + v) & 0xffffffff
  end
  sum
end

Bench.finish(run(Bench.size(300000)))
