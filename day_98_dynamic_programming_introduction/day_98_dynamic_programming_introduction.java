/*
 * Dynamic Programming: Enterprise Resource Allocation System
 *
 * Java version: Java 17
 *
 * Features:
 * - Immutable domain records
 * - Memoized computation service
 * - Tabulation service
 * - Resource allocation using 0/1 Knapsack
 * - Project selection under a fixed budget
 * - Longest Common Subsequence
 * - Minimum coin change
 * - Validation and custom exceptions
 * - State reconstruction
 * - Enterprise reporting
 *
 * Compile:
 * javac DynamicProgramming.java
 *
 * Execute:
 * java DynamicProgramming
 */

import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Optional;
import java.util.stream.Collectors;

public class DynamicProgramming {

    enum ComputationMethod {
        MEMOIZATION,
        TABULATION,
        SPACE_OPTIMIZED
    }

    enum AllocationStatus {
        ALLOCATED,
        NOT_ALLOCATED
    }

    static class DomainException extends RuntimeException {
        DomainException(String message) {
            super(message);
        }
    }

    record Project(
        String projectId,
        String name,
        int requiredBudget,
        long businessValue
    ) {
        Project {
            if (projectId == null || projectId.isBlank()) {
                throw new DomainException("Project ID is required.");
            }

            if (name == null || name.isBlank()) {
                throw new DomainException("Project name is required.");
            }

            if (requiredBudget <= 0) {
                throw new DomainException(
                    "Project budget must be positive."
                );
            }

            if (businessValue < 0) {
                throw new DomainException(
                    "Business value cannot be negative."
                );
            }
        }
    }

    record AllocationDecision(
        String projectId,
        String projectName,
        AllocationStatus status,
        int budget,
        long value
    ) {}

    record AllocationReport(
        long maximumValue,
        int allocatedBudget,
        int availableBudget,
        List<AllocationDecision> decisions
    ) {
        AllocationReport {
            decisions = List.copyOf(decisions);
        }
    }

    record LCSReport(int length, String sequence) {}

    record CoinReport(int minimumCoins, List<Integer> coins) {
        CoinReport {
            coins = List.copyOf(coins);
        }
    }

    static final class MemoizationService {

        private final Map<Integer, Long> cache = new HashMap<>();

        public long fibonacci(int n) {
            validateNonNegative(n, "n");

            if (n > 92) {
                throw new DomainException(
                    "Result exceeds signed long range."
                );
            }

            return solve(n);
        }

        private long solve(int n) {
            if (n <= 1) {
                return n;
            }

            Long cached = cache.get(n);

            if (cached != null) {
                return cached;
            }

            long result = solve(n - 1) + solve(n - 2);
            cache.put(n, result);

            return result;
        }

        public int cachedStates() {
            return cache.size();
        }

        public void clear() {
            cache.clear();
        }
    }

    static final class TabulationService {

        public long fibonacci(int n) {
            validateNonNegative(n, "n");

            if (n > 92) {
                throw new DomainException(
                    "Result exceeds signed long range."
                );
            }

            if (n <= 1) {
                return n;
            }

            long[] dp = new long[n + 1];
            dp[1] = 1;

            for (int i = 2; i <= n; i++) {
                dp[i] = dp[i - 1] + dp[i - 2];
            }

            return dp[n];
        }

        public long fibonacciOptimized(int n) {
            validateNonNegative(n, "n");

            if (n > 92) {
                throw new DomainException(
                    "Result exceeds signed long range."
                );
            }

            long previous = 0;
            long current = 1;

            for (int i = 0; i < n; i++) {
                long next = previous + current;
                previous = current;
                current = next;
            }

            return previous;
        }
    }

    static final class ResourceAllocationService {

        public AllocationReport allocate(
            List<Project> projects,
            int availableBudget
        ) {
            Objects.requireNonNull(projects, "Projects cannot be null.");

            if (availableBudget < 0) {
                throw new DomainException(
                    "Available budget cannot be negative."
                );
            }

            if (projects.stream().anyMatch(Objects::isNull)) {
                throw new DomainException(
                    "Project collection contains null entries."
                );
            }

            long distinctIds = projects.stream()
                .map(Project::projectId)
                .distinct()
                .count();

            if (distinctIds != projects.size()) {
                throw new DomainException(
                    "Project identifiers must be unique."
                );
            }

            int n = projects.size();

            long[][] dp = new long[n + 1][availableBudget + 1];

            for (int i = 1; i <= n; i++) {
                Project project = projects.get(i - 1);

                for (int budget = 0;
                     budget <= availableBudget;
                     budget++) {

                    dp[i][budget] = dp[i - 1][budget];

                    if (project.requiredBudget() <= budget) {
                        long candidate =
                            dp[i - 1][budget - project.requiredBudget()]
                            + project.businessValue();

                        dp[i][budget] = Math.max(
                            dp[i][budget],
                            candidate
                        );
                    }
                }
            }

            boolean[] selected = new boolean[n];

            int remaining = availableBudget;

            for (int i = n; i > 0; i--) {
                if (
                    dp[i][remaining] !=
                    dp[i - 1][remaining]
                ) {
                    Project project = projects.get(i - 1);

                    selected[i - 1] = true;
                    remaining -= project.requiredBudget();
                }
            }

            List<AllocationDecision> decisions =
                new ArrayList<>();

            int allocatedBudget = 0;

            for (int i = 0; i < n; i++) {
                Project project = projects.get(i);

                AllocationStatus status = selected[i]
                    ? AllocationStatus.ALLOCATED
                    : AllocationStatus.NOT_ALLOCATED;

                if (selected[i]) {
                    allocatedBudget += project.requiredBudget();
                }

                decisions.add(
                    new AllocationDecision(
                        project.projectId(),
                        project.name(),
                        status,
                        project.requiredBudget(),
                        project.businessValue()
                    )
                );
            }

            return new AllocationReport(
                dp[n][availableBudget],
                allocatedBudget,
                availableBudget,
                decisions
            );
        }
    }

    static final class SequenceAnalysisService {

        public LCSReport longestCommonSubsequence(
            String first,
            String second
        ) {
            Objects.requireNonNull(first, "First string is required.");
            Objects.requireNonNull(second, "Second string is required.");

            int[] a = first.codePoints().toArray();
            int[] b = second.codePoints().toArray();

            int m = a.length;
            int n = b.length;

            int[][] dp = new int[m + 1][n + 1];

            for (int i = 1; i <= m; i++) {
                for (int j = 1; j <= n; j++) {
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

            List<Integer> result = new ArrayList<>();

            int i = m;
            int j = n;

            while (i > 0 && j > 0) {
                if (a[i - 1] == b[j - 1]) {
                    result.add(a[i - 1]);
                    i--;
                    j--;
                } else if (
                    dp[i - 1][j] >= dp[i][j - 1]
                ) {
                    i--;
                } else {
                    j--;
                }
            }

            StringBuilder sequence = new StringBuilder();

            for (int k = result.size() - 1; k >= 0; k--) {
                sequence.appendCodePoint(result.get(k));
            }

            return new LCSReport(
                dp[m][n],
                sequence.toString()
            );
        }
    }

    static final class FinancialOptimizationService {

        public CoinReport minimumCoinChange(
            List<Integer> denominations,
            int amount
        ) {
            Objects.requireNonNull(
                denominations,
                "Denominations cannot be null."
            );

            if (amount < 0) {
                throw new DomainException(
                    "Amount cannot be negative."
                );
            }

            if (
                denominations.stream().anyMatch(
                    coin -> coin == null || coin <= 0
                )
            ) {
                throw new DomainException(
                    "Coin denominations must be positive."
                );
            }

            if (denominations.isEmpty()) {
                if (amount == 0) {
                    return new CoinReport(0, List.of());
                }

                return new CoinReport(-1, List.of());
            }

            int[] dp = new int[amount + 1];
            int[] parent = new int[amount + 1];

            Arrays.fill(dp, Integer.MAX_VALUE / 2);
            Arrays.fill(parent, -1);

            dp[0] = 0;

            for (int current = 1; current <= amount; current++) {
                for (int coin : denominations) {
                    if (
                        coin <= current &&
                        dp[current - coin] + 1 < dp[current]
                    ) {
                        dp[current] = dp[current - coin] + 1;
                        parent[current] = coin;
                    }
                }
            }

            if (dp[amount] >= Integer.MAX_VALUE / 2) {
                return new CoinReport(-1, List.of());
            }

            List<Integer> selected = new ArrayList<>();
            int remaining = amount;

            while (remaining > 0) {
                int coin = parent[remaining];

                if (coin == -1) {
                    throw new DomainException(
                        "Invalid coin reconstruction."
                    );
                }

                selected.add(coin);
                remaining -= coin;
            }

            return new CoinReport(dp[amount], selected);
        }
    }

    private static void validateNonNegative(
        int value,
        String name
    ) {
        if (value < 0) {
            throw new DomainException(
                name + " cannot be negative."
            );
        }
    }

    private static void runTests() {
        MemoizationService memo = new MemoizationService();
        TabulationService tabulation = new TabulationService();

        if (memo.fibonacci(10) != 55) {
            throw new AssertionError("Memoization failed.");
        }

        if (tabulation.fibonacci(20) != 6765) {
            throw new AssertionError("Tabulation failed.");
        }

        if (tabulation.fibonacciOptimized(50) != 12586269025L) {
            throw new AssertionError("Optimized Fibonacci failed.");
        }

        List<Project> projects = List.of(
            new Project("P101", "Cloud Platform", 3, 40),
            new Project("P102", "Security Platform", 2, 50),
            new Project("P103", "Data Platform", 1, 20)
        );

        ResourceAllocationService allocation =
            new ResourceAllocationService();

        AllocationReport report = allocation.allocate(
            projects,
            3
        );

        if (report.maximumValue() != 70) {
            throw new AssertionError("Allocation failed.");
        }

        SequenceAnalysisService sequence =
            new SequenceAnalysisService();

        LCSReport lcs = sequence.longestCommonSubsequence(
            "ABCBDAB",
            "BDCABA"
        );

        if (lcs.length() != 4) {
            throw new AssertionError("LCS failed.");
        }

        FinancialOptimizationService finance =
            new FinancialOptimizationService();

        CoinReport coins = finance.minimumCoinChange(
            List.of(1, 3, 4),
            6
        );

        if (coins.minimumCoins() != 2) {
            throw new AssertionError("Coin change failed.");
        }

        CoinReport impossible = finance.minimumCoinChange(
            List.of(2),
            3
        );

        if (impossible.minimumCoins() != -1) {
            throw new AssertionError("Impossible case failed.");
        }

        System.out.println("All enterprise tests passed.");
    }

    public static void main(String[] args) {
        try {
            System.out.println(
                "ENTERPRISE DYNAMIC PROGRAMMING SYSTEM"
            );

            System.out.println(
                "======================================"
            );

            MemoizationService memoization =
                new MemoizationService();

            TabulationService tabulation =
                new TabulationService();

            System.out.println("\nFibonacci Analysis");

            System.out.println(
                "Memoized result: " +
                memoization.fibonacci(40)
            );

            System.out.println(
                "Tabulated result: " +
                tabulation.fibonacci(40)
            );

            System.out.println(
                "Optimized result: " +
                tabulation.fibonacciOptimized(40)
            );

            System.out.println(
                "Cached states: " +
                memoization.cachedStates()
            );

            System.out.println("\nEnterprise Resource Allocation");

            List<Project> projects = List.of(
                new Project(
                    "P101",
                    "Cloud Infrastructure",
                    3,
                    40
                ),
                new Project(
                    "P102",
                    "Cybersecurity Platform",
                    2,
                    50
                ),
                new Project(
                    "P103",
                    "Data Analytics",
                    1,
                    20
                ),
                new Project(
                    "P104",
                    "Enterprise Automation",
                    4,
                    70
                )
            );

            ResourceAllocationService allocation =
                new ResourceAllocationService();

            AllocationReport report = allocation.allocate(
                projects,
                5
            );

            System.out.println(
                "Available budget: " + report.availableBudget()
            );

            System.out.println(
                "Allocated budget: " + report.allocatedBudget()
            );

            System.out.println(
                "Maximum business value: " + report.maximumValue()
            );

            System.out.println("\nProject Decisions");

            for (AllocationDecision decision : report.decisions()) {
                System.out.printf(
                    "%s | %-28s | %-13s | Budget: %d | Value: %d%n",
                    decision.projectId(),
                    decision.projectName(),
                    decision.status(),
                    decision.budget(),
                    decision.value()
                );
            }

            System.out.println("\nSequence Analysis");

            SequenceAnalysisService sequence =
                new SequenceAnalysisService();

            LCSReport lcs = sequence.longestCommonSubsequence(
                "ABCBDAB",
                "BDCABA"
            );

            System.out.println("LCS length: " + lcs.length());
            System.out.println("LCS sequence: " + lcs.sequence());

            System.out.println("\nFinancial Optimization");

            FinancialOptimizationService finance =
                new FinancialOptimizationService();

            CoinReport coins = finance.minimumCoinChange(
                List.of(1, 3, 4),
                6
            );

            System.out.println(
                "Minimum coins: " + coins.minimumCoins()
            );

            System.out.println(
                "Selected coins: " + coins.coins()
            );

            runTests();

            System.out.println("\nComplexity Reference");

            System.out.println(
                "Memoization: O(n) time and O(n) space"
            );

            System.out.println(
                "Tabulation: O(n) time and O(n) space"
            );

            System.out.println(
                "Resource allocation: O(projects * budget)"
            );

            System.out.println(
                "LCS: O(m * n) time and space"
            );

            System.out.println(
                "Coin change: O(amount * denominations)"
            );

        } catch (DomainException error) {
            System.err.println(
                "Business validation failure: " + error.getMessage()
            );

            System.exitCode = 1;
        }
    }
}
