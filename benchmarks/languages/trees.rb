require_relative "bench"

def make(depth)
  return [nil, nil] if depth == 0

  [make(depth - 1), make(depth - 1)]
end

def count(t)
  return 1 if t[0].nil?

  1 + count(t[0]) + count(t[1])
end

def run(depth)
  keep = make(depth)
  total = 0
  40.times { total += count(make(depth - 2)) }
  total + count(keep)
end

Bench.finish(run(Bench.size(17)))
