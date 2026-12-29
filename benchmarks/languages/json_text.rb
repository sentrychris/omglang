require "json"
require_relative "bench"

def run(n)
  rows = Array.new(n) do |i|
    { id: i, name: "item #{i}", tags: ["a", "b\n"], price: i + 0.5, ok: i % 3 == 0 }
  end
  text = JSON.generate(rows)
  back = JSON.parse(text)
  sum = 0
  back.each { |r| sum += r["id"] + r["name"].length + r["tags"].length }
  "#{text.length} #{sum}"
end

Bench.finish(run(Bench.size(15000)))
