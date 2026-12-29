require_relative "bench"

def fib(n)
  return n if n < 2

  fib(n - 1) + fib(n - 2)
end

Bench.finish(fib(Bench.size(32)))
