import java.util.*;
import java.util.stream.Collectors;

public class AdvancedGraphAlgorithms {

    enum GraphType {
        DIRECTED,
        UNDIRECTED
    }

    enum ReviewStatus {
        VALID,
        INVALID,
        NOT_APPLICABLE
    }

    record Edge(int source, int destination) {}

    record ColoringResult(
        boolean possible,
        Map<Integer, Integer> colors
    ) {}

    record EulerResult(
        boolean possible,
        List<Integer> trail
    ) {}

    record AnalysisReport(
        List<Integer> bfs,
        List<Integer> dfs,
        boolean bipartite,
        Map<Integer, Integer> bipartiteColors,
        ColoringResult coloring,
        EulerResult euler,
        List<Integer> hamiltonianPath
    ) {}

    static class GraphException extends RuntimeException {
        GraphException(String message) {
            super(message);
        }
    }

    static final class Graph {
        private final Map<Integer, List<Integer>> adjacency;
        private final List<Edge> edges;
        private final GraphType type;

        Graph(
            Collection<Integer> vertices,
            Collection<Edge> inputEdges,
            GraphType type
        ) {
            if (vertices == null || vertices.isEmpty()) {
                throw new GraphException("Graph requires vertices.");
            }

            this.type = Objects.requireNonNull(type);
            this.adjacency = new TreeMap<>();
            this.edges = new ArrayList<>();

            for (Integer vertex : vertices) {
                if (vertex == null) {
                    throw new GraphException("Null vertex.");
                }

                if (adjacency.putIfAbsent(vertex, new ArrayList<>()) != null) {
                    throw new GraphException("Duplicate vertex.");
                }
            }

            for (Edge edge : inputEdges) {
                if (!adjacency.containsKey(edge.source()) ||
                    !adjacency.containsKey(edge.destination())) {
                    throw new GraphException("Edge references unknown vertex.");
                }

                adjacency.get(edge.source()).add(edge.destination());

                if (type == GraphType.UNDIRECTED &&
                    edge.source() != edge.destination()) {
                    adjacency.get(edge.destination()).add(edge.source());
                }

                edges.add(edge);
            }

            adjacency.values().forEach(Collections::sort);
        }

        Map<Integer, List<Integer>> adjacency() {
            return adjacency;
        }

        List<Edge> edges() {
            return Collections.unmodifiableList(edges);
        }

        Set<Integer> vertices() {
            return Collections.unmodifiableSet(adjacency.keySet());
        }

        GraphType type() {
            return type;
        }

        void requireUndirected() {
            if (type != GraphType.UNDIRECTED) {
                throw new GraphException("Undirected graph required.");
            }
        }

        void validateVertex(int vertex) {
            if (!adjacency.containsKey(vertex)) {
                throw new GraphException("Unknown vertex: " + vertex);
            }
        }

        int degree(int vertex) {
            validateVertex(vertex);
            return adjacency.get(vertex).size();
        }
    }

    static final class TraversalService {

        List<Integer> bfs(Graph graph, int start) {
            graph.validateVertex(start);

            Set<Integer> visited = new HashSet<>();
            Queue<Integer> queue = new ArrayDeque<>();
            List<Integer> result = new ArrayList<>();

            visited.add(start);
            queue.add(start);

            while (!queue.isEmpty()) {
                int vertex = queue.remove();
                result.add(vertex);

                for (int neighbor : graph.adjacency().get(vertex)) {
                    if (visited.add(neighbor)) {
                        queue.add(neighbor);
                    }
                }
            }

            return List.copyOf(result);
        }

        List<Integer> dfs(Graph graph, int start) {
            graph.validateVertex(start);

            Set<Integer> visited = new HashSet<>();
            Deque<Integer> stack = new ArrayDeque<>();
            List<Integer> result = new ArrayList<>();

            stack.push(start);

            while (!stack.isEmpty()) {
                int vertex = stack.pop();

                if (!visited.add(vertex)) continue;

                result.add(vertex);

                List<Integer> neighbors = graph.adjacency().get(vertex);

                for (int i = neighbors.size() - 1; i >= 0; i--) {
                    if (!visited.contains(neighbors.get(i))) {
                        stack.push(neighbors.get(i));
                    }
                }
            }

            return List.copyOf(result);
        }

        List<List<Integer>> connectedComponents(Graph graph) {
            graph.requireUndirected();

            Set<Integer> visited = new HashSet<>();
            List<List<Integer>> components = new ArrayList<>();

            for (int start : graph.vertices()) {
                if (visited.contains(start)) continue;

                Queue<Integer> queue = new ArrayDeque<>();
                List<Integer> component = new ArrayList<>();

                queue.add(start);
                visited.add(start);

                while (!queue.isEmpty()) {
                    int vertex = queue.remove();
                    component.add(vertex);

                    for (int neighbor : graph.adjacency().get(vertex)) {
                        if (visited.add(neighbor)) {
                            queue.add(neighbor);
                        }
                    }
                }

                components.add(List.copyOf(component));
            }

            return List.copyOf(components);
        }
    }

    static final class BipartiteService {

        Map<Integer, Integer> color(Graph graph) {
            graph.requireUndirected();

            Map<Integer, Integer> colors = new HashMap<>();

            for (int start : graph.vertices()) {
                if (colors.containsKey(start)) continue;

                Queue<Integer> queue = new ArrayDeque<>();
                queue.add(start);
                colors.put(start, 0);

                while (!queue.isEmpty()) {
                    int vertex = queue.remove();

                    for (int neighbor : graph.adjacency().get(vertex)) {
                        if (!colors.containsKey(neighbor)) {
                            colors.put(neighbor, 1 - colors.get(vertex));
                            queue.add(neighbor);
                        } else if (colors.get(neighbor).equals(colors.get(vertex))) {
                            return Map.of();
                        }
                    }
                }
            }

            return Map.copyOf(colors);
        }

        boolean isBipartite(Graph graph) {
            return color(graph).size() == graph.vertices().size();
        }
    }

    static final class ColoringService {

        ColoringResult color(Graph graph, int maximumColors) {
            graph.requireUndirected();

            if (maximumColors < 1) {
                throw new GraphException("Color count must be positive.");
            }

            for (int vertex : graph.vertices()) {
                if (graph.adjacency().get(vertex).contains(vertex)) {
                    return new ColoringResult(false, Map.of());
                }
            }

            Map<Integer, Integer> colors = new HashMap<>();

            if (solve(graph, colors, maximumColors)) {
                return new ColoringResult(true, Map.copyOf(colors));
            }

            return new ColoringResult(false, Map.of());
        }

        private boolean solve(
            Graph graph,
            Map<Integer, Integer> colors,
            int maximumColors
        ) {
            if (colors.size() == graph.vertices().size()) {
                return true;
            }

            int selected = selectVertex(graph, colors);

            Set<Integer> forbidden = graph.adjacency().get(selected)
                .stream()
                .filter(colors::containsKey)
                .map(colors::get)
                .collect(Collectors.toSet());

            for (int color = 0; color < maximumColors; color++) {
                if (forbidden.contains(color)) continue;

                colors.put(selected, color);

                if (solve(graph, colors, maximumColors)) {
                    return true;
                }

                colors.remove(selected);
            }

            return false;
        }

        private int selectVertex(
            Graph graph,
            Map<Integer, Integer> colors
        ) {
            int selected = -1;
            int bestSaturation = -1;
            int bestDegree = -1;

            for (int vertex : graph.vertices()) {
                if (colors.containsKey(vertex)) continue;

                int saturation = (int) graph.adjacency().get(vertex)
                    .stream()
                    .filter(colors::containsKey)
                    .map(colors::get)
                    .distinct()
                    .count();

                int degree = graph.degree(vertex);

                if (saturation > bestSaturation ||
                    (saturation == bestSaturation && degree > bestDegree)) {
                    selected = vertex;
                    bestSaturation = saturation;
                    bestDegree = degree;
                }
            }

            return selected;
        }
    }

    static final class EulerService {

        EulerResult findCircuit(Graph graph) {
            graph.requireUndirected();

            List<Integer> active = graph.vertices().stream()
                .filter(v -> graph.degree(v) > 0)
                .toList();

            if (active.isEmpty()) {
                return new EulerResult(
                    true,
                    List.of(graph.vertices().iterator().next())
                );
            }

            if (graph.vertices().stream()
                .anyMatch(v -> graph.degree(v) % 2 != 0)) {
                return new EulerResult(false, List.of());
            }

            int start = active.get(0);

            Set<Integer> visited = new HashSet<>();
            Queue<Integer> queue = new ArrayDeque<>();

            queue.add(start);
            visited.add(start);

            while (!queue.isEmpty()) {
                int vertex = queue.remove();

                for (int neighbor : graph.adjacency().get(vertex)) {
                    if (visited.add(neighbor)) {
                        queue.add(neighbor);
                    }
                }
            }

            if (!visited.containsAll(active)) {
                return new EulerResult(false, List.of());
            }

            Map<Integer, Deque<Integer>> remaining = new HashMap<>();

            graph.adjacency().forEach((vertex, neighbors) ->
                remaining.put(vertex, new ArrayDeque<>(neighbors))
            );

            Deque<Integer> stack = new ArrayDeque<>();
            List<Integer> circuit = new ArrayList<>();

            stack.push(start);

            while (!stack.isEmpty()) {
                int vertex = stack.peek();
                Deque<Integer> neighbors = remaining.get(vertex);

                if (neighbors.isEmpty()) {
                    circuit.add(stack.pop());
                    continue;
                }

                int neighbor = neighbors.removeLast();

                if (!remaining.get(neighbor).removeLastOccurrence(vertex)) {
                    throw new GraphException("Inconsistent graph adjacency.");
                }

                stack.push(neighbor);
            }

            Collections.reverse(circuit);

            if (circuit.size() != graph.edges().size() + 1) {
                return new EulerResult(false, List.of());
            }

            return new EulerResult(true, List.copyOf(circuit));
        }
    }

    static final class HamiltonianService {

        List<Integer> findPath(Graph graph, int maximumVertices) {
            graph.requireUndirected();

            if (graph.vertices().size() > maximumVertices) {
                throw new GraphException("Hamiltonian search limit exceeded.");
            }

            if (graph.vertices().size() == 1) {
                return List.of(graph.vertices().iterator().next());
            }

            List<Integer> starts = new ArrayList<>(graph.vertices());

            starts.sort(Comparator.comparingInt(graph::degree));

            List<Integer> path = new ArrayList<>();
            Set<Integer> visited = new HashSet<>();

            for (int start : starts) {
                if (search(graph, start, visited, path)) {
                    return List.copyOf(path);
                }
            }

            return List.of();
        }

        private boolean search(
            Graph graph,
            int vertex,
            Set<Integer> visited,
            List<Integer> path
        ) {
            visited.add(vertex);
            path.add(vertex);

            if (path.size() == graph.vertices().size()) {
                return true;
            }

            List<Integer> candidates = graph.adjacency().get(vertex)
                .stream()
                .filter(v -> !visited.contains(v))
                .sorted(Comparator.comparingInt(graph::degree))
                .toList();

            for (int neighbor : candidates) {
                if (search(graph, neighbor, visited, path)) {
                    return true;
                }
            }

            visited.remove(vertex);
            path.remove(path.size() - 1);

            return false;
        }
    }

    static final class TopologicalService {

        List<Integer> sort(Graph graph) {
            if (graph.type() != GraphType.DIRECTED) {
                throw new GraphException("Directed graph required.");
            }

            Map<Integer, Integer> indegree = new HashMap<>();

            graph.vertices().forEach(v -> indegree.put(v, 0));

            graph.adjacency().forEach((vertex, neighbors) ->
                neighbors.forEach(v -> indegree.merge(v, 1, Integer::sum))
            );

            Queue<Integer> queue = new ArrayDeque<>();

            indegree.entrySet().stream()
                .filter(entry -> entry.getValue() == 0)
                .map(Map.Entry::getKey)
                .sorted()
                .forEach(queue::add);

            List<Integer> result = new ArrayList<>();

            while (!queue.isEmpty()) {
                int vertex = queue.remove();
                result.add(vertex);

                for (int neighbor : graph.adjacency().get(vertex)) {
                    int updated = indegree.merge(neighbor, -1, Integer::sum);

                    if (updated == 0) {
                        queue.add(neighbor);
                    }
                }
            }

            if (result.size() != graph.vertices().size()) {
                return List.of();
            }

            return List.copyOf(result);
        }
    }

    static final class GraphAnalysisService {

        private final TraversalService traversal = new TraversalService();
        private final BipartiteService bipartite = new BipartiteService();
        private final ColoringService coloring = new ColoringService();
        private final EulerService euler = new EulerService();
        private final HamiltonianService hamiltonian = new HamiltonianService();

        AnalysisReport analyze(Graph graph, int start, int colorLimit) {
            return new AnalysisReport(
                traversal.bfs(graph, start),
                traversal.dfs(graph, start),
                bipartite.isBipartite(graph),
                bipartite.color(graph),
                coloring.color(graph, colorLimit),
                euler.findCircuit(graph),
                hamiltonian.findPath(graph, 22)
            );
        }
    }

    private static Graph graph(
        List<Integer> vertices,
        int[][] edges,
        GraphType type
    ) {
        List<Edge> input = Arrays.stream(edges)
            .map(e -> new Edge(e[0], e[1]))
            .toList();

        return new Graph(vertices, input, type);
    }

    private static void runTests() {
        Graph bipartite = graph(
            List.of(1, 2, 3, 4, 5, 6),
            new int[][]{
                {1, 4}, {1, 5}, {2, 4}, {2, 6}, {3, 5}
            },
            GraphType.UNDIRECTED
        );

        BipartiteService bipartiteService = new BipartiteService();
        assert bipartiteService.isBipartite(bipartite);

        Graph triangle = graph(
            List.of(1, 2, 3),
            new int[][]{{1, 2}, {2, 3}, {3, 1}},
            GraphType.UNDIRECTED
        );

        assert !bipartiteService.isBipartite(triangle);
        assert !new ColoringService().color(triangle, 2).possible();
        assert new ColoringService().color(triangle, 3).possible();

        Graph square = graph(
            List.of(1, 2, 3, 4),
            new int[][]{{1, 2}, {2, 3}, {3, 4}, {4, 1}},
            GraphType.UNDIRECTED
        );

        assert new EulerService().findCircuit(square).possible();
        assert !new HamiltonianService().findPath(square, 22).isEmpty();

        Graph directed = graph(
            List.of(1, 2, 3, 4),
            new int[][]{{1, 2}, {1, 3}, {2, 4}, {3, 4}},
            GraphType.DIRECTED
        );

        assert !new TopologicalService().sort(directed).isEmpty();

        Graph cyclic = graph(
            List.of(1, 2, 3),
            new int[][]{{1, 2}, {2, 3}, {3, 1}},
            GraphType.DIRECTED
        );

        assert new TopologicalService().sort(cyclic).isEmpty();

        System.out.println("All Java 17 graph tests passed.");
    }

    public static void main(String[] args) {
        runTests();

        Graph graph = graph(
            List.of(1, 2, 3, 4, 5, 6),
            new int[][]{
                {1, 2}, {1, 3}, {2, 4},
                {3, 4}, {4, 5}, {5, 6}
            },
            GraphType.UNDIRECTED
        );

        GraphAnalysisService service = new GraphAnalysisService();

        AnalysisReport report = service.analyze(graph, 1, 3);

        System.out.println("\nADVANCED GRAPH ANALYSIS");
        System.out.println("BFS: " + report.bfs());
        System.out.println("DFS: " + report.dfs());
        System.out.println("Bipartite: " + report.bipartite());
        System.out.println("Bipartite colors: " + report.bipartiteColors());
        System.out.println("Graph coloring: " + report.coloring());
        System.out.println("Euler circuit: " + report.euler());
        System.out.println("Hamiltonian path: " + report.hamiltonianPath());

        Graph cycle = graph(
            List.of(1, 2, 3, 4),
            new int[][]{{1, 2}, {2, 3}, {3, 4}, {4, 1}},
            GraphType.UNDIRECTED
        );

        System.out.println(
            "Square Eulerian circuit: " +
            new EulerService().findCircuit(cycle)
        );
    }
}
