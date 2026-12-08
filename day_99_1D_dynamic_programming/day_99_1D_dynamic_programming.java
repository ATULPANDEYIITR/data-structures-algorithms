
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;

public class DynamicProgrammingEnterprise {

    enum ProblemType {
        FIBONACCI,
        CLIMBING_STAIRS,
        HOUSE_ROBBER,
        MINIMUM_COINS,
        ROD_CUTTING
    }

    record HousePlan(long maximumValue, List<Integer> selectedIndexes) {
        HousePlan {
            selectedIndexes = List.copyOf(selectedIndexes);
        }
    }

    record CalculationResult(
        ProblemType problem,
        long value,
        boolean cached
    ) {}

    static class InputValidationException extends RuntimeException {
        InputValidationException(String message) {
            super(message);
        }
    }

    static class CalculationException extends RuntimeException {
        CalculationException(String message) {
            super(message);
        }
    }

    interface DynamicProgrammingAlgorithm<I> {
        long execute(I input);
    }

    static final class MemoizationService {
        private final Map<String, Long> cache = new HashMap<>();

        synchronized long getOrCalculate(
            String key,
            java.util.function.LongSupplier calculation
        ) {
            Long existing = cache.get(key);

            if (existing != null) {
                return existing;
            }

            long result = calculation.getAsLong();
            cache.put(key, result);
            return result;
        }

        synchronized int cacheSize() {
            return cache.size();
        }

        synchronized void clear() {
            cache.clear();
        }
    }

    static final class DynamicProgrammingService {
        private final MemoizationService memoization =
            new MemoizationService();

        private static void validateNonNegative(int value, String field) {
            if (value < 0) {
                throw new InputValidationException(
                    field + " must be non-negative."
                );
            }
        }

        private static long checkedAdd(long a, long b) {
            try {
                return Math.addExact(a, b);
            } catch (ArithmeticException exception) {
                throw new CalculationException("Integer overflow.");
            }
        }

        long fibonacci(int n) {
            validateNonNegative(n, "n");

            if (n > 92) {
                throw new CalculationException(
                    "Fibonacci exceeds signed 64-bit range."
                );
            }

            return memoization.getOrCalculate(
                "F:" + n,
                () -> {
                    long previous = 0;
                    long current = 1;

                    for (int i = 0; i < n; i++) {
                        long next = checkedAdd(previous, current);
                        previous = current;
                        current = next;
                    }

                    return previous;
                }
            );
        }

        long climbingStairs(int n) {
            validateNonNegative(n, "n");

            if (n > 91) {
                throw new CalculationException(
                    "Stair count exceeds signed 64-bit range."
                );
            }

            return memoization.getOrCalculate(
                "S:" + n,
                () -> {
                    long previous = 1;
                    long current = 1;

                    for (int i = 2; i <= n; i++) {
                        long next = checkedAdd(previous, current);
                        previous = current;
                        current = next;
                    }

                    return current;
                }
            );
        }

        HousePlan houseRobber(List<Long> houses) {
            Objects.requireNonNull(houses, "Houses cannot be null.");

            int n = houses.size();
            long[] dp = new long[n + 1];

            for (int i = 0; i < n; i++) {
                long value = houses.get(i);

                if (value < 0) {
                    throw new InputValidationException(
                        "House values must be non-negative."
                    );
                }

                long take = checkedAdd(
                    value,
                    i >= 1 ? dp[i - 1] : 0
                );

                long skip = dp[i];
                dp[i + 1] = Math.max(take, skip);
            }

            List<Integer> selected = new ArrayList<>();
            int index = n;

            while (index > 0) {
                long take = checkedAdd(
                    houses.get(index - 1),
                    index >= 2 ? dp[index - 2] : 0
                );

                if (take > dp[index - 1]) {
                    selected.add(index - 1);
                    index -= 2;
                } else {
                    index--;
                }
            }

            java.util.Collections.reverse(selected);

            return new HousePlan(dp[n], selected);
        }

        long maximumNonAdjacentSum(List<Long> values) {
            Objects.requireNonNull(values, "Values cannot be null.");

            long previousTwo = 0;
            long previousOne = 0;

            for (long value : values) {
                long take = checkedAdd(previousTwo, value);
                long current = Math.max(previousOne, take);

                previousTwo = previousOne;
                previousOne = current;
            }

            return previousOne;
        }

        int minimumCoins(int amount, List<Integer> denominations) {
            validateNonNegative(amount, "amount");
            Objects.requireNonNull(denominations);

            if (denominations.isEmpty()) {
                throw new InputValidationException(
                    "Coin denominations cannot be empty."
                );
            }

            List<Integer> coins = denominations.stream()
                .distinct()
                .sorted()
                .toList();

            if (coins.stream().anyMatch(coin -> coin <= 0)) {
                throw new InputValidationException(
                    "Coin denominations must be positive."
                );
            }

            int unreachable = amount + 1;
            int[] dp = new int[amount + 1];
            Arrays.fill(dp, unreachable);
            dp[0] = 0;

            for (int current = 1; current <= amount; current++) {
                for (int coin : coins) {
                    if (coin > current) {
                        break;
                    }

                    dp[current] = Math.min(
                        dp[current],
                        dp[current - coin] + 1
                    );
                }
            }

            return dp[amount] == unreachable ? -1 : dp[amount];
        }

        long rodCutting(List<Long> prices, int length) {
            validateNonNegative(length, "length");
            Objects.requireNonNull(prices);

            if (length == 0) {
                return 0;
            }

            if (prices.size() < length) {
                throw new InputValidationException(
                    "Insufficient price entries."
                );
            }

            long[] dp = new long[length + 1];

            for (int current = 1; current <= length; current++) {
                long best = Long.MIN_VALUE;

                for (int cut = 1; cut <= current; cut++) {
                    best = Math.max(
                        best,
                        checkedAdd(
                            prices.get(cut - 1),
                            dp[current - cut]
                        )
                    );
                }

                dp[current] = best;
            }

            return dp[length];
        }

        int cacheSize() {
            return memoization.cacheSize();
        }
    }

    private static void runTests() {
        DynamicProgrammingService service =
            new DynamicProgrammingService();

        assert service.fibonacci(0) == 0;
        assert service.fibonacci(10) == 55;
        assert service.fibonacci(20) == 6765;

        assert service.climbingStairs(5) == 8;
        assert service.climbingStairs(0) == 1;

        HousePlan plan = service.houseRobber(
            List.of(2L, 7L, 9L, 3L, 1L)
        );

        assert plan.maximumValue() == 12;
        assert plan.selectedIndexes().equals(List.of(0, 2, 4));

        assert service.maximumNonAdjacentSum(
            List.of(3L, 2L, 7L, 10L)
        ) == 13;

        assert service.minimumCoins(
            11,
            List.of(1, 2, 5)
        ) == 3;

        assert service.minimumCoins(
            3,
            List.of(2)
        ) == -1;

        assert service.rodCutting(
            List.of(1L, 5L, 8L, 9L),
            4
        ) == 10;

        boolean rejected = false;

        try {
            service.fibonacci(-1);
        } catch (InputValidationException exception) {
            rejected = true;
        }

        assert rejected;

        rejected = false;

        try {
            service.fibonacci(93);
        } catch (CalculationException exception) {
            rejected = true;
        }

        assert rejected;

        System.out.println("All Java 17 tests passed.");
    }

    public static void main(String[] args) {
        runTests();

        DynamicProgrammingService service =
            new DynamicProgrammingService();

        System.out.println("\nEnterprise Dynamic Programming Engine");
        System.out.println("-------------------------------------");

        System.out.println("Fibonacci(15): " + service.fibonacci(15));
        System.out.println(
            "Climbing stairs(6): " + service.climbingStairs(6)
        );

        HousePlan plan = service.houseRobber(
            List.of(2L, 7L, 9L, 3L, 1L)
        );

        System.out.println(
            "Maximum robbery: " + plan.maximumValue()
        );

        System.out.println(
            "Selected houses: " + plan.selectedIndexes()
        );

        System.out.println(
            "Maximum non-adjacent sum: "
            + service.maximumNonAdjacentSum(
                List.of(4L, 1L, 8L, 3L, 6L)
            )
        );

        System.out.println(
            "Minimum coins: "
            + service.minimumCoins(27, List.of(1, 5, 10, 25))
        );

        System.out.println(
            "Maximum rod revenue: "
            + service.rodCutting(
                List.of(1L, 5L, 8L, 9L, 10L),
                5
            )
        );

        System.out.println(
            "Memoized calculations: " + service.cacheSize()
        );
    }
}
