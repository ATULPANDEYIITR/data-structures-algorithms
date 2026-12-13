import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;
import java.util.PriorityQueue;

/**
 * Interval Dynamic Programming Toolkit.
 *
 * Implements:
 * 1. Matrix Chain Multiplication
 * 2. Burst Balloons
 * 3. Optimal Binary Search Tree
 * 4. Interval Partitioning
 *
 * Java 17
 */
public class IntervalDP {

    private IntervalDP() {
    }

    public record MatrixResult(
            long minimumCost,
            String parenthesization
    ) {
    }

    public record BurstResult(
            long maximumCoins,
            List<Integer> lastBalloons
    ) {
    }

    public record BSTNode(
            int key,
            BSTNode left,
            BSTNode right
    ) {
    }

    public record BSTResult(
            double minimumExpectedCost,
            BSTNode root
    ) {
    }

    public record Interval(
            long start,
            long end,
            int originalIndex
    ) {
    }

    public record IntervalResult(
            int minimumResources,
            int[] assignments
    ) {
    }

    public static MatrixResult matrixChainMultiplication(
            int[] dimensions
    ) {
        if (dimensions == null || dimensions.length < 2) {
            throw new IllegalArgumentException(
                    "At least two dimensions are required."
            );
        }

        for (int dimension : dimensions) {
            if (dimension <= 0) {
                throw new IllegalArgumentException(
                        "Dimensions must be positive."
                );
            }
        }

        int n = dimensions.length - 1;

        long[][] dp = new long[n][n];
        int[][] split = new int[n][n];

        for (int[] row : split) {
            Arrays.fill(row, -1);
        }

        for (int length = 2; length <= n; length++) {
            for (int i = 0; i <= n - length; i++) {
                int j = i + length - 1;
                long best = Long.MAX_VALUE;

                for (int k = i; k < j; k++) {
                    long multiplication = Math.multiplyExact(
                            Math.multiplyExact(
                                    (long) dimensions[i],
                                    dimensions[k + 1]
                            ),
                            dimensions[j + 1]
                    );

                    long cost = Math.addExact(
                            Math.addExact(dp[i][k], dp[k + 1][j]),
                            multiplication
                    );

                    if (cost < best) {
                        best = cost;
                        split[i][j] = k;
                    }
                }

                dp[i][j] = best;
            }
        }

        return new MatrixResult(
                dp[0][n - 1],
                reconstructMatrix(split, 0, n - 1)
        );
    }

    private static String reconstructMatrix(
            int[][] split,
            int i,
            int j
    ) {
        if (i == j) {
            return "A" + (i + 1);
        }

        int k = split[i][j];

        return "("
                + reconstructMatrix(split, i, k)
                + " × "
                + reconstructMatrix(split, k + 1, j)
                + ")";
    }

    public static BurstResult burstBalloons(int[] values) {
        if (values == null) {
            throw new IllegalArgumentException(
                    "Balloon values cannot be null."
            );
        }

        int n = values.length;

        for (int value : values) {
            if (value < 0) {
                throw new IllegalArgumentException(
                        "Balloon values must be non-negative."
                );
            }
        }

        if (n == 0) {
            return new BurstResult(0, List.of());
        }

        long[] nums = new long[n + 2];
        nums[0] = 1;
        nums[n + 1] = 1;

        for (int i = 0; i < n; i++) {
            nums[i + 1] = values[i];
        }

        long[][] dp = new long[n + 2][n + 2];
        int[][] choice = new int[n + 2][n + 2];

        for (int[] row : choice) {
            Arrays.fill(row, -1);
        }

        for (int length = 1; length <= n; length++) {
            for (int left = 1; left <= n - length + 1; left++) {
                int right = left + length - 1;

                for (int k = left; k <= right; k++) {
                    long coins = Math.addExact(
                            Math.addExact(
                                    dp[left][k - 1],
                                    dp[k + 1][right]
                            ),
                            Math.multiplyExact(
                                    Math.multiplyExact(
                                            nums[left - 1],
                                            nums[k]
                                    ),
                                    nums[right + 1]
                            )
                    );

                    if (coins > dp[left][right]) {
                        dp[left][right] = coins;
                        choice[left][right] = k;
                    }
                }
            }
        }

        List<Integer> order = new ArrayList<>();

        reconstructBalloons(1, n, choice, order);

        return new BurstResult(
                dp[1][n],
                List.copyOf(order)
        );
    }

    private static void reconstructBalloons(
            int left,
            int right,
            int[][] choice,
            List<Integer> order
    ) {
        if (left > right) {
            return;
        }

        int k = choice[left][right];

        reconstructBalloons(left, k - 1, choice, order);
        reconstructBalloons(k + 1, right, choice, order);

        order.add(k - 1);
    }

    public static BSTResult optimalBST(
            int[] keys,
            double[] probabilities
    ) {
        if (keys == null || probabilities == null
                || keys.length == 0
                || keys.length != probabilities.length) {
            throw new IllegalArgumentException(
                    "Keys and probabilities must have equal nonzero lengths."
            );
        }

        int n = keys.length;
        double total = 0;

        for (int i = 0; i < n; i++) {
            if (i > 0 && keys[i] <= keys[i - 1]) {
                throw new IllegalArgumentException(
                        "Keys must be strictly increasing."
                );
            }

            double p = probabilities[i];

            if (!Double.isFinite(p) || p < 0) {
                throw new IllegalArgumentException(
                        "Probabilities must be finite and non-negative."
                );
            }

            total += p;
        }

        if (Math.abs(total - 1.0) > 1e-9) {
            throw new IllegalArgumentException(
                    "Probabilities must sum to 1."
            );
        }

        double[][] dp = new double[n][n];
        int[][] root = new int[n][n];

        for (int[] row : root) {
            Arrays.fill(row, -1);
        }

        double[] prefix = new double[n + 1];

        for (int i = 0; i < n; i++) {
            prefix[i + 1] = prefix[i] + probabilities[i];
        }

        for (int length = 1; length <= n; length++) {
            for (int i = 0; i <= n - length; i++) {
                int j = i + length - 1;

                double weight = prefix[j + 1] - prefix[i];
                double best = Double.POSITIVE_INFINITY;

                for (int r = i; r <= j; r++) {
                    double left = r > i ? dp[i][r - 1] : 0;
                    double right = r < j ? dp[r + 1][j] : 0;

                    double cost = left + right + weight;

                    if (cost < best) {
                        best = cost;
                        root[i][j] = r;
                    }
                }

                dp[i][j] = best;
            }
        }

        BSTNode tree = reconstructBST(keys, root, 0, n - 1);

        return new BSTResult(dp[0][n - 1], tree);
    }

    private static BSTNode reconstructBST(
            int[] keys,
            int[][] root,
            int i,
            int j
    ) {
        if (i > j) {
            return null;
        }

        int r = root[i][j];

        return new BSTNode(
                keys[r],
                reconstructBST(keys, root, i, r - 1),
                reconstructBST(keys, root, r + 1, j)
        );
    }

    public static IntervalResult intervalPartitioning(
            long[][] intervals
    ) {
        if (intervals == null) {
            throw new IllegalArgumentException(
                    "Intervals cannot be null."
            );
        }

        List<Interval> sorted = new ArrayList<>();

        for (int i = 0; i < intervals.length; i++) {
            if (intervals[i] == null || intervals[i].length != 2) {
                throw new IllegalArgumentException(
                        "Every interval must contain two boundaries."
                );
            }

            long start = intervals[i][0];
            long end = intervals[i][1];

            if (start >= end) {
                throw new IllegalArgumentException(
                        "Every interval must have start < end."
                );
            }

            sorted.add(new Interval(start, end, i));
        }

        sorted.sort(
                Comparator.comparingLong(Interval::start)
                        .thenComparingLong(Interval::end)
                        .thenComparingInt(Interval::originalIndex)
        );

        PriorityQueue<long[]> heap = new PriorityQueue<>(
                Comparator.comparingLong(a -> a[0])
        );

        int[] assignments = new int[intervals.length];
        Arrays.fill(assignments, -1);

        int resourceCount = 0;

        for (Interval interval : sorted) {
            int resourceId;

            if (!heap.isEmpty()
                    && heap.peek()[0] <= interval.start()) {
                resourceId = (int) heap.poll()[1];
            } else {
                resourceId = resourceCount++;
            }

            assignments[interval.originalIndex()] = resourceId;

            heap.offer(new long[]{
                    interval.end(),
                    resourceId
            });
        }

        return new IntervalResult(
                resourceCount,
                assignments
        );
    }

    private static void printTree(BSTNode node, String indent) {
        if (node == null) {
            return;
        }

        System.out.println(indent + node.key());

        printTree(node.left(), indent + "  L: ");
        printTree(node.right(), indent + "  R: ");
    }

    public static void main(String[] args) {
        try {
            MatrixResult matrix = matrixChainMultiplication(
                    new int[]{40, 20, 30, 10, 30}
            );

            BurstResult balloons = burstBalloons(
                    new int[]{3, 1, 5, 8}
            );

            BSTResult bst = optimalBST(
                    new int[]{10, 20, 30},
                    new double[]{0.3, 0.2, 0.5}
            );

            IntervalResult partition = intervalPartitioning(
                    new long[][]{
                            {1, 4},
                            {2, 5},
                            {7, 9},
                            {3, 6},
                            {5, 8}
                    }
            );

            System.out.println("Matrix Chain Multiplication");
            System.out.println("Minimum cost: " + matrix.minimumCost());
            System.out.println(
                    "Parenthesization: " + matrix.parenthesization()
            );

            System.out.println("\nBurst Balloons");
            System.out.println("Maximum coins: " + balloons.maximumCoins());
            System.out.println(
                    "Last balloon removal order: " + balloons.lastBalloons()
            );

            System.out.println("\nOptimal Binary Search Tree");
            System.out.printf(
                    "Expected cost: %.6f%n",
                    bst.minimumExpectedCost()
            );
            printTree(bst.root(), "");

            System.out.println("\nInterval Partitioning");
            System.out.println(
                    "Minimum resources: " + partition.minimumResources()
            );
            System.out.println(
                    "Assignments: " + Arrays.toString(partition.assignments())
            );

        } catch (ArithmeticException ex) {
            System.err.println("Arithmetic overflow: " + ex.getMessage());
            System.exit(1);
        } catch (IllegalArgumentException ex) {
            System.err.println("Input error: " + ex.getMessage());
            System.exit(1);
        }
    }
}
