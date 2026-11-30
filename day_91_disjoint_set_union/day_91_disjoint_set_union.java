import java.util.*;
import java.util.stream.Collectors;

/**
 * Enterprise Connectivity Management System.
 *
 * Demonstrates:
 * - Disjoint Set Union.
 * - Path compression.
 * - Union by rank.
 * - Component-size tracking.
 * - Network partition management.
 * - Immutable connection records.
 * - Service-layer validation.
 * - Transaction-like batch validation.
 * - Connected component reporting.
 */
public class Main {

    enum ConnectionStatus {
        MERGED,
        ALREADY_CONNECTED
    }

    enum NetworkState {
        CONNECTED,
        PARTITIONED,
        EMPTY
    }

    record Connection(int source, int destination) {
        Connection {
            if (source < 0 || destination < 0) {
                throw new IllegalArgumentException(
                    "Node identifiers must be non-negative."
                );
            }
        }
    }

    record ConnectionResult(
        Connection connection,
        ConnectionStatus status,
        int remainingComponents
    ) {}

    record NetworkReport(
        int nodeCount,
        int edgeCount,
        int componentCount,
        int minimumAdditionalConnections,
        NetworkState state,
        List<List<Integer>> groups
    ) {}

    static class NetworkException extends RuntimeException {
        NetworkException(String message) {
            super(message);
        }
    }


    static final class DisjointSet {

        private final Map<Integer, Integer> parent = new HashMap<>();
        private final Map<Integer, Integer> rank = new HashMap<>();
        private final Map<Integer, Integer> size = new HashMap<>();

        private int components;

        DisjointSet(Collection<Integer> nodes) {
            for (int node : nodes) {
                add(node);
            }
        }

        void add(int node) {
            if (node < 0) {
                throw new NetworkException(
                    "Node identifiers must be non-negative."
                );
            }

            if (parent.containsKey(node)) {
                return;
            }

            parent.put(node, node);
            rank.put(node, 0);
            size.put(node, 1);
            components++;
        }

        private void requireNode(int node) {
            if (!parent.containsKey(node)) {
                throw new NetworkException(
                    "Unknown network node: " + node
                );
            }
        }

        int find(int node) {
            requireNode(node);

            int root = node;

            while (parent.get(root) != root) {
                root = parent.get(root);
            }

            // Iterative path compression.
            int current = node;

            while (current != root) {
                int next = parent.get(current);
                parent.put(current, root);
                current = next;
            }

            return root;
        }

        boolean union(int first, int second) {
            int rootA = find(first);
            int rootB = find(second);

            if (rootA == rootB) {
                return false;
            }

            int rankA = rank.get(rootA);
            int rankB = rank.get(rootB);

            if (rankA < rankB) {
                int temporary = rootA;
                rootA = rootB;
                rootB = temporary;
            }

            parent.put(rootB, rootA);

            size.put(
                rootA,
                size.get(rootA) + size.get(rootB)
            );

            if (rankA == rankB) {
                rank.put(rootA, rank.get(rootA) + 1);
            }

            components--;
            return true;
        }

        boolean connected(int first, int second) {
            return find(first) == find(second);
        }

        int componentSize(int node) {
            return size.get(find(node));
        }

        int componentCount() {
            return components;
        }

        List<List<Integer>> groups() {
            Map<Integer, List<Integer>> groups = new HashMap<>();

            for (int node : parent.keySet()) {
                int root = find(node);

                groups.computeIfAbsent(
                    root,
                    ignored -> new ArrayList<>()
                ).add(node);
            }

            return groups.values().stream()
                .map(group -> group.stream()
                    .sorted()
                    .collect(Collectors.toList()))
                .sorted(Comparator.comparingInt(group -> group.get(0)))
                .collect(Collectors.toUnmodifiableList());
        }

        boolean validate() {
            long roots = parent.entrySet().stream()
                .filter(entry -> entry.getKey().equals(entry.getValue()))
                .count();

            if (roots != components) {
                return false;
            }

            for (Map.Entry<Integer, Integer> entry : parent.entrySet()) {
                if (!parent.containsKey(entry.getValue())) {
                    return false;
                }

                if (rank.get(entry.getKey()) < 0 ||
                    size.get(entry.getKey()) < 1) {
                    return false;
                }
            }

            return true;
        }
    }


    interface ConnectivityService {
        ConnectionResult connect(Connection connection);

        boolean isConnected(int first, int second);

        NetworkReport report();
    }


    static final class EnterpriseNetworkService
            implements ConnectivityService {

        private final DisjointSet dsu;
        private final List<Connection> connections = new ArrayList<>();
        private final List<Connection> redundantConnections =
            new ArrayList<>();

        EnterpriseNetworkService(Collection<Integer> nodes) {
            this.dsu = new DisjointSet(nodes);
        }

        @Override
        public ConnectionResult connect(Connection connection) {
            boolean merged = dsu.union(
                connection.source(),
                connection.destination()
            );

            connections.add(connection);

            if (!merged) {
                redundantConnections.add(connection);
            }

            return new ConnectionResult(
                connection,
                merged
                    ? ConnectionStatus.MERGED
                    : ConnectionStatus.ALREADY_CONNECTED,
                dsu.componentCount()
            );
        }

        /*
         * Validates a complete batch before processing it.
         * This prevents predictable invalid endpoints from causing
         * a partially processed batch.
         */
        List<ConnectionResult> connectBatch(
                List<Connection> batch) {

            Objects.requireNonNull(batch, "Batch cannot be null.");

            Set<Integer> knownNodes = new HashSet<>(dsu.groups()
                .stream()
                .flatMap(Collection::stream)
                .toList());

            for (Connection connection : batch) {
                if (!knownNodes.contains(connection.source()) ||
                    !knownNodes.contains(connection.destination())) {
                    throw new NetworkException(
                        "Batch contains an unknown endpoint."
                    );
                }
            }

            return batch.stream()
                .map(this::connect)
                .toList();
        }

        @Override
        public boolean isConnected(int first, int second) {
            return dsu.connected(first, second);
        }

        @Override
        public NetworkReport report() {
            int count = dsu.componentCount();

            NetworkState state;

            if (dsu.groups().isEmpty()) {
                state = NetworkState.EMPTY;
            } else if (count == 1) {
                state = NetworkState.CONNECTED;
            } else {
                state = NetworkState.PARTITIONED;
            }

            return new NetworkReport(
                dsu.groups().stream().mapToInt(List::size).sum(),
                connections.size(),
                count,
                Math.max(0, count - 1),
                state,
                dsu.groups()
            );
        }

        List<Connection> redundantConnections() {
            return List.copyOf(redundantConnections);
        }

        int componentSize(int node) {
            return dsu.componentSize(node);
        }

        boolean validate() {
            return dsu.validate();
        }
    }


    static final class NetworkAnalytics {

        static long totalPossibleConnections(int nodes) {
            if (nodes < 0) {
                throw new IllegalArgumentException(
                    "Node count cannot be negative."
                );
            }

            return (long) nodes * (nodes - 1) / 2;
        }

        static List<Integer> isolatedNodes(
                NetworkReport report) {

            return report.groups().stream()
                .filter(group -> group.size() == 1)
                .map(group -> group.get(0))
                .sorted()
                .toList();
        }
    }


    private static void demonstrate() {

        System.out.println("ENTERPRISE NETWORK CONNECTIVITY");
        System.out.println("================================");

        EnterpriseNetworkService service =
            new EnterpriseNetworkService(
                List.of(101, 102, 103, 104, 105, 106, 107, 108)
            );

        List<Connection> batch = List.of(
            new Connection(101, 102),
            new Connection(102, 103),
            new Connection(104, 105),
            new Connection(106, 107),
            new Connection(101, 103),
            new Connection(107, 108),
            new Connection(103, 105)
        );

        for (ConnectionResult result : service.connectBatch(batch)) {
            System.out.println(
                result.connection() + " => " +
                result.status() +
                " | Components: " +
                result.remainingComponents()
            );
        }

        System.out.println("\nNETWORK REPORT");

        NetworkReport report = service.report();

        System.out.println("Nodes: " + report.nodeCount());
        System.out.println("Connections: " + report.edgeCount());
        System.out.println("Components: " + report.componentCount());
        System.out.println("State: " + report.state());

        System.out.println(
            "Additional connections required: " +
            report.minimumAdditionalConnections()
        );

        System.out.println("Groups: " + report.groups());

        System.out.println(
            "101 connected to 105: " +
            service.isConnected(101, 105)
        );

        System.out.println(
            "101 connected to 108: " +
            service.isConnected(101, 108)
        );

        System.out.println(
            "Component size containing 101: " +
            service.componentSize(101)
        );

        System.out.println(
            "Redundant connections: " +
            service.redundantConnections()
        );

        System.out.println(
            "Isolated nodes: " +
            NetworkAnalytics.isolatedNodes(report)
        );

        System.out.println(
            "Possible edges among eight nodes: " +
            NetworkAnalytics.totalPossibleConnections(8)
        );
    }


    private static void runTests() {

        DisjointSet dsu = new DisjointSet(
            List.of(1, 2, 3, 4, 5)
        );

        assert dsu.componentCount() == 5;
        assert dsu.union(1, 2);
        assert dsu.union(2, 3);
        assert !dsu.union(1, 3);
        assert dsu.connected(1, 3);
        assert !dsu.connected(1, 5);
        assert dsu.componentSize(1) == 3;
        assert dsu.componentCount() == 3;
        assert dsu.validate();

        EnterpriseNetworkService service =
            new EnterpriseNetworkService(List.of(1, 2, 3));

        service.connect(new Connection(1, 2));
        service.connect(new Connection(2, 3));

        assert service.isConnected(1, 3);
        assert service.report().componentCount() == 1;

        boolean exceptionThrown = false;

        try {
            dsu.find(999);
        } catch (NetworkException exception) {
            exceptionThrown = true;
        }

        assert exceptionThrown;

        exceptionThrown = false;

        try {
            service.connectBatch(
                List.of(new Connection(1, 999))
            );
        } catch (NetworkException exception) {
            exceptionThrown = true;
        }

        assert exceptionThrown;
        assert service.report().edgeCount() == 2;

        System.out.println("\nAll Java 17 tests passed.");
    }


    public static void main(String[] args) {
        demonstrate();
        runTests();
    }
}
