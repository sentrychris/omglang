import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

class Strings {
    static String run(int n) {
        List<String> lines = new ArrayList<>();
        for (int i = 0; i < n; i++) lines.add("line " + i + ": the quick brown fox, number " + i * 7L % 1000);
        String text = String.join("\n", lines);
        int words = 0, upper = 0, digits = 0;
        for (String line : text.split("\n")) {
            words += line.split(" ").length;
            String up = line.toUpperCase(Locale.ROOT);
            if (up.endsWith("7")) upper++;
        }
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            if (c >= '0' && c <= '9') digits++;
        }
        return text.length() + " " + words + " " + upper + " " + digits;
    }

    public static void main(String[] args) throws Exception {
        Bench.finish(run(Bench.size(args, 40000)));
    }
}
