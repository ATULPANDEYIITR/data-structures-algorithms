import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.Deque;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.TreeMap;
import java.util.TreeSet;
import java.util.stream.Collectors;

/*
 * Enterprise graph analysis using strongly connected components.
 *
 * Java version: 17
 *
 * Features:
 * - Immutable domain records.
 * - Encapsulated directed graph.
 * - Iterative Kosaraju algorithm.
 * - Iterative Tarjan algorithm.
 * - SCC partition validation.
 * - Condensation DAG construction.
 * - Topological dependency ordering.
 * - Enterprise analysis service.
 */

public class SCCEnterprise {

    enum Algorithm {
        KOSARAJU,
        TARJAN
    }

    record Edge(int source, int target) {
    }

    record SCCReport(
        Algorithm algorithm,
        List<List<Integer>> components,
        Map<Integer, Integer> componentOf,
        long executionTimeNanos
    ) {
        SCCReport {
            components = components.stream()
                .map(List::copyOf)
                .toList();

            componentOf = Map.copyOf(componentOf);
        }

        int componentCount() {
            return components.size();
        }
    }

    record AnalysisReport(
        int vertexCount,
        int edgeCount,
        List<List<Integer>> components,
        Map<Integer, List<Integer>> condensationDAG,
        List<Integer> topologicalOrder,
        long kosarajuNanos,
        long tarjanNanos,
        boolean algorithmsAgree
    ) {
        AnalysisReport {
            components = components.stream()
                .map(List::copyOf)
                .toList();

            condensationDAG = Map.copyOf(condensationDAG);
            topologicalOrder = List.copyOf(topologicalOrder);
        }
    }

    static class GraphException extends RuntimeException {
        GraphException(String message) {
            super(message);
        }
    }

    static class DirectedGraph {

        private final Map<Integer, Set<Integer>> adjacency =
            new TreeMap<>();

        private int edgeCount;

        public void addVertex(int vertex) {
            adjacency.computeIfAbsent(
                vertex,
                ignored -> new LinkedHashSet<>()
            );
        }

        public void addEdge(int source, int target) {
            addVertex(source);
            addVertex(target);

            if (adjacency.get(source).add(target)) {
                edgeCount++;
            }
        }

        public int vertexCount() {
            return adjacency.size();
        }

        public int edgeCount() {
            return edgeCount;
        }

        public List<Integer> vertices() {
            return List.copyOf(adjacency.keySet());
        }

        public Map<Integer, Set<Integer>> adjacency() {
            return Collections.unmodifiableMap(adjacency);
        }

        public DirectedGraph transpose() {
            DirectedGraph reversed = new DirectedGraph();

            vertices().forEach(reversed::addVertex);

            adjacency.forEach((source, destinations) ->
                destinations.forEach(
                    target -> reversed.addEdge(target, source)
                )
            );

            return reversed;
        }

        void validate() {
            int actualEdges = 0;

            for (var entry : adjacency.entrySet()) {
                if (entry.getValue() == null) {
                    throw new GraphException("Null adjacency set.");
                }

                for (int target : entry.getValue()) {
                    if (!adjacency.containsKey(target)) {
                        throw new GraphException(
                            "Unknown destination vertex: " + target
                        );
                    }

                    actualEdges++;
                }
            }

            if (actualEdges != edgeCount) {
                throw new GraphException("Edge count mismatch.");
            }
        }
    }

    static class KosarajuService {

        static SCCReport execute(DirectedGraph graph) {
            graph.validate();

            long started = System.nanoTime();

            Set<Integer> visited = new HashSet<>();
            List<Integer> finishOrder = new ArrayList<>();

            record Frame(int vertex, boolean exiting) {
            }

            // First DFS pass.
            for (int root : graph.vertices()) {
                if (visited.contains(root)) {
                    continue;
                }

                Deque<Frame> stack = new ArrayDeque<>();
                stack.push(new Frame(root, false));

                while (!stack.isEmpty()) {
                    Frame frame = stack.pop();
                    int vertex = frame.vertex();

                    if (frame.exiting()) {
                        finishOrder.add(vertex);
                        continue;
                    }

                    if (!visited.add(vertex)) {
                        continue;
                    }

                    stack.push(new Frame(vertex, true));

                    List<Integer> neighbors = new ArrayList<>(
                        graph.adjacency().get(vertex)
                    );

                    Collections.reverse(neighbors);

                    for (int neighbor : neighbors) {
                        if (!visited.contains(neighbor)) {
                            stack.push(new Frame(neighbor, false));
                        }
                    }
                }
            }

            // Second DFS pass on the transpose.
            DirectedGraph reversed = graph.transpose();

            visited.clear();

            List<List<Integer>> components = new ArrayList<>();

            for (int index = finishOrder.size() - 1;
                 index >= 0;
                 index--) {

                int root = finishOrder.get(index);

                if (!visited.add(root)) {
                    continue;
                }

                List<Integer> component = new ArrayList<>();
                Deque<Integer> stack = new ArrayDeque<>();

                stack.push(root);

                while (!stack.isEmpty()) {
                    int vertex = stack.pop();
                    component.add(vertex);

                    for (int neighbor :
                        reversed.adjacency().get(vertex)) {

                        if (visited.add(neighbor)) {
                            stack.push(neighbor);
                        }
                    }
                }

                component.sort(Integer::compareTo);
                components.add(component);
            }

            return createReport(
                Algorithm.KOSARAJU,
                components,
                graph.vertexCount(),
                started
            );
        }
    }

    static class TarjanService {

        private record Frame(int vertex, int nextIndex) {
            Frame advance() {
                return new Frame(vertex, nextIndex + 1);
            }
        }

        static SCCReport execute(DirectedGraph graph) {
            graph.validate();

            long started = System.nanoTime();

            Map<Integer, Integer> discovery = new HashMap<>();
            Map<Integer, Integer> low = new HashMap<>();

            Set<Integer> active = new HashSet<>();
            Deque<Integer> componentStack = new ArrayDeque<>();

            List<List<Integer>> components = new ArrayList<>();

            int timestamp = 0;

            for (int root : graph.vertices()) {
                if (discovery.containsKey(root)) {
                    continue;
                }

                discovery.put(root, timestamp);
                low.put(root, timestamp);
                timestamp++;

                active.add(root);
                componentStack.push(root);

                List<Frame> frames = new ArrayList<>();
                frames.add(new Frame(root, 0));

                while (!frames.isEmpty()) {
                    int lastIndex = frames.size() - 1;
                    Frame frame = frames.get(lastIndex);

                    int vertex = frame.vertex();

                    List<Integer> neighbors = new ArrayList<>(
                        graph.adjacency().get(vertex)
                    );

                    if (frame.nextIndex() < neighbors.size()) {
                        int neighbor = neighbors.get(frame.nextIndex());

                        frames.set(lastIndex, frame.advance());

                        if (!discovery.containsKey(neighbor)) {
                            discovery.put(neighbor, timestamp);
                            low.put(neighbor, timestamp);
                            timestamp++;

                            active.add(neighbor);
                            componentStack.push(neighbor);

                            frames.add(new Frame(neighbor, 0));

                        } else if (active.contains(neighbor)) {
                            low.put(
                                vertex,
                                Math.min(
                                    low.get(vertex),
                                    discovery.get(neighbor)
                                )
                            );
                        }

                    } else {
                        frames.remove(lastIndex);

                        // Completed child contributes its low-link value.
                        if (!frames.isEmpty()) {
                            int parent =
                                frames.get(frames.size() - 1).vertex();

                            low.put(
                                parent,
                                Math.min(
                                    low.get(parent),
                                    low.get(vertex)
                                )
                            );
                        }

                        if (low.get(vertex).equals(
                            discovery.get(vertex)
                        )) {
                            List<Integer> component = new ArrayList<>();

                            while (!componentStack.isEmpty()) {
                                int member = componentStack.pop();
                                active.remove(member);
                                component.add(member);

                                if (member == vertex) {
                                    break;
                                }
                            }

                            component.sort(Integer::compareTo);
                            components.add(component);
                        }
                    }
                }
            }

            return createReport(
                Algorithm.TARJAN,
                components,
                graph.vertexCount(),
                started
            );
        }
    }

    static SCCReport createReport(
        Algorithm algorithm,
        List<List<Integer>> components,
        int expectedVertices,
        long started
    ) {
        components.sort(
            Comparator.comparingInt(component -> component.get(0))
        );

        Map<Integer, Integer> componentOf = new HashMap<>();

        for (int index = 0; index < components.size(); index++) {
            for (int vertex : components.get(index)) {
                if (componentOf.putIfAbsent(vertex, index) != null) {
                    throw new GraphException(
                        "Vertex assigned to multiple components."
                    );
                }
            }
        }

        if (componentOf.size() != expectedVertices) {
            throw new GraphException(
                "Incomplete strongly connected component partition."
            );
        }

        return new SCCReport(
            algorithm,
            components,
            componentOf,
            System.nanoTime() - started
        );
    }

    static class CondensationService {

        static Map<Integer, Set<Integer>> build(
            DirectedGraph graph,
            SCCReport report
        ) {
            Map<Integer, Set<Integer>> dag = new TreeMap<>();

            for (int i = 0; i < report.componentCount(); i++) {
                dag.put(i, new TreeSet<>());
            }

            for (var entry : graph.adjacency().entrySet()) {
                int source = entry.getKey();

                int sourceComponent =
                    report.componentOf().get(source);

                for (int target : entry.getValue()) {
                    int targetComponent =
                        report.componentOf().get(target);

                    if (sourceComponent != targetComponent) {
                        dag.get(sourceComponent).add(targetComponent);
                    }
                }
            }

            return dag;
        }

        static List<Integer> topologicalSort(
            Map<Integer, Set<Integer>> dag
        ) {
            Map<Integer, Integer> indegree = new TreeMap<>();

            dag.keySet().forEach(
                vertex -> indegree.put(vertex, 0)
            );

            dag.values().forEach(destinations ->
                destinations.forEach(destination ->
                    indegree.merge(destination, 1, Integer::sum)
                )
            );

            Deque<Integer> queue = new ArrayDeque<>();

            indegree.forEach((vertex, degree) -> {
                if (degree == 0) {
                    queue.addLast(vertex);
                }
            });

            List<Integer> order = new ArrayList<>();

            while (!queue.isEmpty()) {
                int vertex = queue.removeFirst();
                order.add(vertex);

                for (int neighbor : dag.get(vertex)) {
                    int degree = indegree.merge(
                        neighbor,
                        -1,
                        Integer::sum
                    );

                    if (degree == 0) {
                        queue.addLast(neighbor);
                    }
                }
            }

            if (order.size() != dag.size()) {
                throw new GraphException(
                    "Condensation graph is not acyclic."
                );
            }

            return List.copyOf(order);
        }
    }

    static class GraphAnalysisService {

        AnalysisReport analyze(DirectedGraph graph) {
            Objects.requireNonNull(graph, "Graph cannot be null.");

            SCCReport kosaraju = KosarajuService.execute(graph);
            SCCReport tarjan = TarjanService.execute(graph);

            verifyAgreement(
                kosaraju,
                tarjan,
                graph.vertices()
            );

            Map<Integer, Set<Integer>> dag =
                CondensationService.build(graph, kosaraju);

            Map<Integer, List<Integer>> immutableDAG =
                dag.entrySet().stream().collect(
                    Collectors.toUnmodifiableMap(
                        Map.Entry::getKey,
                        entry -> List.copyOf(entry.getValue())
                    )
                );

            List<Integer> order =
                CondensationService.topologicalSort(dag);

            return new AnalysisReport(
                graph.vertexCount(),
                graph.edgeCount(),
                kosaraju.components(),
                immutableDAG,
                order,
                kosaraju.executionTimeNanos(),
                tarjan.executionTimeNanos(),
                true
            );
        }

        private void verifyAgreement(
            SCCReport first,
            SCCReport second,
            List<Integer> vertices
        ) {
            for (int source : vertices) {
                for (int target : vertices) {
                    boolean sameFirst =
                        first.componentOf().get(source).equals(
                            first.componentOf().get(target)
                        );

                    boolean sameSecond =
                        second.componentOf().get(source).equals(
                            second.componentOf().get(target)
                        );

                    if (sameFirst != sameSecond) {
                        throw new GraphException(
                            "Algorithm partition disagreement."
                        );
                    }
                }
            }
        }
    }

    static DirectedGraph buildExample() {
        DirectedGraph graph = new DirectedGraph();

        for (int vertex = 0; vertex < 12; vertex++) {
            graph.addVertex(vertex);
        }

        List<Edge> edges = List.of(
            new Edge(0, 1),
            new Edge(1, 2),
            new Edge(1, 4),
            new Edge(1, 5),
            new Edge(2, 3),
            new Edge(2, 6),
            new Edge(3, 2),
            new Edge(3, 7),
            new Edge(4, 0),
            new Edge(4, 5),
            new Edge(5, 6),
            new Edge(6, 5),
            new Edge(7, 3),
            new Edge(7, 6),
            new Edge(8, 9),
            new Edge(9, 10),
            new Edge(10, 8),
            new Edge(11, 11)
        );

        edges.forEach(
            edge -> graph.addEdge(edge.source(), edge.target())
        );

        return graph;
    }

    static void runTests() {
        DirectedGraph graph = buildExample();

        List<List<Integer>> expected = List.of(
            List.of(0, 1, 4),
            List.of(2, 3, 7),
            List.of(5, 6),
            List.of(8, 9, 10),
            List.of(11)
        );

        SCCReport first = KosarajuService.execute(graph);
        SCCReport second = TarjanService.execute(graph);

        if (!first.components().equals(expected) ||
            !second.components().equals(expected)) {
            throw new AssertionError("Main SCC test failed.");
        }

        // Empty graph.
        DirectedGraph empty = new DirectedGraph();

        if (TarjanService.execute(empty).componentCount() != 0) {
            throw new AssertionError("Empty graph test failed.");
        }

        // Disconnected graph.
        DirectedGraph disconnected = new DirectedGraph();

        disconnected.addVertex(1);
        disconnected.addVertex(2);
        disconnected.addVertex(3);

        if (KosarajuService.execute(disconnected).componentCount() != 3) {
            throw new AssertionError("Disconnected graph test failed.");
        }

        // Self-loop.
        DirectedGraph selfLoop = new DirectedGraph();
        selfLoop.addEdge(5, 5);

        if (TarjanService.execute(selfLoop).componentCount() != 1) {
            throw new AssertionError("Self-loop test failed.");
        }

        // Large cycle validates iterative DFS behavior.
        DirectedGraph large = new DirectedGraph();

        int size = 10000;

        for (int i = 0; i < size; i++) {
            large.addVertex(i);
        }

        for (int i = 0; i < size - 1; i++) {
            large.addEdge(i, i + 1);
        }

        large.addEdge(size - 1, 0);

        if (TarjanService.execute(large).componentCount() != 1) {
            throw new AssertionError("Large cycle test failed.");
        }

        // Duplicate edges do not increase the edge count.
        DirectedGraph duplicate = new DirectedGraph();

        duplicate.addEdge(1, 2);
        duplicate.addEdge(1, 2);

        if (duplicate.edgeCount() != 1) {
            throw new AssertionError("Duplicate edge test failed.");
        }

        System.out.println("All Java 17 SCC tests passed.");
    }

    public static void main(String[] args) {
        try {
            runTests();

            DirectedGraph graph = buildExample();

            GraphAnalysisService service =
                new GraphAnalysisService();

            AnalysisReport report = service.analyze(graph);

            System.out.println("\nENTERPRISE SCC ANALYSIS");
            System.out.println("Vertices: " + report.vertexCount());
            System.out.println("Edges: " + report.edgeCount());

            System.out.println("\nStrongly Connected Components:");

            for (int i = 0; i < report.components().size(); i++) {
                System.out.println(
                    "SCC " + i + ": " + report.components().get(i)
                );
            }

            System.out.println("\nCondensation DAG:");

            report.condensationDAG().forEach(
                (component, destinations) ->
                    System.out.println(
                        component + " -> " + destinations
                    )
            );

            System.out.println(
                "\nTopological order: " + report.topologicalOrder()
            );

            System.out.printf(
                "\nKosaraju: %.6f ms%n",
                report.kosarajuNanos() / 1_000_000.0
            );

            System.out.printf(
                "Tarjan: %.6f ms%n",
                report.tarjanNanos() / 1_000_000.0
            );

            System.out.println(
                "Algorithms agree: " + report.algorithmsAgree()
            );

        } catch (RuntimeException exception) {
            System.err.println(
                "Graph analysis failed: " + exception.getMessage()
            );

            System.exit(1);
        }
    }
}
