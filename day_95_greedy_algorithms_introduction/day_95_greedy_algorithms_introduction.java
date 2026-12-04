import java.util.*;
import java.util.function.Function;
import java.util.stream.Collectors;

public class GreedyAlgorithmsEnterprise {

    enum Strategy {
        EARLIEST_FINISH,
        HIGHEST_VALUE,
        BEST_VALUE_RATIO,
        HIGHEST_PROFIT
    }

    enum ExecutionStatus {
        CREATED,
        RUNNING,
        COMPLETED,
        FAILED
    }

    record Activity(String name, int start, int finish) {
        Activity {
            if (name == null || name.isBlank()) {
                throw new IllegalArgumentException("Activity name is required.");
            }

            if (start < 0 || finish <= start) {
                throw new IllegalArgumentException("Invalid activity interval.");
            }
        }
    }

    record Item(String name, double value, double weight) {
        Item {
            if (
                name == null ||
                name.isBlank() ||
                !Double.isFinite(value) ||
                !Double.isFinite(weight) ||
                value < 0 ||
                weight <= 0
            ) {
                throw new IllegalArgumentException("Invalid item.");
            }
        }

        double ratio() {
            return value / weight;
        }
    }

    record Job(String name, int deadline, int profit) {
        Job {
            if (
                name == null ||
                name.isBlank() ||
                deadline <= 0 ||
                profit < 0
            ) {
                throw new IllegalArgumentException("Invalid job.");
            }
        }
    }

    record Allocation(String name, double fraction) {}

    record KnapsackResult(
        List<Allocation> allocations,
        double totalValue,
        double totalWeight
    ) {
        KnapsackResult {
            allocations = List.copyOf(allocations);
        }
    }

    record JobResult(List<Job> scheduled, int totalProfit) {
        JobResult {
            scheduled = List.copyOf(scheduled);
        }
    }

    record CoinResult(List<Integer> coins, boolean possible) {
        CoinResult {
            coins = List.copyOf(coins);
        }
    }

    record ExecutionRecord(
        String strategy,
        ExecutionStatus status,
        String message
    ) {}

    static class StrategyExecutionException extends RuntimeException {
        StrategyExecutionException(String message, Throwable cause) {
            super(message, cause);
        }
    }

    interface GreedyStrategy<I, O> {
        O execute(I input);
        Strategy strategy();
    }

    static class StrategyRegistry {
        private final Map<Strategy, GreedyStrategy<?, ?>> strategies =
            new EnumMap<>(Strategy.class);

        public <I, O> void register(
            GreedyStrategy<I, O> strategy
        ) {
            Objects.requireNonNull(strategy);

            if (strategies.containsKey(strategy.strategy())) {
                throw new IllegalStateException("Strategy already registered.");
            }

            strategies.put(strategy.strategy(), strategy);
        }

        public boolean contains(Strategy strategy) {
            return strategies.containsKey(strategy);
        }
    }

    static class GreedyService {

        private final List<ExecutionRecord> audit =
            new ArrayList<>();

        public List<Activity> selectActivities(
            Collection<Activity> activities
        ) {
            Objects.requireNonNull(activities);

            List<Activity> sorted = activities.stream()
                .sorted(
                    Comparator.comparingInt(Activity::finish)
                        .thenComparingInt(Activity::start)
                        .thenComparing(Activity::name)
                )
                .toList();

            List<Activity> selected = new ArrayList<>();
            int lastFinish = -1;

            for (Activity activity : sorted) {
                if (activity.start() >= lastFinish) {
                    selected.add(activity);
                    lastFinish = activity.finish();
                }
            }

            audit.add(new ExecutionRecord(
                Strategy.EARLIEST_FINISH.name(),
                ExecutionStatus.COMPLETED,
                "Selected " + selected.size() + " activities."
            ));

            return List.copyOf(selected);
        }

        public KnapsackResult fractionalKnapsack(
            Collection<Item> items,
            double capacity
        ) {
            if (!Double.isFinite(capacity) || capacity < 0) {
                throw new IllegalArgumentException("Invalid capacity.");
            }

            Objects.requireNonNull(items);

            List<Item> sorted = items.stream()
                .sorted(
                    Comparator.comparingDouble(Item::ratio).reversed()
                        .thenComparing(Item::name)
                )
                .toList();

            double remaining = capacity;
            double totalValue = 0;
            double totalWeight = 0;

            List<Allocation> allocations = new ArrayList<>();

            for (Item item : sorted) {
                if (remaining <= 0) break;

                double fraction = Math.min(
                    1.0,
                    remaining / item.weight()
                );

                allocations.add(new Allocation(item.name(), fraction));

                totalValue += item.value() * fraction;
                totalWeight += item.weight() * fraction;
                remaining -= item.weight() * fraction;
            }

            KnapsackResult result = new KnapsackResult(
                allocations,
                totalValue,
                totalWeight
            );

            audit.add(new ExecutionRecord(
                Strategy.BEST_VALUE_RATIO.name(),
                ExecutionStatus.COMPLETED,
                "Allocated total weight " + totalWeight
            ));

            return result;
        }

        public JobResult sequenceJobs(Collection<Job> jobs) {
            Objects.requireNonNull(jobs);

            List<Job> sorted = jobs.stream()
                .sorted(
                    Comparator.comparingInt(Job::profit).reversed()
                        .thenComparing(Job::name)
                )
                .toList();

            int maxDeadline = sorted.stream()
                .mapToInt(Job::deadline)
                .max()
                .orElse(0);

            Job[] slots = new Job[maxDeadline + 1];
            int totalProfit = 0;

            for (Job job : sorted) {
                for (
                    int slot = Math.min(job.deadline(), maxDeadline);
                    slot >= 1;
                    slot--
                ) {
                    if (slots[slot] == null) {
                        slots[slot] = job;
                        totalProfit += job.profit();
                        break;
                    }
                }
            }

            List<Job> scheduled = Arrays.stream(slots)
                .skip(1)
                .filter(Objects::nonNull)
                .toList();

            audit.add(new ExecutionRecord(
                Strategy.HIGHEST_PROFIT.name(),
                ExecutionStatus.COMPLETED,
                "Scheduled " + scheduled.size() + " jobs."
            ));

            return new JobResult(scheduled, totalProfit);
        }

        public CoinResult greedyCoinChange(
            int[] denominations,
            int amount
        ) {
            validateCoins(denominations, amount);

            int[] sorted = denominations.clone();
            Arrays.sort(sorted);

            List<Integer> result = new ArrayList<>();
            int remaining = amount;

            for (int i = sorted.length - 1; i >= 0; i--) {
                int coin = sorted[i];
                int count = remaining / coin;

                for (int j = 0; j < count; j++) {
                    result.add(coin);
                }

                remaining %= coin;
            }

            return new CoinResult(result, remaining == 0);
        }

        public CoinResult optimalCoinChange(
            int[] denominations,
            int amount
        ) {
            validateCoins(denominations, amount);

            int inf = Integer.MAX_VALUE / 2;
            int[] dp = new int[amount + 1];
            int[] previous = new int[amount + 1];

            Arrays.fill(dp, inf);
            Arrays.fill(previous, -1);

            dp[0] = 0;

            for (int current = 1; current <= amount; current++) {
                for (int coin : denominations) {
                    if (
                        coin <= current &&
                        dp[current - coin] + 1 < dp[current]
                    ) {
                        dp[current] = dp[current - coin] + 1;
                        previous[current] = coin;
                    }
                }
            }

            if (dp[amount] == inf) {
                return new CoinResult(List.of(), false);
            }

            List<Integer> result = new ArrayList<>();
            int current = amount;

            while (current > 0) {
                int coin = previous[current];

                if (coin == -1) {
                    throw new IllegalStateException(
                        "Invalid reconstruction state."
                    );
                }

                result.add(coin);
                current -= coin;
            }

            return new CoinResult(result, true);
        }

        private void validateCoins(int[] denominations, int amount) {
            if (amount < 0 || denominations == null || denominations.length == 0) {
                throw new IllegalArgumentException("Invalid coin input.");
            }

            Set<Integer> unique = new HashSet<>();

            for (int coin : denominations) {
                if (coin <= 0 || !unique.add(coin)) {
                    throw new IllegalArgumentException(
                        "Invalid or duplicate denomination."
                    );
                }
            }
        }

        public List<ExecutionRecord> getAudit() {
            return List.copyOf(audit);
        }
    }

    static class ExecutionCoordinator {

        private ExecutionStatus status = ExecutionStatus.CREATED;

        public <I, O> O execute(
            String operation,
            Function<I, O> function,
            I input
        ) {
            if (status == ExecutionStatus.RUNNING) {
                throw new IllegalStateException("Execution already running.");
            }

            status = ExecutionStatus.RUNNING;

            try {
                O result = function.apply(input);
                status = ExecutionStatus.COMPLETED;
                return result;
            } catch (RuntimeException exception) {
                status = ExecutionStatus.FAILED;

                throw new StrategyExecutionException(
                    "Operation failed: " + operation,
                    exception
                );
            }
        }

        public ExecutionStatus status() {
            return status;
        }
    }

    private static void testService(GreedyService service) {
        List<Activity> activities = service.selectActivities(
            List.of(
                new Activity("A", 1, 3),
                new Activity("B", 2, 5),
                new Activity("C", 3, 4)
            )
        );

        if (activities.size() != 2) {
            throw new AssertionError("Activity selection failed.");
        }

        KnapsackResult result = service.fractionalKnapsack(
            List.of(
                new Item("A", 60, 10),
                new Item("B", 100, 20),
                new Item("C", 120, 30)
            ),
            50
        );

        if (Math.abs(result.totalValue() - 240) > 0.000001) {
            throw new AssertionError("Knapsack test failed.");
        }

        CoinResult greedy = service.greedyCoinChange(
            new int[]{1, 3, 4},
            6
        );

        CoinResult optimal = service.optimalCoinChange(
            new int[]{1, 3, 4},
            6
        );

        if (greedy.coins().size() != 3 || optimal.coins().size() != 2) {
            throw new AssertionError("Coin change comparison failed.");
        }

        JobResult jobs = service.sequenceJobs(
            List.of(
                new Job("A", 2, 100),
                new Job("B", 1, 19),
                new Job("C", 2, 27)
            )
        );

        if (jobs.totalProfit() != 127) {
            throw new AssertionError("Job scheduling failed.");
        }

        System.out.println("All Java 17 tests passed.");
    }

    public static void main(String[] args) {
        GreedyService service = new GreedyService();

        System.out.println("ACTIVITY SELECTION");

        List<Activity> activities = service.selectActivities(
            List.of(
                new Activity("A", 1, 4),
                new Activity("B", 3, 5),
                new Activity("C", 0, 6),
                new Activity("D", 5, 7),
                new Activity("E", 8, 9),
                new Activity("F", 5, 9),
                new Activity("G", 6, 10),
                new Activity("H", 8, 11),
                new Activity("I", 2, 14),
                new Activity("J", 12, 16)
            )
        );

        activities.forEach(System.out::println);

        System.out.println("\nFRACTIONAL KNAPSACK");

        KnapsackResult knapsack = service.fractionalKnapsack(
            List.of(
                new Item("Laptop", 600, 10),
                new Item("Camera", 500, 20),
                new Item("Tablet", 300, 15),
                new Item("Phone", 200, 5)
            ),
            30
        );

        knapsack.allocations().forEach(System.out::println);
        System.out.println("Value: " + knapsack.totalValue());
        System.out.println("Weight: " + knapsack.totalWeight());

        System.out.println("\nCOIN CHANGE");

        System.out.println(
            "Greedy standard: " +
            service.greedyCoinChange(new int[]{25, 10, 5, 1}, 63)
        );

        System.out.println(
            "Greedy counterexample: " +
            service.greedyCoinChange(new int[]{1, 3, 4}, 6)
        );

        System.out.println(
            "Optimal counterexample: " +
            service.optimalCoinChange(new int[]{1, 3, 4}, 6)
        );

        System.out.println("\nJOB SCHEDULING");

        JobResult jobs = service.sequenceJobs(
            List.of(
                new Job("J1", 2, 100),
                new Job("J2", 1, 19),
                new Job("J3", 2, 27),
                new Job("J4", 1, 25),
                new Job("J5", 3, 15)
            )
        );

        jobs.scheduled().forEach(System.out::println);
        System.out.println("Total profit: " + jobs.totalProfit());

        System.out.println("\nEXECUTION COORDINATOR");

        ExecutionCoordinator coordinator = new ExecutionCoordinator();

        String result = coordinator.execute(
            "Strategy validation",
            input -> "Strategy execution completed: " + input,
            "Greedy algorithms"
        );

        System.out.println(result);
        System.out.println("Status: " + coordinator.status());

        System.out.println("\nAUDIT RECORDS");

        service.getAudit().forEach(System.out::println);

        testService(new GreedyService());
    }
}
