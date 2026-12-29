# What the Ruby programs share: see ../lib/bench.omg.
module Bench
  def self.size(fallback)
    ARGV.empty? ? fallback : Integer(ARGV[0])
  end

  def self.finish(answer)
    puts answer
    path = ENV["OMG_BENCH_RSS"]
    return if path.nil? || !File.exist?("/proc/self/status")

    File.write(path, File.read("/proc/self/status")[/VmHWM:\s*(\d+)/, 1])
  end
end
