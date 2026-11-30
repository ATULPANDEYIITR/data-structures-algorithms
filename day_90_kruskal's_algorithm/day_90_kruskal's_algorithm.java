import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.Objects;
import java.util.Optional;
import java.util.stream.Collectors;

public class KruskalEnterprise {

    enum NetworkStatus {
        CONNECTED,
        DISCONNECTED
    }

    enum EdgeDecision {
        ACCEPTED,
        REJECTED_CYCLE
    }

    record Edge(
        int id,
        int source,
        int destination,
        double weight
    ) {
        Edge {
            if (id < 0 || source < 0 || destination < 0) {
                throw new IllegalArgumentException(
                    "Identifiers must be nonnegative."
                );
            }

            if (source == destination) {
                throw new IllegalArgumentException(
                    "Self-loops are not permitted."
                );
            }

            if (!Double.isFinite(weight)) {
                throw new IllegalArgumentException(
                    "Weight must be finite."
                );
            }
        }
    }

    record Decision(Edge edge, EdgeDecision decision) {}

    record MSTResult(
        List<Edge> selectedEdges,
        List<Decision> decisions,
        double totalWeight,
        int components,
        int vertices,
        NetworkStatus status
    ) {
        MSTResult {
            selectedEdges = List.copyOf(selectedEdges);
            decisions = List.copyOf(decisions);
            Objects.requireNonNull(status);
        }
    }

    static class GraphValidationException extends RuntimeException {
        GraphValidationException(String message) {
            super(message);
        }
    }

    static class DisjointSet {
        private final int[] parent;
        private final int[] rank;
        private int components;

        DisjointSet(int size) {
            if (size < 0) {
                throw new GraphValidationException(
                    "Negative vertex count."
                );
            }

            parent = new int[size];
            rank = new int[size];
            components = size;

            for (int i = 0; i < size; i++) {
                parent[i] = i;
            }
        }

        int find(int vertex) {
            validateVertex(vertex);

            if (parent[vertex] != vertex) {
                parent[vertex] = find(parent[vertex]);
            }

            return parent[vertex];
        }

        boolean union(int first, int second) {
            int rootFirst = find(first);
            int rootSecond = find(second);

            if (rootFirst == rootSecond) {
                return false;
            }

            if (rank[rootFirst] < rank[rootSecond]) {
                int temporary = rootFirst;
                rootFirst = rootSecond;
                rootSecond = temporary;
            }

            parent[rootSecond] = rootFirst;

            if (rank[rootFirst] == rank[rootSecond]) {
                rank[rootFirst]++;
            }

            components--;
            return true;
        }

        int getComponents() {
            return components;
        }

        private void validateVertex(int vertex) {
            if (vertex < 0 || vertex >= parent.length) {
                throw new GraphValidationException(
                    "Invalid vertex: " + vertex
                );
            }
        }
    }

    static class WeightedGraph {
        private final int vertexCount;
        private final List<Edge> edges = new ArrayList<>();
        private int nextEdgeId = 1;

        WeightedGraph(int vertexCount) {
            if (vertexCount < 0) {
                throw new GraphValidationException(
                    "Vertex count cannot be negative."
                );
            }

            this.vertexCount = vertexCount;
        }

        synchronized Edge addEdge(
            int source,
            int destination,
            double weight
        ) {
            validateVertex(source);
            validateVertex(destination);

            if (source == destination) {
                throw new GraphValidationException(
                    "Self-loops are not supported."
                );
            }

            if (!Double.isFinite(weight)) {
                throw new GraphValidationException(
                    "Weight must be finite."
                );
            }

            Edge edge = new Edge(
                nextEdgeId++,
                source,
                destination,
                weight
            );

            edges.add(edge);
            return edge;
        }

        synchronized List<Edge> snapshot() {
            return List.copyOf(edges);
        }

        int vertexCount() {
            return vertexCount;
        }

        private void validateVertex(int vertex) {
            if (vertex < 0 || vertex >= vertexCount) {
                throw new GraphValidationException(
                    "Vertex outside graph: " + vertex
                );
            }
        }
    }

    interface SpanningTreePolicy {
        boolean accepts(int vertices, int components);
    }

    static class ConnectedNetworkPolicy
        implements SpanningTreePolicy {

        @Override
        public boolean accepts(int vertices, int components) {
            return vertices <= 1 || components == 1;
        }
    }

    static class NetworkPlanningService {
        private final SpanningTreePolicy policy;

        NetworkPlanningService(SpanningTreePolicy policy) {
            this.policy = Objects.requireNonNull(policy);
        }

        MSTResult construct(WeightedGraph graph) {
            Objects.requireNonNull(graph);

            List<Edge> sortedEdges = graph.snapshot()
                .stream()
                .sorted(
                    Comparator.comparingDouble(Edge::weight)
                        .thenComparingInt(Edge::source)
                        .thenComparingInt(Edge::destination)
                        .thenComparingInt(Edge::id)
                )
                .collect(Collectors.toCollection(ArrayList::new));

            DisjointSet dsu = new DisjointSet(graph.vertexCount());

            List<Edge> selected = new ArrayList<>();
            List<Decision> decisions = new ArrayList<>();

            double totalWeight = 0.0;

            for (Edge edge : sortedEdges) {
                if (dsu.union(edge.source(), edge.destination())) {
                    selected.add(edge);
                    decisions.add(
                        new Decision(edge, EdgeDecision.ACCEPTED)
                    );

                    totalWeight += edge.weight();

                    if (selected.size() == graph.vertexCount() - 1) {
                        break;
                    }
                } else {
                    decisions.add(
                        new Decision(
                            edge,
                            EdgeDecision.REJECTED_CYCLE
                        )
                    );
                }
            }

            int components = dsu.getComponents();

            boolean eligible = policy.accepts(
                graph.vertexCount(),
                components
            );

            NetworkStatus status = eligible
                ? NetworkStatus.CONNECTED
                : NetworkStatus.DISCONNECTED;

            return new MSTResult(
                selected,
                decisions,
                totalWeight,
                components,
                graph.vertexCount(),
                status
            );
        }
    }

    static class ResultValidator {

        static boolean validate(MSTResult result) {
            DisjointSet verifier = new DisjointSet(result.vertices());

            double weight = 0.0;

            for (Edge edge : result.selectedEdges()) {
                if (!verifier.union(
                    edge.source(),
                    edge.destination()
                )) {
                    return false;
                }

                weight += edge.weight();
            }

            return verifier.getComponents() == result.components()
                && result.selectedEdges().size()
                    == result.vertices() - result.components()
                && Math.abs(weight - result.totalWeight()) < 1e-9;
        }
    }

    static void printResult(String title, MSTResult result) {
        System.out.println("\n" + title);
        System.out.println("-".repeat(55));

        for (Edge edge : result.selectedEdges()) {
            System.out.printf(
                "Edge %d: %d -- %d | Weight: %.2f%n",
                edge.id(),
                edge.source(),
                edge.destination(),
                edge.weight()
            );
        }

        System.out.println("-".repeat(55));

        System.out.println("Total weight: " + result.totalWeight());
        System.out.println("Components: " + result.components());
        System.out.println("Status: " + result.status());

        System.out.println("\nEDGE DECISION AUDIT");

        for (Decision decision : result.decisions()) {
            System.out.printf(
                "%d: %s%n",
                decision.edge().id(),
                decision.decision()
            );
        }

        if (!ResultValidator.validate(result)) {
            throw new IllegalStateException(
                "MST integrity validation failed."
            );
        }
    }

    static WeightedGraph createEnterpriseNetwork() {
        WeightedGraph graph = new WeightedGraph(6);

        graph.addEdge(0, 1, 4);
        graph.addEdge(0, 2, 4);
        graph.addEdge(1, 2, 2);
        graph.addEdge(1, 3, 5);
        graph.addEdge(2, 3, 8);
        graph.addEdge(2, 4, 10);
        graph.addEdge(3, 4, 2);
        graph.addEdge(3, 5, 6);
        graph.addEdge(4, 5, 3);

        return graph;
    }

    static void testConnectedNetwork() {
        WeightedGraph graph = createEnterpriseNetwork();

        NetworkPlanningService service =
            new NetworkPlanningService(
                new ConnectedNetworkPolicy()
            );

        MSTResult result = service.construct(graph);

        printResult("ENTERPRISE NETWORK", result);

        if (result.totalWeight() != 15 ||
            result.selectedEdges().size() != 5 ||
            result.status() != NetworkStatus.CONNECTED) {
            throw new IllegalStateException(
                "Connected network test failed."
            );
        }
    }

    static void testDisconnectedNetwork() {
        WeightedGraph graph = new WeightedGraph(5);

        graph.addEdge(0, 1, 3);
        graph.addEdge(1, 2, 2);
        graph.addEdge(3, 4, 5);

        NetworkPlanningService service =
            new NetworkPlanningService(
                new ConnectedNetworkPolicy()
            );

        MSTResult result = service.construct(graph);

        printResult("DISCONNECTED NETWORK", result);

        if (result.components() != 2 ||
            result.totalWeight() != 10 ||
            result.status() != NetworkStatus.DISCONNECTED) {
            throw new IllegalStateException(
                "Disconnected network test failed."
            );
        }
    }

    static void testNegativeWeights() {
        WeightedGraph graph = new WeightedGraph(3);

        graph.addEdge(0, 1, -5);
        graph.addEdge(1, 2, -2);
        graph.addEdge(0, 2, 4);

        MSTResult result =
            new NetworkPlanningService(
                new ConnectedNetworkPolicy()
            ).construct(graph);

        if (result.totalWeight() != -7) {
            throw new IllegalStateException(
                "Negative-weight test failed."
            );
        }
    }

    static void testEmptyGraph() {
        WeightedGraph graph = new WeightedGraph(0);

        MSTResult result =
            new NetworkPlanningService(
                new ConnectedNetworkPolicy()
            ).construct(graph);

        if (!result.selectedEdges().isEmpty() ||
            result.components() != 0) {
            throw new IllegalStateException(
                "Empty graph test failed."
            );
        }
    }

    static void testInvalidInput() {
        WeightedGraph graph = new WeightedGraph(3);

        try {
            graph.addEdge(0, 3, 5);
            throw new IllegalStateException(
                "Invalid vertex was accepted."
            );
        } catch (GraphValidationException expected) {
            System.out.println(
                "\nExpected validation: " + expected.getMessage()
            );
        }

        try {
            graph.addEdge(0, 1, Double.NaN);
            throw new IllegalStateException(
                "Invalid weight was accepted."
            );
        } catch (GraphValidationException expected) {
            System.out.println(
                "Expected validation: " + expected.getMessage()
            );
        }
    }

    public static void main(String[] args) {
        try {
            System.out.println(
                "KRUSKAL'S ALGORITHM - ENTERPRISE IMPLEMENTATION"
            );

            testConnectedNetwork();
            testDisconnectedNetwork();
            testNegativeWeights();
            testEmptyGraph();
            testInvalidInput();

            System.out.println("\nALL JAVA 17 TESTS PASSED.");
        } catch (Exception exception) {
            System.err.println(
                "Application failure: " + exception.getMessage()
            );
            System.exit(1);
        }
    }
}
