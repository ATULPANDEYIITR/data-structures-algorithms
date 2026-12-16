import java.util.LinkedHashMap;
import java.util.Map;

/**
 * Bit Manipulation Fundamentals
 *
 * Java 17 implementation covering:
 * Binary representation, AND, OR, XOR, NOT,
 * shifts, masks, set-bit counting, and identities.
 */
public class BitManipulation {

    private static final long MAX_SAFE = (1L << 53) - 1;

    private record Analysis(
        Map<String, Long> results,
        Map<String, Boolean> identities
    ) {}

    private static void validate(
        long a,
        long b,
        int width,
        int shift
    ) {
        if (a < 0 || b < 0 || a > MAX_SAFE || b > MAX_SAFE) {
            throw new IllegalArgumentException(
                "Operands must be non-negative safe integers."
            );
        }

        if (width < 1 || width > 53) {
            throw new IllegalArgumentException(
                "Width must be between 1 and 53."
            );
        }

        if (shift < 0 || shift >= width) {
            throw new IllegalArgumentException(
                "Shift must be between 0 and width - 1."
            );
        }

        long limit = 1L << width;

        if (a >= limit || b >= limit) {
            throw new IllegalArgumentException(
                "Operands must fit within the selected width."
            );
        }
    }

    private static String binary(long value, int width) {
        String result = Long.toBinaryString(value);

        return "0".repeat(width - result.length()) + result;
    }

    private static boolean isPowerOfTwo(long value) {
        return value > 0 && (value & (value - 1)) == 0;
    }

    private static Analysis analyze(
        long a,
        long b,
        int width,
        int shift
    ) {
        validate(a, b, width, shift);

        long mask = (1L << width) - 1;

        Map<String, Long> results = new LinkedHashMap<>();

        results.put("AND", a & b);
        results.put("OR", a | b);
        results.put("XOR", a ^ b);
        results.put("NOT A", (~a) & mask);
        results.put("NOT B", (~b) & mask);
        results.put("LEFT SHIFT A", (a << shift) & mask);
        results.put("RIGHT SHIFT A", a >>> shift);
        results.put("MASK", mask);
        results.put("SET BITS A", (long) Long.bitCount(a));
        results.put("SET BITS B", (long) Long.bitCount(b));
        results.put("IS A POWER OF TWO", isPowerOfTwo(a) ? 1L : 0L);
        results.put("IS B POWER OF TWO", isPowerOfTwo(b) ? 1L : 0L);
        results.put("LOWEST SET BIT A", a & -a);

        Map<String, Boolean> identities = new LinkedHashMap<>();

        identities.put("a AND a = a", (a & a) == a);
        identities.put("a OR a = a", (a | a) == a);
        identities.put("a XOR a = 0", (a ^ a) == 0);
        identities.put("a XOR 0 = a", (a ^ 0) == a);
        identities.put("a AND 0 = 0", (a & 0) == 0);
        identities.put("a OR 0 = a", (a | 0) == a);
        identities.put(
            "a AND NOT a = 0",
            (a & ((~a) & mask)) == 0
        );
        identities.put(
            "a OR NOT a = mask",
            (a | ((~a) & mask)) == mask
        );
        identities.put("XOR is commutative", (a ^ b) == (b ^ a));
        identities.put(
            "XOR is associative",
            ((a ^ b) ^ 1L) == (a ^ (b ^ 1L))
        );

        return new Analysis(results, identities);
    }

    private static void display(
        long a,
        long b,
        int width,
        int shift
    ) {
        Analysis analysis = analyze(a, b, width, shift);

        System.out.println("\nBIT MANIPULATION FUNDAMENTALS");
        System.out.println("=".repeat(60));

        System.out.printf(
            "Operand A: %d  %s%n", a, binary(a, width)
        );

        System.out.printf(
            "Operand B: %d  %s%n", b, binary(b, width)
        );

        System.out.println("Bit width: " + width);
        System.out.println("Shift: " + shift);

        System.out.println("\nBITWISE OPERATIONS");
        System.out.println("-".repeat(60));

        for (Map.Entry<String, Long> entry :
                analysis.results().entrySet()) {

            System.out.printf(
                "%-24s: %15d  %s%n",
                entry.getKey(),
                entry.getValue(),
                binary(entry.getValue(), width)
            );
        }

        System.out.println("\nBITWISE IDENTITIES");
        System.out.println("-".repeat(60));

        boolean allPassed = true;

        for (Map.Entry<String, Boolean> entry :
                analysis.identities().entrySet()) {

            System.out.printf(
                "%-30s: %s%n",
                entry.getKey(),
                entry.getValue() ? "PASS" : "FAIL"
            );

            allPassed &= entry.getValue();
        }

        System.out.println(
            "\nALL IDENTITIES: " + (allPassed ? "PASS" : "FAIL")
        );
    }

    private static long parseLong(String value, String name) {
        try {
            if (!value.matches("\\d+")) {
                throw new IllegalArgumentException(
                    name + " must be a non-negative integer."
                );
            }

            return Long.parseLong(value);
        } catch (NumberFormatException exception) {
            throw new IllegalArgumentException(
                "Invalid or out-of-range value for " + name
            );
        }
    }

    public static void main(String[] args) {
        try {
            if (args.length > 4) {
                throw new IllegalArgumentException(
                    "Usage: java BitManipulation [a] [b] [width] [shift]"
                );
            }

            long a = args.length > 0
                ? parseLong(args[0], "A") : 13;

            long b = args.length > 1
                ? parseLong(args[1], "B") : 7;

            int width = args.length > 2
                ? Math.toIntExact(parseLong(args[2], "Width")) : 8;

            int shift = args.length > 3
                ? Math.toIntExact(parseLong(args[3], "Shift")) : 2;

            display(a, b, width, shift);

        } catch (IllegalArgumentException exception) {
            System.err.println("Error: " + exception.getMessage());
            System.exit(1);
        }
    }
}
