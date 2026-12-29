require_relative "bench"

def inner(i)
  raise "RuntimeError: no" if i % 3 == 0

  i
end

def middle(i)
  label = "turn #{i}"
  inner(i) + label.length
end

def run(n)
  good = 0
  bad = 0
  n.times do |i|
    good += middle(i)
  rescue RuntimeError => e
    bad += e.message.length
  end
  "#{good} #{bad}"
end

Bench.finish(run(Bench.size(400000)))
