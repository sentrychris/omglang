require_relative "bench"

def fill(n, seed)
  Array.new(n) { |i| Array.new(n) { |j| ((i * seed + j) % 10).to_f } }
end

def multiply(a, b, n)
  a.map do |ai|
    Array.new(n) do |j|
      sum = 0.0
      k = 0
      while k < n
        sum += ai[k] * b[k][j]
        k += 1
      end
      sum
    end
  end
end

n = Bench.size(250)
m = multiply(fill(n, 3), fill(n, 7), n)
t = 0.0
n.times { |i| t += m[i][i] }
Bench.finish(format("%.1f", t))
