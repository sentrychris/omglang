require_relative "bench"

def run(n)
  counts = Hash.new(0)
  x = 12345
  n.times do
    x = (x * 1103515245 + 12345) & 0x7fffffff
    counts["w#{x % 50021}"] += 1
  end
  most = counts.values.max || 0
  before = counts.length
  2000.times { |i| counts.delete("w#{i}") }
  "#{before} #{counts.length} #{most}"
end

Bench.finish(run(Bench.size(1500000)))
