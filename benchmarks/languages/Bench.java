// What the Java programs share: see ../lib/bench.omg.
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

final class Bench {
    static int size(String[] args, int fallback) {
        return args.length > 0 ? Integer.parseInt(args[0]) : fallback;
    }

    static void finish(Object answer) throws IOException {
        System.out.println(answer);
        String path = System.getenv("OMG_BENCH_RSS");
        Path status = Path.of("/proc/self/status");
        if (path == null || path.isEmpty() || !Files.exists(status)) return;
        for (String line : Files.readAllLines(status)) {
            if (line.startsWith("VmHWM:")) Files.writeString(Path.of(path), line.replaceAll("\\D", ""));
        }
    }
}
