import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Objects;
import java.util.Set;
import java.util.function.Function;

/**
 * Classical Greedy Algorithms
 *
 * Java 17
 * No external dependencies.
 *
 * Algorithms:
 * Activity Selection
 * Fractional Knapsack
 * Job Sequencing with Deadlines
 * Interval Scheduling
 * Minimum Railway Platforms
 */
public class GreedyAlgorithms {

    enum AlgorithmStatus {
        COMPLETED,
        REJECTED,
        FAILED
    }

    static class GreedyException extends RuntimeException {
        GreedyException(String message) {
            super(message);
        }
    }

    record Activity(String id, double start, double finish) {
        Activity {
            if (id == null || id.isBlank()) {
                throw new GreedyException("Activity ID is required.");
            }

            if (!Double.isFinite(start) ||
                !Double.isFinite(finish) ||
                start < 0 ||
                finish <= start) {
                throw new GreedyException(
                    "Invalid activity interval: " + id
                );
            }
        }
    }

    record Item(String id, double weight, double value) {
        Item {
            if (id == null || id.isBlank()) {
                throw new GreedyException("Item ID is required.");
            }

            if (!Double.isFinite(weight) ||
                !Double.isFinite(value) ||
                weight <= 0 ||
                value < 0) {
                throw new GreedyException(
                    "Invalid knapsack item: " + id
                );
            }
        }

        double ratio() {
            return value / weight;
        }
    }

    record Job(String id, int deadline, double profit) {
        Job {
            if (id == null || id.isBlank()) {
                throw new GreedyException("Job ID is required.");
            }

            if (deadline < 1 ||
                !Double.isFinite(profit) ||
                profit < 0) {
                throw new GreedyException("Invalid job: " + id);
            }
        }
    }

    record Train(String id, int arrival, int departure) {
        Train {
            if (id == null || id.isBlank()) {
                throw new GreedyException("Train ID is required.");
            }

            if (arrival < 0 || arrival >= 1440 ||
                departure < 0 || departure >= 1440 ||
                arrival == departure) {
                throw new GreedyException(
                    "Invalid train schedule: " + id
                );
            }
        }
    }

    record Fraction(String itemId, double fraction,
                    double weight, double value) {}

    record KnapsackResult(
        List<Fraction> selected,
        double totalWeight,
        double totalValue
    ) {}

    record JobAssignment(String jobId, int slot, double profit) {}

    record JobResult(
        List<JobAssignment> assignments,
        double totalProfit
    ) {}

    record TrainEvent(int time, int change, String trainId) {}

    record PlatformResult(int minimumPlatforms,
                          List<TrainEvent> timeline) {}

    record ExecutionResult<T>(
        AlgorithmStatus status,
        T result,
        String message
    ) {}

    interface GreedyOperation<T> {
        T execute();
    }

    interface SchedulingPolicy<T> {
        List<T> schedule(List<T> records);
    }

    static <T> void validateUniqueIds(
        List<T> records,
        Function<T, String> idExtractor,
        String entity
    ) {
        Set<String> ids = new HashSet<>();

        for (T record : records) {
            Objects.requireNonNull(record, entity + " cannot be null.");

            String id = idExtractor.apply(record);

            if (id == null || id.isBlank()) {
                throw new GreedyException(
                    entity + " identifier is invalid."
                );
            }

            if (!ids.add(id)) {
                throw new GreedyException(
                    "Duplicate " + entity + ": " + id
                );
            }
        }
    }

    static List<Activity> activitySelection(
        List<Activity> activities
    ) {
        validateUniqueIds(
            activities,
            Activity::id,
            "activity"
        );

        List<Activity> ordered = new ArrayList<>(activities);

        ordered.sort(
            Comparator.comparingDouble(Activity::finish)
                .thenComparingDouble(Activity::start)
                .thenComparing(Activity::id)
        );

        List<Activity> selected = new ArrayList<>();
        double lastFinish = Double.NEGATIVE_INFINITY;

        for (Activity activity : ordered) {
            if (activity.start() >= lastFinish) {
                selected.add(activity);
                lastFinish = activity.finish();
            }
        }

        return List.copyOf(selected);
    }

    static List<Activity> intervalScheduling(
        List<Activity> intervals
    ) {
        // Maximum-cardinality scheduling of half-open intervals.
        return activitySelection(intervals);
    }

    static KnapsackResult fractionalKnapsack(
        List<Item> items,
        double capacity
    ) {
        if (!Double.isFinite(capacity) || capacity < 0) {
            throw new GreedyException("Invalid capacity.");
        }

        validateUniqueIds(items, Item::id, "item");

        List<Item> ordered = new ArrayList<>(items);

        ordered.sort(
            Comparator.comparingDouble(Item::ratio)
                .reversed()
                .thenComparing(Item::id)
        );

        List<Fraction> selected = new ArrayList<>();

        double remaining = capacity;
        double totalWeight = 0;
        double totalValue = 0;

        for (Item item : ordered) {
            if (remaining <= 0) {
                break;
            }

            double fraction = Math.min(
                1.0,
                remaining / item.weight()
            );

            double weight = fraction * item.weight();
            double value = fraction * item.value();

            selected.add(
                new Fraction(item.id(), fraction, weight, value)
            );

            remaining -= weight;
            totalWeight += weight;
            totalValue += value;
        }

        return new KnapsackResult(
            List.copyOf(selected),
            totalWeight,
            totalValue
        );
    }

    static class DisjointSet {
        private final int[] parent;

        DisjointSet(int size) {
            parent = new int[size + 1];

            for (int i = 0; i <= size; i++) {
                parent[i] = i;
            }
        }

        int find(int slot) {
            if (parent[slot] != slot) {
                parent[slot] = find(parent[slot]);
            }

            return parent[slot];
        }

        void occupy(int slot) {
            parent[slot] = find(slot - 1);
        }
    }

    static JobResult jobSequencing(List<Job> jobs) {
        validateUniqueIds(jobs, Job::id, "job");

        if (jobs.isEmpty()) {
            return new JobResult(List.of(), 0);
        }

        int maximumDeadline = Math.min(
            jobs.size(),
            jobs.stream()
                .mapToInt(Job::deadline)
                .max()
                .orElse(0)
        );

        DisjointSet slots = new DisjointSet(maximumDeadline);

        List<Job> ordered = new ArrayList<>(jobs);

        ordered.sort(
            Comparator.comparingDouble(Job::profit)
                .reversed()
                .thenComparingInt(Job::deadline)
                .thenComparing(Job::id)
        );

        List<JobAssignment> assignments = new ArrayList<>();
        double totalProfit = 0;

        for (Job job : ordered) {
            int slot = slots.find(
                Math.min(job.deadline(), maximumDeadline)
            );

            if (slot > 0) {
                assignments.add(
                    new JobAssignment(job.id(), slot, job.profit())
                );

                totalProfit += job.profit();
                slots.occupy(slot);
            }
        }

        assignments.sort(
            Comparator.comparingInt(JobAssignment::slot)
        );

        return new JobResult(
            List.copyOf(assignments),
            totalProfit
        );
    }

    static PlatformResult minimumPlatforms(List<Train> trains) {
        validateUniqueIds(trains, Train::id, "train");

        List<TrainEvent> events = new ArrayList<>();

        for (Train train : trains) {
            int departure = train.departure();

            if (departure < train.arrival()) {
                departure += 1440;
            }

            events.add(
                new TrainEvent(
                    train.arrival(),
                    1,
                    train.id()
                )
            );

            events.add(
                new TrainEvent(
                    departure,
                    -1,
                    train.id()
                )
            );
        }

        events.sort(
            Comparator.comparingInt(TrainEvent::time)
                .thenComparing(
                    Comparator.comparingInt(
                        TrainEvent::change
                    ).reversed()
                )
                .thenComparing(TrainEvent::trainId)
        );

        int occupied = 0;
        int maximum = 0;

        for (TrainEvent event : events) {
            occupied += event.change();

            if (occupied < 0) {
                throw new GreedyException(
                    "Invalid platform occupancy."
                );
            }

            maximum = Math.max(maximum, occupied);
        }

        return new PlatformResult(
            maximum,
            List.copyOf(events)
        );
    }

    static class AlgorithmService {

        <T> ExecutionResult<T> execute(
            String name,
            GreedyOperation<T> operation
        ) {
            try {
                T result = operation.execute();

                return new ExecutionResult<>(
                    AlgorithmStatus.COMPLETED,
                    result,
                    name + " completed successfully."
                );

            } catch (GreedyException exception) {
                return new ExecutionResult<>(
                    AlgorithmStatus.REJECTED,
                    null,
                    exception.getMessage()
                );

            } catch (RuntimeException exception) {
                return new ExecutionResult<>(
                    AlgorithmStatus.FAILED,
                    null,
                    "Unexpected execution failure: " +
                        exception.getMessage()
                );
            }
        }
    }

    static void runTests() {
        List<Activity> activities = List.of(
            new Activity("A1", 1, 3),
            new Activity("A2", 2, 5),
            new Activity("A3", 4, 7),
            new Activity("A4", 1, 8),
            new Activity("A5", 8, 10),
            new Activity("A6", 9, 11)
        );

        List<Activity> selected = activitySelection(activities);

        assert selected.size() == 3;
        assert selected.get(0).id().equals("A1");
        assert selected.get(1).id().equals("A3");
        assert selected.get(2).id().equals("A5");

        List<Item> items = List.of(
            new Item("I1", 10, 60),
            new Item("I2", 20, 100),
            new Item("I3", 30, 120)
        );

        KnapsackResult knapsack =
            fractionalKnapsack(items, 50);

        assert Math.abs(knapsack.totalValue() - 240) < 1e-9;

        List<Job> jobs = List.of(
            new Job("J1", 2, 100),
            new Job("J2", 1, 19),
            new Job("J3", 2, 27),
            new Job("J4", 1, 25),
            new Job("J5", 3, 15)
        );

        JobResult jobResult = jobSequencing(jobs);
        assert Math.abs(jobResult.totalProfit() - 142) < 1e-9;

        List<Activity> intervals = List.of(
            new Activity("X1", 0, 2),
            new Activity("X2", 2, 4),
            new Activity("X3", 1, 3),
            new Activity("X4", 4, 6)
        );

        assert intervalScheduling(intervals).size() == 3;

        List<Train> trains = List.of(
            new Train("T1", 900, 940),
            new Train("T2", 910, 1200),
            new Train("T3", 950, 1120),
            new Train("T4", 1100, 1130)
        );

        assert minimumPlatforms(trains).minimumPlatforms() == 3;

        assert activitySelection(List.of()).isEmpty();
        assert fractionalKnapsack(List.of(), 0).totalValue() == 0;
        assert jobSequencing(List.of()).totalProfit() == 0;
        assert minimumPlatforms(List.of()).minimumPlatforms() == 0;

        boolean rejected = false;

        try {
            fractionalKnapsack(items, -1);
        } catch (GreedyException exception) {
            rejected = true;
        }

        assert rejected;

        System.out.println("All Java 17 tests passed.");
    }

    public static void main(String[] args) {
        System.out.println("CLASSICAL GREEDY ALGORITHMS");
        System.out.println("===========================");

        AlgorithmService service = new AlgorithmService();

        List<Activity> activities = List.of(
            new Activity("A1", 1, 3),
            new Activity("A2", 2, 5),
            new Activity("A3", 4, 7),
            new Activity("A4", 1, 8),
            new Activity("A5", 8, 10),
            new Activity("A6", 9, 11)
        );

        System.out.println("\n1. ACTIVITY SELECTION");

        var activityResult = service.execute(
            "Activity selection",
            () -> activitySelection(activities)
        );

        System.out.println(activityResult);

        List<Item> items = List.of(
            new Item("I1", 10, 60),
            new Item("I2", 20, 100),
            new Item("I3", 30, 120)
        );

        System.out.println("\n2. FRACTIONAL KNAPSACK");

        var knapsackResult = service.execute(
            "Fractional knapsack",
            () -> fractionalKnapsack(items, 50)
        );

        System.out.println(knapsackResult);

        List<Job> jobs = List.of(
            new Job("J1", 2, 100),
            new Job("J2", 1, 19),
            new Job("J3", 2, 27),
            new Job("J4", 1, 25),
            new Job("J5", 3, 15)
        );

        System.out.println("\n3. JOB SEQUENCING");

        System.out.println(
            service.execute(
                "Job sequencing",
                () -> jobSequencing(jobs)
            )
        );

        List<Activity> intervals = List.of(
            new Activity("X1", 1, 4),
            new Activity("X2", 3, 5),
            new Activity("X3", 5, 7),
            new Activity("X4", 6, 9),
            new Activity("X5", 8, 10)
        );

        System.out.println("\n4. INTERVAL SCHEDULING");

        System.out.println(
            service.execute(
                "Interval scheduling",
                () -> intervalScheduling(intervals)
            )
        );

        List<Train> trains = List.of(
            new Train("T1", 900, 940),
            new Train("T2", 910, 1200),
            new Train("T3", 950, 1120),
            new Train("T4", 1100, 1130),
            new Train("T5", 1500, 1800)
        );

        System.out.println("\n5. MINIMUM PLATFORMS");

        System.out.println(
            service.execute(
                "Minimum platforms",
                () -> minimumPlatforms(trains)
            )
        );

        System.out.println("\n6. VALIDATION");
        runTests();
    }
}
