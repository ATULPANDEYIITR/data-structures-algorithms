import java.util.*;
import java.util.stream.Collectors;

/*
 * Knapsack Dynamic Programming
 *
 * Java 17 Enterprise-Oriented Implementation
 *
 * Algorithms:
 * 1. 0/1 Knapsack
 * 2. Unbounded Knapsack
 * 3. Subset Sum
 * 4. Equal Partition
 * 5. Minimum Coin Change
 * 6. Coin Change Combinations
 */

public class KnapsackDynamicProgramming {

    private static final int MAX_CAPACITY = 1_000_000;

    enum Algorithm {
        ZERO_ONE,
        UNBOUNDED,
        SUBSET_SUM,
        EQUAL_PARTITION,
        MINIMUM_COIN_CHANGE,
        COIN_CHANGE_COMBINATIONS
    }

    enum ExecutionStatus {
        COMPLETED,
        REJECTED
    }

    record Item(String id, int weight, long value) {

        Item {
            if (id == null || id.isBlank()) {
                throw new IllegalArgumentException(
                    "Item ID cannot be empty."
                );
            }

            if (weight <= 0 || value < 0) {
                throw new IllegalArgumentException(
                    "Invalid weight or value."
                );
            }
        }
    }

    record KnapsackResult(
        long maximumValue,
        int totalWeight,
        Map<String, Integer> itemCounts
    ) {
        KnapsackResult {
            itemCounts = Map.copyOf(itemCounts);
        }
    }

    record ExecutionRecord(
        Algorithm algorithm,
        ExecutionStatus status,
        String message,
        Object result
    ) {}

    static class DomainException extends RuntimeException {
        DomainException(String message) {
            super(message);
        }
    }

    interface AlgorithmService<T> {
        T execute();
    }

    static class InputValidator {

        static void capacity(int capacity) {
            if (capacity < 0 || capacity > MAX_CAPACITY) {
                throw new DomainException(
                    "Capacity is outside the permitted range."
                );
            }
        }

        static void items(List<Item> items) {
            Objects.requireNonNull(items, "Items cannot be null.");

            Set<String> ids = new HashSet<>();

            for (Item item : items) {
                Objects.requireNonNull(item, "Null item detected.");

                if (!ids.add(item.id())) {
                    throw new DomainException(
                        "Duplicate item ID: " + item.id()
                    );
                }
            }
        }

        static void numbers(List<Integer> numbers, boolean allowZero) {
            Objects.requireNonNull(numbers, "Input cannot be null.");

            for (Integer number : numbers) {
                if (number == null) {
                    throw new DomainException("Null number detected.");
                }

                if (allowZero ? number < 0 : number <= 0) {
                    throw new DomainException(
                        "Invalid numeric input: " + number
                    );
                }
            }
        }

        static void uniqueCoins(List<Integer> coins) {
            if (new HashSet<>(coins).size() != coins.size()) {
                throw new DomainException(
                    "Coin denominations must be unique."
                );
            }
        }
    }

    static class KnapsackService {

        KnapsackResult zeroOne(
            List<Item> items,
            int capacity
        ) {

            InputValidator.items(items);
            InputValidator.capacity(capacity);

            int n = items.size();

            long[][] dp = new long[n + 1][capacity + 1];

            for (int i = 1; i <= n; i++) {

                Item item = items.get(i - 1);

                for (int w = 0; w <= capacity; w++) {

                    dp[i][w] = dp[i - 1][w];

                    if (item.weight() <= w) {
                        long candidate =
                            Math.addExact(
                                dp[i - 1][w - item.weight()],
                                item.value()
                            );

                        dp[i][w] = Math.max(
                            dp[i][w],
                            candidate
                        );
                    }
                }
            }

            Map<String, Integer> counts = new LinkedHashMap<>();

            int remaining = capacity;
            int totalWeight = 0;

            for (int i = n; i > 0; i--) {

                if (dp[i][remaining] != dp[i - 1][remaining]) {

                    Item item = items.get(i - 1);

                    counts.put(item.id(), 1);
                    totalWeight += item.weight();

                    remaining -= item.weight();
                }
            }

            return new KnapsackResult(
                dp[n][capacity],
                totalWeight,
                counts
            );
        }

        KnapsackResult unbounded(
            List<Item> items,
            int capacity
        ) {

            InputValidator.items(items);
            InputValidator.capacity(capacity);

            long[] dp = new long[capacity + 1];
            int[] choices = new int[capacity + 1];

            Arrays.fill(choices, -1);

            for (int i = 0; i < items.size(); i++) {

                Item item = items.get(i);

                for (int w = item.weight(); w <= capacity; w++) {

                    long candidate = Math.addExact(
                        dp[w - item.weight()],
                        item.value()
                    );

                    if (candidate > dp[w]) {
                        dp[w] = candidate;
                        choices[w] = i;
                    }
                }
            }

            Map<String, Integer> counts = new LinkedHashMap<>();

            int remaining = capacity;
            int totalWeight = 0;

            while (remaining > 0 && choices[remaining] != -1) {

                Item item = items.get(choices[remaining]);

                counts.merge(item.id(), 1, Integer::sum);

                totalWeight += item.weight();
                remaining -= item.weight();
            }

            return new KnapsackResult(
                dp[capacity],
                totalWeight,
                counts
            );
        }

        boolean subsetSum(List<Integer> numbers, int target) {

            InputValidator.numbers(numbers, true);
            InputValidator.capacity(target);

            boolean[] dp = new boolean[target + 1];
            dp[0] = true;

            for (int number : numbers) {

                for (int sum = target; sum >= number; sum--) {

                    dp[sum] |= dp[sum - number];
                }
            }

            return dp[target];
        }

        boolean equalPartition(List<Integer> numbers) {

            InputValidator.numbers(numbers, true);

            long total = 0;

            for (int number : numbers) {
                total = Math.addExact(total, number);
            }

            if (total % 2 != 0) {
                return false;
            }

            if (total / 2 > MAX_CAPACITY) {
                throw new DomainException(
                    "Partition target exceeds configured limit."
                );
            }

            return subsetSum(numbers, (int) (total / 2));
        }

        int minimumCoinChange(
            List<Integer> coins,
            int amount
        ) {

            InputValidator.numbers(coins, false);
            InputValidator.capacity(amount);
            InputValidator.uniqueCoins(coins);

            int[] dp = new int[amount + 1];

            Arrays.fill(dp, amount + 1);
            dp[0] = 0;

            for (int coin : coins) {

                for (int value = coin; value <= amount; value++) {

                    dp[value] = Math.min(
                        dp[value],
                        dp[value - coin] + 1
                    );
                }
            }

            return dp[amount] > amount ? -1 : dp[amount];
        }

        long coinCombinations(
            List<Integer> coins,
            int amount
        ) {

            InputValidator.numbers(coins, false);
            InputValidator.capacity(amount);
            InputValidator.uniqueCoins(coins);

            long[] dp = new long[amount + 1];
            dp[0] = 1;

            for (int coin : coins) {

                for (int value = coin; value <= amount; value++) {

                    dp[value] = Math.addExact(
                        dp[value],
                        dp[value - coin]
                    );
                }
            }

            return dp[amount];
        }
    }

    static class ExecutionService {

        private final KnapsackService service =
            new KnapsackService();

        private final List<ExecutionRecord> auditLog =
            new ArrayList<>();

        <T> T execute(
            Algorithm algorithm,
            AlgorithmService<T> operation
        ) {

            try {

                T result = operation.execute();

                auditLog.add(
                    new ExecutionRecord(
                        algorithm,
                        ExecutionStatus.COMPLETED,
                        "Execution completed.",
                        result
                    )
                );

                return result;

            } catch (RuntimeException exception) {

                auditLog.add(
                    new ExecutionRecord(
                        algorithm,
                        ExecutionStatus.REJECTED,
                        exception.getMessage(),
                        null
                    )
                );

                throw exception;
            }
        }

        List<ExecutionRecord> getAuditLog() {
            return List.copyOf(auditLog);
        }

        KnapsackService getService() {
            return service;
        }
    }

    private static void runTests(KnapsackService service) {

        List<Item> items = List.of(
            new Item("A", 2, 3),
            new Item("B", 3, 4)
        );

        assert service.zeroOne(items, 3).maximumValue() == 4;
        assert service.unbounded(items, 6).maximumValue() == 9;

        assert service.subsetSum(
            List.of(3, 4, 5), 9
        );

        assert !service.subsetSum(
            List.of(3, 4, 5), 20
        );

        assert service.equalPartition(
            List.of(1, 5, 11, 5)
        );

        assert !service.equalPartition(
            List.of(1, 2, 3, 5)
        );

        assert service.minimumCoinChange(
            List.of(1, 2, 5), 11
        ) == 3;

        assert service.minimumCoinChange(
            List.of(2), 3
        ) == -1;

        assert service.coinCombinations(
            List.of(1, 2, 5), 5
        ) == 4;

        assert service.subsetSum(
            List.of(), 0
        );

        try {
            service.minimumCoinChange(List.of(0, 1), 5);
            throw new AssertionError("Invalid input accepted.");
        } catch (DomainException expected) {
            // Expected validation failure.
        }

        System.out.println("All Java 17 tests passed.");
    }

    public static void main(String[] args) {

        ExecutionService execution = new ExecutionService();
        KnapsackService service = execution.getService();

        runTests(service);

        List<Item> items = List.of(
            new Item("Laptop", 3, 2000),
            new Item("Camera", 2, 1500),
            new Item("Tablet", 1, 1000),
            new Item("Monitor", 4, 2500)
        );

        KnapsackResult zeroOne = execution.execute(
            Algorithm.ZERO_ONE,
            () -> service.zeroOne(items, 5)
        );

        System.out.println("\n0/1 Knapsack");
        System.out.println("Value: " + zeroOne.maximumValue());
        System.out.println("Weight: " + zeroOne.totalWeight());
        System.out.println("Items: " + zeroOne.itemCounts());

        KnapsackResult unbounded = execution.execute(
            Algorithm.UNBOUNDED,
            () -> service.unbounded(items, 5)
        );

        System.out.println("\nUnbounded Knapsack");
        System.out.println("Value: " + unbounded.maximumValue());
        System.out.println("Counts: " + unbounded.itemCounts());

        boolean subset = execution.execute(
            Algorithm.SUBSET_SUM,
            () -> service.subsetSum(
                List.of(3, 34, 4, 12, 5, 2), 9
            )
        );

        System.out.println("\nSubset Sum: " + subset);

        boolean partition = execution.execute(
            Algorithm.EQUAL_PARTITION,
            () -> service.equalPartition(
                List.of(1, 5, 11, 5)
            )
        );

        System.out.println("Equal Partition: " + partition);

        int coins = execution.execute(
            Algorithm.MINIMUM_COIN_CHANGE,
            () -> service.minimumCoinChange(
                List.of(1, 2, 5), 11
            )
        );

        System.out.println("Minimum Coins: " + coins);

        long combinations = execution.execute(
            Algorithm.COIN_CHANGE_COMBINATIONS,
            () -> service.coinCombinations(
                List.of(1, 2, 5), 5
            )
        );

        System.out.println("Coin Combinations: " + combinations);

        System.out.println("\nExecution Audit");

        execution.getAuditLog().forEach(record ->
            System.out.println(
                record.algorithm() + " | " +
                record.status() + " | " +
                record.message()
            )
        );
    }
}
