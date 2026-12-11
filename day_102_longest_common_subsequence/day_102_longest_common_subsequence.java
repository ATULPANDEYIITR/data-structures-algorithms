import java.io.BufferedWriter;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.AtomicMoveNotSupportedException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import java.util.stream.Collectors;

/*
 * Enterprise Sequence Comparison Service
 *
 * Java 17
 *
 * Domain capabilities:
 * - LCS analysis
 * - Longest common substring
 * - Levenshtein edit distance
 * - Edit operation reconstruction
 * - Hirschberg linear-space LCS
 * - Sequence similarity
 * - Concurrent batch execution
 * - Result persistence
 * - Validation and exception handling
 */

public class SequenceComparisonEnterprise {

    private static final int MAX_SEQUENCE_LENGTH = 10000;

    enum EditType {
        MATCH,
        INSERT,
        DELETE,
        REPLACE
    }

    enum ComparisonStatus {
        PENDING,
        PROCESSING,
        COMPLETED,
        FAILED
    }

    record EditOperation(
        EditType type,
        int sourceIndex,
        int targetIndex,
        String sourceValue,
        String targetValue
    ) {}

    record EditCosts(
        int insertion,
        int deletion,
        int replacement
    ) {
        EditCosts {
            if (insertion < 0 || deletion < 0 || replacement < 0) {
                throw new IllegalArgumentException(
                    "Edit costs cannot be negative."
                );
            }
        }

        static EditCosts standard() {
            return new EditCosts(1, 1, 1);
        }
    }

    record ComparisonRequest(
        String requestId,
        String source,
        String target
    ) {
        ComparisonRequest {
            if (requestId == null || requestId.isBlank()) {
                throw new IllegalArgumentException(
                    "Request identifier is required."
                );
            }

            validate(source, "source");
            validate(target, "target");
        }
    }

    record ComparisonResult(
        String requestId,
        String source,
        String target,
        String lcs,
        String longestCommonSubstring,
        int lcsLength,
        int substringLength,
        int editDistance,
        double similarity,
        List<EditOperation> operations,
        long executionTimeNanos
    ) {
        ComparisonResult {
            operations = List.copyOf(operations);
        }
    }

    static final class ComparisonException extends RuntimeException {
        ComparisonException(String message) {
            super(message);
        }

        ComparisonException(String message, Throwable cause) {
            super(message, cause);
        }
    }

    interface ComparisonPolicy {
        boolean accepts(ComparisonRequest request);
    }

    static final class LengthPolicy implements ComparisonPolicy {
        private final int maximum;

        LengthPolicy(int maximum) {
            if (maximum < 0) {
                throw new IllegalArgumentException(
                    "Maximum length cannot be negative."
                );
            }

            this.maximum = maximum;
        }

        @Override
        public boolean accepts(ComparisonRequest request) {
            return request.source().codePointCount(
                0, request.source().length()
            ) <= maximum &&
            request.target().codePointCount(
                0, request.target().length()
            ) <= maximum;
        }
    }

    static final class ComparisonState {
        private ComparisonStatus status = ComparisonStatus.PENDING;

        public synchronized void transition(
            ComparisonStatus next
        ) {
            boolean allowed = switch (status) {
                case PENDING ->
                    next == ComparisonStatus.PROCESSING ||
                    next == ComparisonStatus.FAILED;

                case PROCESSING ->
                    next == ComparisonStatus.COMPLETED ||
                    next == ComparisonStatus.FAILED;

                case COMPLETED, FAILED -> false;
            };

            if (!allowed) {
                throw new IllegalStateException(
                    "Invalid transition: " + status + " -> " + next
                );
            }

            status = next;
        }

        public synchronized ComparisonStatus getStatus() {
            return status;
        }
    }

    static final class SequenceAlgorithms {

        private SequenceAlgorithms() {}

        private static void validate(
            String sequence,
            String name
        ) {
            if (sequence == null) {
                throw new IllegalArgumentException(
                    name + " cannot be null."
                );
            }

            if (
                sequence.codePointCount(0, sequence.length())
                > MAX_SEQUENCE_LENGTH
            ) {
                throw new IllegalArgumentException(
                    name + " exceeds maximum length."
                );
            }
        }

        private static int[] tokens(String sequence) {
            validate(sequence, "sequence");
            return sequence.codePoints().toArray();
        }

        private static int[][] lcsTable(int[] a, int[] b) {
            int[][] dp = new int[a.length + 1][b.length + 1];

            for (int i = 1; i <= a.length; i++) {
                for (int j = 1; j <= b.length; j++) {
                    if (a[i - 1] == b[j - 1]) {
                        dp[i][j] = dp[i - 1][j - 1] + 1;
                    } else {
                        dp[i][j] = Math.max(
                            dp[i - 1][j],
                            dp[i][j - 1]
                        );
                    }
                }
            }

            return dp;
        }

        static List<Integer> lcs(String first, String second) {
            int[] a = tokens(first);
            int[] b = tokens(second);

            int[][] dp = lcsTable(a, b);

            int i = a.length;
            int j = b.length;

            List<Integer> result = new ArrayList<>();

            while (i > 0 && j > 0) {
                if (a[i - 1] == b[j - 1]) {
                    result.add(a[i - 1]);
                    i--;
                    j--;
                } else if (dp[i - 1][j] >= dp[i][j - 1]) {
                    i--;
                } else {
                    j--;
                }
            }

            Collections.reverse(result);
            return List.copyOf(result);
        }

        static int optimizedLcsLength(
            String first,
            String second
        ) {
            int[] a = tokens(first);
            int[] b = tokens(second);

            if (a.length < b.length) {
                int[] temporary = a;
                a = b;
                b = temporary;
            }

            int[] previous = new int[b.length + 1];

            for (int item : a) {
                int[] current = new int[b.length + 1];

                for (int j = 1; j <= b.length; j++) {
                    current[j] = item == b[j - 1]
                        ? previous[j - 1] + 1
                        : Math.max(previous[j], current[j - 1]);
                }

                previous = current;
            }

            return previous[b.length];
        }

        private static int[] lastRow(int[] a, int[] b) {
            int[] previous = new int[b.length + 1];

            for (int item : a) {
                int[] current = new int[b.length + 1];

                for (int j = 1; j <= b.length; j++) {
                    current[j] = item == b[j - 1]
                        ? previous[j - 1] + 1
                        : Math.max(previous[j], current[j - 1]);
                }

                previous = current;
            }

            return previous;
        }

        private static int[] reverse(int[] input) {
            int[] result = input.clone();

            for (int i = 0; i < result.length / 2; i++) {
                int temporary = result[i];
                result[i] = result[result.length - i - 1];
                result[result.length - i - 1] = temporary;
            }

            return result;
        }

        private static List<Integer> hirschberg(
            int[] a,
            int[] b
        ) {
            if (a.length == 0 || b.length == 0) {
                return List.of();
            }

            if (a.length == 1) {
                for (int item : b) {
                    if (item == a[0]) {
                        return List.of(a[0]);
                    }
                }

                return List.of();
            }

            int midpoint = a.length / 2;

            int[] leftA = java.util.Arrays.copyOfRange(
                a, 0, midpoint
            );

            int[] rightA = java.util.Arrays.copyOfRange(
                a, midpoint, a.length
            );

            int[] left = lastRow(leftA, b);
            int[] right = lastRow(
                reverse(rightA),
                reverse(b)
            );

            int split = 0;
            int best = -1;

            for (int j = 0; j <= b.length; j++) {
                int score = left[j] + right[b.length - j];

                if (score > best) {
                    best = score;
                    split = j;
                }
            }

            int[] leftB = java.util.Arrays.copyOfRange(
                b, 0, split
            );

            int[] rightB = java.util.Arrays.copyOfRange(
                b, split, b.length
            );

            List<Integer> result = new ArrayList<>(
                hirschberg(leftA, leftB)
            );

            result.addAll(hirschberg(rightA, rightB));

            return result;
        }

        static List<Integer> linearSpaceLcs(
            String first,
            String second
        ) {
            int[] a = tokens(first);
            int[] b = tokens(second);

            if (a.length < b.length) {
                return List.copyOf(hirschberg(b, a));
            }

            return List.copyOf(hirschberg(a, b));
        }

        static String longestCommonSubstring(
            String first,
            String second
        ) {
            int[] a = tokens(first);
            int[] b = tokens(second);

            int[] previous = new int[b.length + 1];

            int bestLength = 0;
            int bestEnd = 0;

            for (int i = 1; i <= a.length; i++) {
                int[] current = new int[b.length + 1];

                for (int j = 1; j <= b.length; j++) {
                    if (a[i - 1] == b[j - 1]) {
                        current[j] = previous[j - 1] + 1;

                        if (current[j] > bestLength) {
                            bestLength = current[j];
                            bestEnd = i;
                        }
                    }
                }

                previous = current;
            }

            return new String(
                a,
                bestEnd - bestLength,
                bestLength
            );
        }

        static int editDistance(
            String first,
            String second,
            EditCosts costs
        ) {
            int[] a = tokens(first);
            int[] b = tokens(second);

            if (a.length < b.length) {
                int[] temporary = a;
                a = b;
                b = temporary;

                costs = new EditCosts(
                    costs.deletion(),
                    costs.insertion(),
                    costs.replacement()
                );
            }

            int[] previous = new int[b.length + 1];

            for (int j = 0; j <= b.length; j++) {
                previous[j] = Math.multiplyExact(
                    j, costs.insertion()
                );
            }

            for (int i = 1; i <= a.length; i++) {
                int[] current = new int[b.length + 1];

                current[0] = Math.multiplyExact(
                    i, costs.deletion()
                );

                for (int j = 1; j <= b.length; j++) {
                    if (a[i - 1] == b[j - 1]) {
                        current[j] = previous[j - 1];
                    } else {
                        current[j] = Math.min(
                            Math.addExact(
                                previous[j],
                                costs.deletion()
                            ),
                            Math.min(
                                Math.addExact(
                                    current[j - 1],
                                    costs.insertion()
                                ),
                                Math.addExact(
                                    previous[j - 1],
                                    costs.replacement()
                                )
                            )
                        );
                    }
                }

                previous = current;
            }

            return previous[b.length];
        }

        static List<EditOperation> editScript(
            String first,
            String second
        ) {
            int[] a = tokens(first);
            int[] b = tokens(second);

            int[][] dp = new int[a.length + 1][b.length + 1];

            for (int i = 0; i <= a.length; i++) {
                dp[i][0] = i;
            }

            for (int j = 0; j <= b.length; j++) {
                dp[0][j] = j;
            }

            for (int i = 1; i <= a.length; i++) {
                for (int j = 1; j <= b.length; j++) {
                    if (a[i - 1] == b[j - 1]) {
                        dp[i][j] = dp[i - 1][j - 1];
                    } else {
                        dp[i][j] = 1 + Math.min(
                            dp[i - 1][j - 1],
                            Math.min(dp[i - 1][j], dp[i][j - 1])
                        );
                    }
                }
            }

            List<EditOperation> operations = new ArrayList<>();

            int i = a.length;
            int j = b.length;

            while (i > 0 || j > 0) {
                if (
                    i > 0 && j > 0 &&
                    a[i - 1] == b[j - 1] &&
                    dp[i][j] == dp[i - 1][j - 1]
                ) {
                    operations.add(new EditOperation(
                        EditType.MATCH,
                        i - 1,
                        j - 1,
                        new String(new int[]{a[i - 1]}, 0, 1),
                        new String(new int[]{b[j - 1]}, 0, 1)
                    ));

                    i--;
                    j--;
                } else if (
                    i > 0 && j > 0 &&
                    dp[i][j] == dp[i - 1][j - 1] + 1
                ) {
                    operations.add(new EditOperation(
                        EditType.REPLACE,
                        i - 1,
                        j - 1,
                        new String(new int[]{a[i - 1]}, 0, 1),
                        new String(new int[]{b[j - 1]}, 0, 1)
                    ));

                    i--;
                    j--;
                } else if (
                    i > 0 &&
                    dp[i][j] == dp[i - 1][j] + 1
                ) {
                    operations.add(new EditOperation(
                        EditType.DELETE,
                        i - 1,
                        j,
                        new String(new int[]{a[i - 1]}, 0, 1),
                        null
                    ));

                    i--;
                } else {
                    operations.add(new EditOperation(
                        EditType.INSERT,
                        i,
                        j - 1,
                        null,
                        new String(new int[]{b[j - 1]}, 0, 1)
                    ));

                    j--;
                }
            }

            Collections.reverse(operations);
            return List.copyOf(operations);
        }

        static double similarity(String first, String second) {
            int[] a = tokens(first);
            int[] b = tokens(second);

            int denominator = Math.max(a.length, b.length);

            if (denominator == 0) {
                return 1.0;
            }

            return 1.0 -
                (double) editDistance(
                    first,
                    second,
                    EditCosts.standard()
                ) / denominator;
        }
    }

    static final class ComparisonService {

        private final ComparisonPolicy policy;

        ComparisonService(ComparisonPolicy policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        ComparisonResult compare(ComparisonRequest request) {
            if (!policy.accepts(request)) {
                throw new ComparisonException(
                    "Request rejected by comparison policy."
                );
            }

            long started = System.nanoTime();

            try {
                List<Integer> lcs = SequenceAlgorithms.lcs(
                    request.source(),
                    request.target()
                );

                String lcsString = lcs.stream()
                    .map(cp -> new String(new int[]{cp}, 0, 1))
                    .collect(Collectors.joining());

                String substring =
                    SequenceAlgorithms.longestCommonSubstring(
                        request.source(),
                        request.target()
                    );

                int distance = SequenceAlgorithms.editDistance(
                    request.source(),
                    request.target(),
                    EditCosts.standard()
                );

                return new ComparisonResult(
                    request.requestId(),
                    request.source(),
                    request.target(),
                    lcsString,
                    substring,
                    lcs.size(),
                    substring.codePointCount(
                        0, substring.length()
                    ),
                    distance,
                    SequenceAlgorithms.similarity(
                        request.source(),
                        request.target()
                    ),
                    SequenceAlgorithms.editScript(
                        request.source(),
                        request.target()
                    ),
                    System.nanoTime() - started
                );

            } catch (RuntimeException error) {
                throw new ComparisonException(
                    "Comparison failed for request "
                    + request.requestId(),
                    error
                );
            }
        }
    }

    static final class ComparisonRegistry {

        private final Map<String, ComparisonState> states =
            new HashMap<>();

        synchronized ComparisonState create(String requestId) {
            if (states.containsKey(requestId)) {
                throw new IllegalArgumentException(
                    "Duplicate request identifier."
                );
            }

            ComparisonState state = new ComparisonState();
            states.put(requestId, state);

            return state;
        }

        synchronized Optional<ComparisonState> find(
            String requestId
        ) {
            return Optional.ofNullable(states.get(requestId));
        }
    }

    static final class ReportWriter {

        private ReportWriter() {}

        static void writeCsv(
            List<ComparisonResult> results,
            Path destination
        ) throws IOException {

            Path absolute = destination.toAbsolutePath();
            Path directory = absolute.getParent();

            Files.createDirectories(directory);

            Path temporary = Files.createTempFile(
                directory,
                "sequence-report-",
                ".tmp"
            );

            try {
                try (
                    BufferedWriter writer = Files.newBufferedWriter(
                        temporary,
                        StandardCharsets.UTF_8
                    )
                ) {
                    writer.write(
                        "request_id,source,target,lcs,substring,"
                        + "edit_distance,similarity\n"
                    );

                    for (ComparisonResult result : results) {
                        writer.write(
                            csv(result.requestId()) + "," +
                            csv(result.source()) + "," +
                            csv(result.target()) + "," +
                            csv(result.lcs()) + "," +
                            csv(result.longestCommonSubstring()) + "," +
                            result.editDistance() + "," +
                            result.similarity() + "\n"
                        );
                    }
                }

                try {
                    Files.move(
                        temporary,
                        absolute,
                        StandardCopyOption.ATOMIC_MOVE,
                        StandardCopyOption.REPLACE_EXISTING
                    );
                } catch (AtomicMoveNotSupportedException error) {
                    Files.move(
                        temporary,
                        absolute,
                        StandardCopyOption.REPLACE_EXISTING
                    );
                }

            } catch (IOException error) {
                Files.deleteIfExists(temporary);
                throw error;
            }
        }

        private static String csv(String value) {
            return "\"" + value.replace("\"", "\"\"") + "\"";
        }
    }

    private static void runTests() {
        if (
            SequenceAlgorithms.optimizedLcsLength(
                "ABCBDAB", "BDCABA"
            ) != 4
        ) {
            throw new AssertionError("LCS test failed.");
        }

        if (
            SequenceAlgorithms.longestCommonSubstring(
                "ABABC", "BABCA"
            ).equals("BABC") == false
        ) {
            throw new AssertionError("Substring test failed.");
        }

        if (
            SequenceAlgorithms.editDistance(
                "kitten",
                "sitting",
                EditCosts.standard()
            ) != 3
        ) {
            throw new AssertionError("Edit distance test failed.");
        }

        if (
            SequenceAlgorithms.linearSpaceLcs(
                "ABCBDAB", "BDCABA"
            ).size() != 4
        ) {
            throw new AssertionError("Hirschberg test failed.");
        }

        if (
            SequenceAlgorithms.editDistance(
                "", "", EditCosts.standard()
            ) != 0
        ) {
            throw new AssertionError("Empty sequence test failed.");
        }

        if (
            SequenceAlgorithms.similarity("", "") != 1.0
        ) {
            throw new AssertionError("Similarity test failed.");
        }

        if (
            SequenceAlgorithms.lcs("😀ABC", "😀ADC")
                .size() != 3
        ) {
            throw new AssertionError("Unicode test failed.");
        }

        try {
            new EditCosts(-1, 1, 1);
            throw new AssertionError("Invalid costs accepted.");
        } catch (IllegalArgumentException expected) {
            // Expected validation failure.
        }

        System.out.println("All Java 17 tests passed.");
    }

    public static void main(String[] args) {
        ExecutorService executor = Executors.newFixedThreadPool(3);

        try {
            runTests();

            ComparisonService service = new ComparisonService(
                new LengthPolicy(MAX_SEQUENCE_LENGTH)
            );

            ComparisonRegistry registry = new ComparisonRegistry();

            List<ComparisonRequest> requests = List.of(
                new ComparisonRequest(
                    "REQ-001", "ABCBDAB", "BDCABA"
                ),
                new ComparisonRequest(
                    "REQ-002", "kitten", "sitting"
                ),
                new ComparisonRequest(
                    "REQ-003", "PROGRAMMING", "ALGORITHM"
                ),
                new ComparisonRequest(
                    "REQ-004", "SEQUENCE", "CONSEQUENCE"
                )
            );

            List<CompletableFuture<ComparisonResult>> futures =
                new ArrayList<>();

            for (ComparisonRequest request : requests) {
                ComparisonState state =
                    registry.create(request.requestId());

                futures.add(
                    CompletableFuture.supplyAsync(() -> {
                        state.transition(ComparisonStatus.PROCESSING);

                        try {
                            ComparisonResult result =
                                service.compare(request);

                            state.transition(
                                ComparisonStatus.COMPLETED
                            );

                            return result;

                        } catch (RuntimeException error) {
                            state.transition(
                                ComparisonStatus.FAILED
                            );

                            throw error;
                        }
                    }, executor)
                );
            }

            List<ComparisonResult> results = futures.stream()
                .map(CompletableFuture::join)
                .toList();

            for (ComparisonResult result : results) {
                System.out.println(
                    "\nRequest: " + result.requestId()
                );

                System.out.println(
                    "Source: " + result.source()
                );

                System.out.println(
                    "Target: " + result.target()
                );

                System.out.println(
                    "LCS: " + result.lcs()
                );

                System.out.println(
                    "Longest common substring: "
                    + result.longestCommonSubstring()
                );

                System.out.println(
                    "Edit distance: " + result.editDistance()
                );

                System.out.println(
                    "Similarity: " + result.similarity()
                );

                System.out.println(
                    "Status: " +
                    registry.find(result.requestId())
                        .orElseThrow()
                        .getStatus()
                );
            }

            ReportWriter.writeCsv(
                results,
                Path.of("sequence_comparison_java.csv")
            );

            System.out.println(
                "\nEnterprise comparison report created."
            );

        } catch (Exception error) {
            System.err.println(
                "Service execution failed: " + error.getMessage()
            );

            System.exitCodePlaceholder();
        } finally {
            executor.shutdown();

            try {
                if (!executor.awaitTermination(10, TimeUnit.SECONDS)) {
                    executor.shutdownNow();
                }
            } catch (InterruptedException error) {
                executor.shutdownNow();
                Thread.currentThread().interrupt();
            }
        }
    }
}
