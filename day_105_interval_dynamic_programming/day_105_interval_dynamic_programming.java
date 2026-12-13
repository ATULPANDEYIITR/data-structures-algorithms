import java.util.Arrays;

/**
 * String Dynamic Programming Toolkit.
 *
 * Java 17 implementation:
 * 1. Palindrome Partitioning II.
 * 2. Levenshtein Edit Distance.
 * 3. Wildcard Matching.
 * 4. Regex-Style Matching.
 */
public class StringDynamicProgramming {

    private StringDynamicProgramming() {
        // Utility class.
    }

    private static void validateString(String value, String name) {
        if (value == null) {
            throw new IllegalArgumentException(
                name + " must not be null."
            );
        }
    }

    public static int palindromePartitioning(String text) {
        validateString(text, "text");

        int n = text.length();

        if (n <= 1) {
            return 0;
        }

        boolean[][] palindrome = new boolean[n][n];
        int[] cuts = new int[n];

        for (int i = 0; i < n; i++) {
            cuts[i] = i;
        }

        for (int end = 0; end < n; end++) {
            for (int start = 0; start <= end; start++) {

                if (
                    text.charAt(start) == text.charAt(end) &&
                    (
                        end - start <= 2 ||
                        palindrome[start + 1][end - 1]
                    )
                ) {
                    palindrome[start][end] = true;

                    if (start == 0) {
                        cuts[end] = 0;
                    } else {
                        cuts[end] = Math.min(
                            cuts[end],
                            cuts[start - 1] + 1
                        );
                    }
                }
            }
        }

        return cuts[n - 1];
    }

    public static int editDistance(
        String source,
        String target
    ) {
        validateString(source, "source");
        validateString(target, "target");

        if (source.length() < target.length()) {
            String temp = source;
            source = target;
            target = temp;
        }

        int m = target.length();

        int[] previous = new int[m + 1];

        for (int j = 0; j <= m; j++) {
            previous[j] = j;
        }

        for (int i = 1; i <= source.length(); i++) {
            int[] current = new int[m + 1];
            current[0] = i;

            for (int j = 1; j <= m; j++) {

                if (
                    source.charAt(i - 1) ==
                    target.charAt(j - 1)
                ) {
                    current[j] = previous[j - 1];
                } else {
                    current[j] = 1 + Math.min(
                        previous[j],
                        Math.min(
                            current[j - 1],
                            previous[j - 1]
                        )
                    );
                }
            }

            previous = current;
        }

        return previous[m];
    }

    public static boolean wildcardMatch(
        String text,
        String pattern
    ) {
        validateString(text, "text");
        validateString(pattern, "pattern");

        StringBuilder normalized = new StringBuilder();

        for (int i = 0; i < pattern.length(); i++) {
            char current = pattern.charAt(i);

            if (
                current != '*' ||
                normalized.isEmpty() ||
                normalized.charAt(normalized.length() - 1) != '*'
            ) {
                normalized.append(current);
            }
        }

        pattern = normalized.toString();

        int n = text.length();
        int m = pattern.length();

        boolean[] previous = new boolean[m + 1];
        previous[0] = true;

        for (int j = 1; j <= m; j++) {
            previous[j] =
                previous[j - 1] && pattern.charAt(j - 1) == '*';
        }

        for (int i = 1; i <= n; i++) {
            boolean[] current = new boolean[m + 1];

            for (int j = 1; j <= m; j++) {
                char token = pattern.charAt(j - 1);

                if (token == '*') {
                    current[j] =
                        current[j - 1] || previous[j];

                } else if (
                    token == '?' ||
                    token == text.charAt(i - 1)
                ) {
                    current[j] = previous[j - 1];
                }
            }

            previous = current;
        }

        return previous[m];
    }

    public static boolean regexMatch(
        String text,
        String pattern
    ) {
        validateString(text, "text");
        validateString(pattern, "pattern");

        for (int i = 0; i < pattern.length(); i++) {
            if (
                pattern.charAt(i) == '*' &&
                (i == 0 || pattern.charAt(i - 1) == '*')
            ) {
                throw new IllegalArgumentException(
                    "Invalid regex: '*' requires a preceding token."
                );
            }
        }

        int n = text.length();
        int m = pattern.length();

        boolean[] previous = new boolean[m + 1];
        previous[0] = true;

        for (int j = 2; j <= m; j++) {
            if (pattern.charAt(j - 1) == '*') {
                previous[j] = previous[j - 2];
            }
        }

        for (int i = 1; i <= n; i++) {
            boolean[] current = new boolean[m + 1];

            for (int j = 1; j <= m; j++) {
                char token = pattern.charAt(j - 1);

                if (token == '*') {
                    char preceding = pattern.charAt(j - 2);

                    boolean matches =
                        preceding == '.' ||
                        preceding == text.charAt(i - 1);

                    current[j] =
                        current[j - 2] ||
                        (previous[j] && matches);

                } else if (
                    token == '.' ||
                    token == text.charAt(i - 1)
                ) {
                    current[j] = previous[j - 1];
                }
            }

            previous = current;
        }

        return previous[m];
    }

    private static void runTests() {

        // Palindrome partitioning.
        assert palindromePartitioning("") == 0;
        assert palindromePartitioning("aab") == 1;
        assert palindromePartitioning("racecar") == 0;
        assert palindromePartitioning("abc") == 2;

        // Edit distance.
        assert editDistance("", "") == 0;
        assert editDistance("horse", "ros") == 3;
        assert editDistance("intention", "execution") == 5;
        assert editDistance("abc", "abc") == 0;

        // Wildcard matching.
        assert wildcardMatch("adceb", "*a*b");
        assert !wildcardMatch("acdcb", "a*c?b");
        assert wildcardMatch("", "*");
        assert wildcardMatch("abc", "a?c");

        // Regex matching.
        assert !regexMatch("aa", "a");
        assert regexMatch("aa", "a*");
        assert regexMatch("ab", ".*");
        assert regexMatch("aab", "c*a*b");
        assert regexMatch("", "a*b*");

        boolean rejected = false;

        try {
            regexMatch("abc", "*abc");
        } catch (IllegalArgumentException exception) {
            rejected = true;
        }

        assert rejected;

        System.out.println("All tests passed.");
    }

    public static void main(String[] args) {
        try {
            runTests();

            System.out.println(
                "\nString Dynamic Programming Results"
            );
            System.out.println("----------------------------------");

            System.out.println(
                "Palindrome minimum cuts: " +
                palindromePartitioning("aab")
            );

            System.out.println(
                "Edit distance: " +
                editDistance("horse", "ros")
            );

            System.out.println(
                "Wildcard matching: " +
                wildcardMatch("adceb", "*a*b")
            );

            System.out.println(
                "Regex matching: " +
                regexMatch("aab", "c*a*b")
            );

        } catch (RuntimeException exception) {
            System.err.println(
                "Execution failed: " + exception.getMessage()
            );
            System.exit(1);
        }
    }
}
