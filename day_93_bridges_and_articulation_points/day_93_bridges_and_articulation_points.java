import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.Deque;
import java.util.HashSet;
import java.util.List;
import java.util.Objects;
import java.util.Set;

/*
 * Bridges and Articulation Points
 *
 * Java 17 enterprise-oriented graph connectivity analysis.
 *
 * Implements iterative Tarjan low-link DFS.
 *
 * Time complexity: O(V + E)
 * Space complexity: O(V + E)
 */

public class GraphConnectivityAnalyzer {

    public record Edge(int id, int u, int v) {
        public Edge {
            if (id < 0 || u < 0 || v < 0) {
                throw new IllegalArgumentException(
                    "Edge identifiers and vertices must be non-negative."
                );
            }
        }

        public int normalizedU() {
            return Math.min(u, v);
        }

        public int normalizedV() {
            return Math.max(u, v);
        }
    }

    private record AdjacentEdge(int vertex, int edgeId) {}

    public record Bridge(int edgeId, int u, int v) {}

    public record AnalysisResult(
        List<Integer> discovery,
        List<Integer> low,
        List<Integer> parent,
        List<Bridge> bridges,
        List<Integer> articulationPoints,
        int connectedComponents
    ) {
        public AnalysisResult {
            discovery = List.copyOf(discovery);
            low = List.copyOf(low);
            parent = List.copyOf(parent);
            bridges = List.copyOf(bridges);
            articulationPoints = List.copyOf(articulationPoints);
        }
    }

    public static final class GraphValidationException
            extends RuntimeException {

        public GraphValidationException(String message) {
            super(message);
        }
    }

    public static final class UndirectedGraph {

        private final int vertexCount;

        private final List<Edge> edges = new ArrayList<>();

        private final List<List<AdjacentEdge>> adjacency =
            new ArrayList<>();

        public UndirectedGraph(int vertexCount) {
            if (vertexCount < 0) {
                throw new GraphValidationException(
                    "Vertex count cannot be negative."
                );
            }

            this.vertexCount = vertexCount;

            for (int i = 0; i < vertexCount; i++) {
                adjacency.add(new ArrayList<>());
            }
        }

        private void validateVertex(int vertex) {
            if (vertex < 0 || vertex >= vertexCount) {
                throw new GraphValidationException(
                    "Invalid vertex: " + vertex
                );
            }
        }

        public synchronized int addEdge(int u, int v) {
            validateVertex(u);
            validateVertex(v);

            int id = edges.size();

            Edge edge = new Edge(id, u, v);

            edges.add(edge);

            adjacency.get(u).add(
                new AdjacentEdge(v, id)
            );

            adjacency.get(v).add(
                new AdjacentEdge(u, id)
            );

            return id;
        }

        public synchronized AnalysisResult analyze() {

            int[] discovery = new int[vertexCount];
            int[] low = new int[vertexCount];
            int[] parent = new int[vertexCount];
            int[] parentEdge = new int[vertexCount];
            int[] childCount = new int[vertexCount];
            int[] nextNeighbor = new int[vertexCount];

            boolean[] articulation = new boolean[vertexCount];

            java.util.Arrays.fill(discovery, -1);
            java.util.Arrays.fill(low, -1);
            java.util.Arrays.fill(parent, -1);
            java.util.Arrays.fill(parentEdge, -1);

            List<Bridge> bridges = new ArrayList<>();

            int timer = 0;
            int components = 0;

            // Each vertex is pushed once into the DFS stack.
            Deque<Integer> stack = new ArrayDeque<>();

            for (int root = 0; root < vertexCount; root++) {

                if (discovery[root] != -1) {
                    continue;
                }

                components++;

                discovery[root] = timer;
                low[root] = timer;
                timer++;

                stack.push(root);

                while (!stack.isEmpty()) {

                    int u = stack.peek();

                    List<AdjacentEdge> neighbors =
                        adjacency.get(u);

                    if (nextNeighbor[u] < neighbors.size()) {

                        AdjacentEdge item =
                            neighbors.get(nextNeighbor[u]);

                        nextNeighbor[u]++;

                        int v = item.vertex();
                        int edgeId = item.edgeId();

                        // Parallel edges require edge-level parent tracking.
                        if (edgeId == parentEdge[u]) {
                            continue;
                        }

                        if (discovery[v] == -1) {

                            parent[v] = u;
                            parentEdge[v] = edgeId;
                            childCount[u]++;

                            discovery[v] = timer;
                            low[v] = timer;
                            timer++;

                            stack.push(v);

                        } else {

                            low[u] = Math.min(
                                low[u],
                                discovery[v]
                            );
                        }

                    } else {

                        // Post-order processing after all children finish.
                        stack.pop();

                        int p = parent[u];

                        if (p != -1) {

                            low[p] = Math.min(
                                low[p],
                                low[u]
                            );

                            if (low[u] > discovery[p]) {

                                Edge edge = edges.get(parentEdge[u]);

                                bridges.add(
                                    new Bridge(
                                        edge.id(),
                                        edge.normalizedU(),
                                        edge.normalizedV()
                                    )
                                );
                            }

                            if (
                                parent[p] != -1 &&
                                low[u] >= discovery[p]
                            ) {
                                articulation[p] = true;
                            }

                        } else if (childCount[u] > 1) {

                            articulation[u] = true;
                        }
                    }
                }
            }

            bridges.sort(
                Comparator
                    .comparingInt(Bridge::u)
                    .thenComparingInt(Bridge::v)
                    .thenComparingInt(Bridge::edgeId)
            );

            List<Integer> articulationPoints =
                new ArrayList<>();

            for (int i = 0; i < vertexCount; i++) {
                if (articulation[i]) {
                    articulationPoints.add(i);
                }
            }

            return new AnalysisResult(
                toImmutableList(discovery),
                toImmutableList(low),
                toImmutableList(parent),
                bridges,
                articulationPoints,
                components
            );
        }

        private List<Integer> toImmutableList(int[] values) {
            List<Integer> result = new ArrayList<>(values.length);

            for (int value : values) {
                result.add(value);
            }

            return List.copyOf(result);
        }

        public boolean isTwoEdgeConnected() {
            if (vertexCount == 0) {
                return false;
            }

            AnalysisResult result = analyze();

            return (
                result.connectedComponents() == 1 &&
                result.bridges().isEmpty()
            );
        }

        public boolean isBiconnected() {
            if (vertexCount < 2) {
                return false;
            }

            AnalysisResult result = analyze();

            return (
                result.connectedComponents() == 1 &&
                result.articulationPoints().isEmpty()
            );
        }
    }

    /*
     * Enterprise service layer.
     *
     * Consumers receive immutable analysis results rather than
     * directly manipulating internal graph structures.
     */
    public static final class GraphAnalysisService {

        public AnalysisResult analyze(UndirectedGraph graph) {
            Objects.requireNonNull(
                graph,
                "Graph must not be null."
            );

            return graph.analyze();
        }

        public void printReport(AnalysisResult result) {

            System.out.println("\nDISCOVERY TIMES");
            System.out.println(result.discovery());

            System.out.println("\nLOW-LINK VALUES");
            System.out.println(result.low());

            System.out.println("\nPARENT VERTICES");
            System.out.println(result.parent());

            System.out.println("\nBRIDGES");

            if (result.bridges().isEmpty()) {
                System.out.println("None");
            }

            result.bridges().forEach(
                bridge -> System.out.printf(
                    "Edge %d: %d -- %d%n",
                    bridge.edgeId(),
                    bridge.u(),
                    bridge.v()
                )
            );

            System.out.println("\nARTICULATION POINTS");
            System.out.println(
                result.articulationPoints()
            );

            System.out.println("\nCONNECTED COMPONENTS");
            System.out.println(
                result.connectedComponents()
            );
        }
    }

    private static void testParallelEdges() {

        UndirectedGraph graph = new UndirectedGraph(3);

        graph.addEdge(0, 1);
        graph.addEdge(0, 1);
        graph.addEdge(1, 2);

        AnalysisResult result = graph.analyze();

        if (result.bridges().size() != 1) {
            throw new AssertionError(
                "Parallel-edge bridge test failed."
            );
        }

        if (
            !result.articulationPoints()
                .equals(List.of(1))
        ) {
            throw new AssertionError(
                "Parallel-edge articulation test failed."
            );
        }
    }

    private static void testDisconnectedGraph() {

        UndirectedGraph graph = new UndirectedGraph(7);

        graph.addEdge(0, 1);
        graph.addEdge(1, 2);

        graph.addEdge(3, 4);
        graph.addEdge(4, 5);
        graph.addEdge(5, 3);

        AnalysisResult result = graph.analyze();

        if (result.connectedComponents() != 3) {
            throw new AssertionError(
                "Disconnected component test failed."
            );
        }

        if (result.bridges().size() != 2) {
            throw new AssertionError(
                "Disconnected bridge test failed."
            );
        }

        if (
            !result.articulationPoints()
                .equals(List.of(1))
        ) {
            throw new AssertionError(
                "Disconnected articulation test failed."
            );
        }
    }

    private static void testPathGraph() {

        UndirectedGraph graph = new UndirectedGraph(4);

        graph.addEdge(0, 1);
        graph.addEdge(1, 2);
        graph.addEdge(2, 3);

        AnalysisResult result = graph.analyze();

        if (result.bridges().size() != 3) {
            throw new AssertionError(
                "Path bridge test failed."
            );
        }

        if (
            !result.articulationPoints()
                .equals(List.of(1, 2))
        ) {
            throw new AssertionError(
                "Path articulation test failed."
            );
        }
    }

    private static void testSelfLoop() {

        UndirectedGraph graph = new UndirectedGraph(1);

        graph.addEdge(0, 0);

        AnalysisResult result = graph.analyze();

        if (
            !result.bridges().isEmpty() ||
            !result.articulationPoints().isEmpty()
        ) {
            throw new AssertionError(
                "Self-loop test failed."
            );
        }
    }

    private static void testEmptyGraph() {

        UndirectedGraph graph = new UndirectedGraph(0);

        AnalysisResult result = graph.analyze();

        if (result.connectedComponents() != 0) {
            throw new AssertionError(
                "Empty graph test failed."
            );
        }
    }

    private static void testValidation() {

        try {
            new UndirectedGraph(-1);

            throw new AssertionError(
                "Negative vertex count was accepted."
            );

        } catch (GraphValidationException expected) {
            System.out.println(
                "Negative vertex count rejected."
            );
        }

        try {
            UndirectedGraph graph = new UndirectedGraph(2);

            graph.addEdge(0, 2);

            throw new AssertionError(
                "Invalid vertex was accepted."
            );

        } catch (GraphValidationException expected) {
            System.out.println(
                "Invalid vertex rejected."
            );
        }
    }

    public static void main(String[] args) {

        System.out.println(
            "BRIDGES AND ARTICULATION POINTS"
        );

        System.out.println(
            "ENTERPRISE GRAPH CONNECTIVITY ANALYSIS"
        );

        UndirectedGraph graph = new UndirectedGraph(6);

        int[][] inputEdges = {
            {0, 1},
            {1, 2},
            {1, 3},
            {2, 3},
            {2, 4},
            {3, 4},
            {4, 5}
        };

        for (int[] edge : inputEdges) {
            graph.addEdge(edge[0], edge[1]);
        }

        GraphAnalysisService service =
            new GraphAnalysisService();

        AnalysisResult result = service.analyze(graph);

        service.printReport(result);

        System.out.println(
            "\nTWO-EDGE-CONNECTED: " +
            graph.isTwoEdgeConnected()
        );

        System.out.println(
            "BICONNECTED: " +
            graph.isBiconnected()
        );

        testParallelEdges();
        testDisconnectedGraph();
        testPathGraph();
        testSelfLoop();
        testEmptyGraph();
        testValidation();

        System.out.println("\nAll tests passed.");

        System.out.println("\nCOMPLEXITY");
        System.out.println("Time: O(V + E)");
        System.out.println("Space: O(V + E)");
    }
}
