require_relative "bench"

def run(n)
  lines = Array.new(n) { |i| "line #{i}: the quick brown fox, number #{i * 7 % 1000}" }
  text = lines.join("\n")
  words = 0
  upper = 0
  text.split("\n").each do |line|
    words += line.split(" ").length
    up = line.upcase
    upper += 1 if up.end_with?("7")
  end
  digits = 0
  text.each_char { |c| digits += 1 if c >= "0" && c <= "9" }
  "#{text.length} #{words} #{upper} #{digits}"
end

Bench.finish(run(Bench.size(40000)))
