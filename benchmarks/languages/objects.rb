require_relative "bench"

class Shape
  def initialize(w)
    @w = w
    @scale = 1
  end

  def area
    0
  end

  def scaled
    area * @scale
  end
end

class Square < Shape
  def area
    @w * @w
  end
end

class Strip < Shape
  def initialize(w)
    super
    @scale = 2
  end

  def area
    @w * 3
  end
end

def run(n)
  shapes = Array.new(100) { |i| i.even? ? Square.new(i) : Strip.new(i) }
  total = 0
  n.times { |i| total += shapes[i % 100].scaled }
  total
end

Bench.finish(run(Bench.size(1500000)))
