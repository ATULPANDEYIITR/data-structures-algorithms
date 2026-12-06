import java.util.*;
import java.util.stream.Collectors;

/**
 * Advanced Greedy Algorithms
 *
 * Enterprise resource planning and scheduling engine.
 *
 * Java version: 17
 * Dependencies: Java standard library only.
 */

public class GreedyOptimization {

    static class ValidationException extends RuntimeException {
        ValidationException(String message) {
            super(message);
        }
    }

    static class OptimizationException extends RuntimeException {
        OptimizationException(String message) {
            super(message);
        }
    }

    enum AllocationStatus {
        ACCEPTED,
        PARTIALLY_ACCEPTED,
        REJECTED
    }

    enum JobStatus {
        SCHEDULED,
        UNSCHEDULED
    }

    record Interval(int start, int end) {
        Interval {
            if (start > end) {
                throw new ValidationException("Invalid interval.");
            }
        }
    }

    record Resource(
        String id,
        double capacity,
        double value,
        int priority
    ) {
        Resource {
            if (id == null || id.isBlank()) {
                throw new ValidationException("Resource ID required.");
            }

            if (
                !Double.isFinite(capacity) ||
                !Double.isFinite(value) ||
                capacity <= 0 ||
                value < 0 ||
                priority < 0
            ) {
                throw new ValidationException("Invalid resource.");
            }
        }

        double density() {
            return value / capacity;
        }
    }

    record Job(
        String id,
        int deadline,
        long profit,
        String department
    ) {
        Job {
            if (
                id == null ||
                id.isBlank() ||
                department == null ||
                department.isBlank() ||
                deadline < 1 ||
                profit < 0
            ) {
                throw new ValidationException("Invalid job.");
            }
        }
    }

    record Allocation(
        String resourceId,
        double amount,
        double allocatedValue,
        AllocationStatus status
    ) {}

    record AllocationReport(
        List<Allocation> allocations,
        double usedCapacity,
        double totalValue
    ) {
        AllocationReport {
            allocations = List.copyOf(allocations);
        }
    }

    record ScheduledJob(int slot, Job job, JobStatus status) {}

    record SchedulingReport(
        List<ScheduledJob> jobs,
        long totalProfit
    ) {
        SchedulingReport {
            jobs = List.copyOf(jobs);
        }
    }

    interface GreedyPolicy<T> {
        Comparator<T> comparator();
    }

    static class ResourceValuePolicy implements GreedyPolicy<Resource> {
        @Override
        public Comparator<Resource> comparator() {
            return Comparator
                .comparingDouble(Resource::density)
                .reversed()
                .thenComparing(Resource::id);
        }
    }

    static class IntervalService {

        public List<Interval> merge(List<Interval> intervals) {
            List<Interval> ordered = new ArrayList<>(intervals);

            ordered.sort(
                Comparator.comparingInt(Interval::start)
                    .thenComparingInt(Interval::end)
            );

            List<Interval> result = new ArrayList<>();

            for (Interval current : ordered) {
                if (result.isEmpty()) {
                    result.add(current);
                    continue;
                }

                Interval previous = result.get(result.size() - 1);

                if (current.start() <= previous.end()) {
                    result.set(
                        result.size() - 1,
                        new Interval(
                            previous.start(),
                            Math.max(previous.end(), current.end())
                        )
                    );
                } else {
                    result.add(current);
                }
            }

            return List.copyOf(result);
        }

        public List<Interval> selectActivities(List<Interval> intervals) {
            List<Interval> ordered = new ArrayList<>(intervals);

            ordered.sort(
                Comparator.comparingInt(Interval::end)
                    .thenComparingInt(Interval::start)
            );

            List<Interval> selected = new ArrayList<>();
            int lastEnd = Integer.MIN_VALUE;

            for (Interval interval : ordered) {
                if (interval.start() >= lastEnd) {
                    selected.add(interval);
                    lastEnd = interval.end();
                }
            }

            return List.copyOf(selected);
        }
    }

    static class ResourceAllocationService {

        private final GreedyPolicy<Resource> policy;

        ResourceAllocationService(GreedyPolicy<Resource> policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        public AllocationReport allocate(
            List<Resource> resources,
            double capacity
        ) {
            if (!Double.isFinite(capacity) || capacity < 0) {
                throw new ValidationException("Invalid total capacity.");
            }

            Set<String> ids = new HashSet<>();

            for (Resource resource : resources) {
                if (!ids.add(resource.id())) {
                    throw new ValidationException("Duplicate resource ID.");
                }
            }

            List<Resource> ordered = resources.stream()
                .sorted(policy.comparator())
                .toList();

            double remaining = capacity;
            double totalValue = 0;

            List<Allocation> allocations = new ArrayList<>();

            for (Resource resource : ordered) {
                if (remaining <= 0) break;

                double amount = Math.min(
                    resource.capacity(),
                    remaining
                );

                double value = amount * resource.density();

                AllocationStatus status =
                    amount == resource.capacity()
                        ? AllocationStatus.ACCEPTED
                        : AllocationStatus.PARTIALLY_ACCEPTED;

                allocations.add(
                    new Allocation(
                        resource.id(),
                        amount,
                        value,
                        status
                    )
                );

                remaining -= amount;
                totalValue += value;
            }

            for (Resource resource : resources) {
                boolean allocated = allocations.stream()
                    .anyMatch(a -> a.resourceId().equals(resource.id()));

                if (!allocated) {
                    allocations.add(
                        new Allocation(
                            resource.id(),
                            0,
                            0,
                            AllocationStatus.REJECTED
                        )
                    );
                }
            }

            return new AllocationReport(
                allocations,
                capacity - remaining,
                totalValue
            );
        }
    }

    static class JobSchedulingService {

        public SchedulingReport schedule(List<Job> jobs) {
            Set<String> identifiers = new HashSet<>();

            for (Job job : jobs) {
                if (!identifiers.add(job.id())) {
                    throw new ValidationException("Duplicate job ID.");
                }
            }

            if (jobs.isEmpty()) {
                return new SchedulingReport(List.of(), 0);
            }

            int maxDeadline = Math.min(
                jobs.size(),
                jobs.stream().mapToInt(Job::deadline).max().orElse(0)
            );

            int[] parent = new int[maxDeadline + 1];

            for (int i = 0; i < parent.length; i++) {
                parent[i] = i;
            }

            List<Job> ordered = jobs.stream()
                .sorted(
                    Comparator.comparingLong(Job::profit)
                        .reversed()
                        .thenComparingInt(Job::deadline)
                        .thenComparing(Job::id)
                )
                .toList();

            Job[] slots = new Job[maxDeadline];

            for (Job job : ordered) {
                int slot = find(
                    parent,
                    Math.min(job.deadline(), maxDeadline)
                );

                if (slot > 0) {
                    slots[slot - 1] = job;
                    parent[slot] = find(parent, slot - 1);
                }
            }

            List<ScheduledJob> result = new ArrayList<>();
            long totalProfit = 0;

            for (int i = 0; i < slots.length; i++) {
                Job job = slots[i];

                if (job == null) {
                    continue;
                }

                result.add(
                    new ScheduledJob(
                        i + 1,
                        job,
                        JobStatus.SCHEDULED
                    )
                );

                totalProfit = Math.addExact(totalProfit, job.profit());
            }

            Set<String> scheduledIds = result.stream()
                .map(item -> item.job().id())
                .collect(Collectors.toSet());

            for (Job job : jobs) {
                if (!scheduledIds.contains(job.id())) {
                    result.add(
                        new ScheduledJob(
                            -1,
                            job,
                            JobStatus.UNSCHEDULED
                        )
                    );
                }
            }

            return new SchedulingReport(result, totalProfit);
        }

        private int find(int[] parent, int slot) {
            if (parent[slot] != slot) {
                parent[slot] = find(parent, parent[slot]);
            }

            return parent[slot];
        }
    }

    static class HuffmanService {

        private static class Node {
            final Character character;
            final long frequency;
            final Node left;
            final Node right;
            final long sequence;

            Node(
                Character character,
                long frequency,
                Node left,
                Node right,
                long sequence
            ) {
                this.character = character;
                this.frequency = frequency;
                this.left = left;
                this.right = right;
                this.sequence = sequence;
            }

            boolean isLeaf() {
                return character != null;
            }
        }

        private final Map<Character, String> codes = new LinkedHashMap<>();
        private Node root;
        private long sequence;

        public Map<Character, String> build(String text) {
            if (text == null || text.isEmpty()) {
                throw new ValidationException("Non-empty input required.");
            }

            Map<Character, Long> frequencies = new TreeMap<>();

            for (char character : text.toCharArray()) {
                frequencies.merge(character, 1L, Long::sum);
            }

            PriorityQueue<Node> queue = new PriorityQueue<>(
                Comparator.comparingLong((Node node) -> node.frequency)
                    .thenComparingLong(node -> node.sequence)
            );

            sequence = 0;

            frequencies.forEach((character, frequency) ->
                queue.add(new Node(
                    character,
                    frequency,
                    null,
                    null,
                    sequence++
                ))
            );

            while (queue.size() > 1) {
                Node left = queue.remove();
                Node right = queue.remove();

                queue.add(
                    new Node(
                        null,
                        Math.addExact(left.frequency, right.frequency),
                        left,
                        right,
                        sequence++
                    )
                );
            }

            root = queue.remove();
            codes.clear();
            buildCodes(root, "");

            return Map.copyOf(codes);
        }

        private void buildCodes(Node node, String prefix) {
            if (node.isLeaf()) {
                codes.put(
                    node.character,
                    prefix.isEmpty() ? "0" : prefix
                );
                return;
            }

            buildCodes(node.left, prefix + "0");
            buildCodes(node.right, prefix + "1");
        }

        public String encode(String text) {
            if (root == null) {
                throw new OptimizationException("Tree not initialized.");
            }

            StringBuilder result = new StringBuilder();

            for (char character : text.toCharArray()) {
                String code = codes.get(character);

                if (code == null) {
                    throw new ValidationException("Unknown character.");
                }

                result.append(code);
            }

            return result.toString();
        }

        public String decode(String bits) {
            if (root == null) {
                throw new OptimizationException("Tree not initialized.");
            }

            if (!bits.matches("[01]*")) {
                throw new ValidationException("Invalid binary sequence.");
            }

            if (root.isLeaf()) {
                if (bits.contains("1")) {
                    throw new ValidationException("Invalid single-character code.");
                }

                return String.valueOf(root.character).repeat(bits.length());
            }

            StringBuilder result = new StringBuilder();
            Node current = root;

            for (char bit : bits.toCharArray()) {
                current = bit == '0' ? current.left : current.right;

                if (current == null) {
                    throw new ValidationException("Invalid Huffman path.");
                }

                if (current.isLeaf()) {
                    result.append(current.character);
                    current = root;
                }
            }

            if (current != root) {
                throw new ValidationException("Incomplete encoded sequence.");
            }

            return result.toString();
        }
    }

    static class EnterpriseOptimizationService {

        private final IntervalService intervals = new IntervalService();

        private final ResourceAllocationService allocation =
            new ResourceAllocationService(new ResourceValuePolicy());

        private final JobSchedulingService scheduling =
            new JobSchedulingService();

        private final HuffmanService compression = new HuffmanService();

        public void execute() {
            List<Interval> reservations = List.of(
                new Interval(1, 4),
                new Interval(2, 6),
                new Interval(8, 10),
                new Interval(10, 12)
            );

            System.out.println("Merged reservations:");
            intervals.merge(reservations).forEach(System.out::println);

            System.out.println("\nCompatible activities:");
            intervals.selectActivities(reservations)
                .forEach(System.out::println);

            List<Resource> resources = List.of(
                new Resource("COMPUTE", 20, 160, 1),
                new Resource("MEMORY", 30, 180, 2),
                new Resource("NETWORK", 10, 100, 1),
                new Resource("STORAGE", 40, 120, 3)
            );

            AllocationReport allocationReport =
                allocation.allocate(resources, 50);

            System.out.println("\nResource allocation:");

            allocationReport.allocations().forEach(System.out::println);

            System.out.println(
                "Total value: " + allocationReport.totalValue()
            );

            List<Job> jobs = List.of(
                new Job("DATABASE", 2, 100, "PLATFORM"),
                new Job("SECURITY", 1, 80, "SECURITY"),
                new Job("BACKUP", 3, 60, "INFRASTRUCTURE"),
                new Job("MONITORING", 2, 50, "OPERATIONS"),
                new Job("AUDIT", 4, 90, "COMPLIANCE")
            );

            SchedulingReport schedulingReport =
                scheduling.schedule(jobs);

            System.out.println("\nScheduled jobs:");

            schedulingReport.jobs().forEach(System.out::println);

            System.out.println(
                "Scheduling profit: " + schedulingReport.totalProfit()
            );

            String text = "GREEDY OPTIMIZATION";

            Map<Character, String> codes = compression.build(text);
            String encoded = compression.encode(text);
            String decoded = compression.decode(encoded);

            System.out.println("\nHuffman codes: " + codes);
            System.out.println("Encoded bits: " + encoded.length());
            System.out.println("Decoded: " + decoded);
        }
    }

    private static void runTests() {
        HuffmanService huffman = new HuffmanService();

        huffman.build("AAAAABBBBCCCDDE");

        String original = "AAAAABBBBCCCDDE";

        if (!original.equals(huffman.decode(huffman.encode(original)))) {
            throw new OptimizationException("Huffman test failed.");
        }

        IntervalService intervalService = new IntervalService();

        if (
            intervalService.merge(List.of(
                new Interval(1, 4),
                new Interval(2, 6),
                new Interval(8, 10)
            )).size() != 2
        ) {
            throw new OptimizationException("Interval test failed.");
        }

        if (
            intervalService.selectActivities(List.of(
                new Interval(1, 3),
                new Interval(2, 5),
                new Interval(4, 7),
                new Interval(6, 9)
            )).size() != 3
        ) {
            throw new OptimizationException("Activity test failed.");
        }

        ResourceAllocationService allocator =
            new ResourceAllocationService(new ResourceValuePolicy());

        AllocationReport allocation = allocator.allocate(
            List.of(
                new Resource("CPU", 10, 60, 1),
                new Resource("RAM", 20, 100, 2),
                new Resource("DISK", 30, 120, 3)
            ),
            50
        );

        if (Math.abs(allocation.totalValue() - 240) > 1e-9) {
            throw new OptimizationException("Allocation test failed.");
        }

        JobSchedulingService scheduler = new JobSchedulingService();

        SchedulingReport report = scheduler.schedule(
            List.of(
                new Job("J1", 2, 100, "A"),
                new Job("J2", 1, 19, "B"),
                new Job("J3", 2, 27, "C"),
                new Job("J4", 1, 25, "D"),
                new Job("J5", 3, 15, "E")
            )
        );

        if (report.totalProfit() != 142) {
            throw new OptimizationException("Scheduling test failed.");
        }

        System.out.println("All Java 17 tests passed.");
    }

    public static void main(String[] args) {
        try {
            runTests();

            EnterpriseOptimizationService service =
                new EnterpriseOptimizationService();

            service.execute();

        } catch (ValidationException | OptimizationException error) {
            System.err.println("Execution failed: " + error.getMessage());
            System.exit(1);
        }
    }
}
