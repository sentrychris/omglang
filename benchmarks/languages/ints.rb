require_relative "bench"

def longest(n)
  best = 0
  best_at = 0
  1.upto(n - 1) do |start|
    v = start
    steps = 0
    while v != 1
      v = v & 1 == 0 ? v >> 1 : v * 3 + 1
      steps += 1
    end
    if steps > best
      best = steps
      best_at = start
    end
  end
  "#{best_at} #{best}"
end

Bench.finish(longest(Bench.size(300000)))
