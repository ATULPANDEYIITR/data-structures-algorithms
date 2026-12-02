#include <algorithm>
#include <cassert>
#include <cstddef>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <tuple>
#include <utility>
#include <vector>

/*
 * Bridges and Articulation Points
 *
 * C++17 graph connectivity and vulnerability analysis.
 *
 * Tarjan DFS low-link algorithm.
 *
 * Time complexity:  O(V + E)
 * Space complexity: O(V + E)
 */

struct Edge {
    int id;
    int u;
    int v;
};

struct AdjacentEdge {
    int vertex;
    int edgeId;
};

struct AnalysisResult {
    std::vector<int> discovery;
    std::vector<int> low;
    std::vector<int> parent;
    std::vector<int> articulationPoints;
    std::vector<Edge> bridges;
    int connectedComponents = 0;
};

class UndirectedGraph {
private:
    int vertexCount;
    std::vector<Edge> edges;
    std::vector<std::vector<AdjacentEdge>> adjacency;

    void validateVertex(int vertex) const {
        if (vertex < 0 || vertex >= vertexCount) {
            throw std::out_of_range(
                "Vertex identifier is outside graph boundaries."
            );
        }
    }

public:
    explicit UndirectedGraph(int vertices)
        : vertexCount(vertices) {

        if (vertices < 0) {
            throw std::invalid_argument(
                "Vertex count cannot be negative."
            );
        }

        adjacency.resize(
            static_cast<std::size_t>(vertices)
        );
    }

    int addEdge(int u, int v) {
        validateVertex(u);
        validateVertex(v);

        const int id = static_cast<int>(edges.size());

        edges.push_back({id, u, v});

        // Unique edge identifiers preserve parallel-edge semantics.
        adjacency[u].push_back({v, id});
        adjacency[v].push_back({u, id});

        return id;
    }

    std::size_t getVertexCount() const {
        return adjacency.size();
    }

    std::size_t getEdgeCount() const {
        return edges.size();
    }

    AnalysisResult analyze() const {
        const int n = vertexCount;

        AnalysisResult result;

        result.discovery.assign(n, -1);
        result.low.assign(n, -1);
        result.parent.assign(n, -1);

        std::vector<int> parentEdge(n, -1);
        std::vector<int> childCount(n, 0);
        std::vector<std::size_t> nextNeighbor(n, 0);
        std::vector<bool> isArticulation(n, false);

        int timer = 0;

        for (int root = 0; root < n; ++root) {
            if (result.discovery[root] != -1) {
                continue;
            }

            result.connectedComponents++;

            result.discovery[root] = timer;
            result.low[root] = timer;
            timer++;

            // Iterative DFS prevents call-stack exhaustion on large graphs.
            std::vector<int> stack;
            stack.push_back(root);

            while (!stack.empty()) {
                const int u = stack.back();

                if (
                    nextNeighbor[u] <
                    adjacency[u].size()
                ) {
                    const AdjacentEdge item =
                        adjacency[u][nextNeighbor[u]];

                    nextNeighbor[u]++;

                    const int v = item.vertex;
                    const int edgeId = item.edgeId;

                    // Skip only the exact DFS tree edge.
                    if (edgeId == parentEdge[u]) {
                        continue;
                    }

                    if (result.discovery[v] == -1) {
                        result.parent[v] = u;
                        parentEdge[v] = edgeId;
                        childCount[u]++;

                        result.discovery[v] = timer;
                        result.low[v] = timer;
                        timer++;

                        stack.push_back(v);

                    } else {
                        result.low[u] = std::min(
                            result.low[u],
                            result.discovery[v]
                        );
                    }

                } else {
                    stack.pop_back();

                    const int p = result.parent[u];

                    if (p != -1) {
                        result.low[p] = std::min(
                            result.low[p],
                            result.low[u]
                        );

                        if (
                            result.low[u] >
                            result.discovery[p]
                        ) {
                            const Edge& edge =
                                edges[parentEdge[u]];

                            result.bridges.push_back({
                                edge.id,
                                std::min(edge.u, edge.v),
                                std::max(edge.u, edge.v)
                            });
                        }

                        // The root uses a separate child-count condition.
                        if (
                            result.parent[p] != -1 &&
                            result.low[u] >= result.discovery[p]
                        ) {
                            isArticulation[p] = true;
                        }

                    } else if (childCount[u] > 1) {
                        isArticulation[u] = true;
                    }
                }
            }
        }

        for (int vertex = 0; vertex < n; ++vertex) {
            if (isArticulation[vertex]) {
                result.articulationPoints.push_back(vertex);
            }
        }

        std::sort(
            result.bridges.begin(),
            result.bridges.end(),
            [](const Edge& a, const Edge& b) {
                return std::tie(a.u, a.v, a.id) <
                       std::tie(b.u, b.v, b.id);
            }
        );

        return result;
    }

    bool isTwoEdgeConnected() const {
        if (vertexCount == 0) {
            return false;
        }

        const AnalysisResult result = analyze();

        return (
            result.connectedComponents == 1 &&
            result.bridges.empty()
        );
    }

    bool isBiconnected() const {
        if (vertexCount < 2) {
            return false;
        }

        const AnalysisResult result = analyze();

        return (
            result.connectedComponents == 1 &&
            result.articulationPoints.empty()
        );
    }

    void printReport(const AnalysisResult& result) const {
        std::cout << "\nDISCOVERY TIMES\n";

        for (int value : result.discovery) {
            std::cout << value << " ";
        }

        std::cout << "\n\nLOW-LINK VALUES\n";

        for (int value : result.low) {
            std::cout << value << " ";
        }

        std::cout << "\n\nBRIDGES\n";

        if (result.bridges.empty()) {
            std::cout << "None\n";
        }

        for (const Edge& edge : result.bridges) {
            std::cout
                << "Edge " << edge.id
                << ": " << edge.u
                << " -- " << edge.v << "\n";
        }

        std::cout << "\nARTICULATION POINTS\n";

        if (result.articulationPoints.empty()) {
            std::cout << "None\n";
        }

        for (int vertex : result.articulationPoints) {
            std::cout << vertex << " ";
        }

        std::cout << "\n\nCONNECTED COMPONENTS: "
                  << result.connectedComponents << "\n";
    }
};

void testParallelEdges() {
    UndirectedGraph graph(3);

    graph.addEdge(0, 1);
    graph.addEdge(0, 1);
    graph.addEdge(1, 2);

    const auto result = graph.analyze();

    assert(result.bridges.size() == 1);
    assert(result.bridges[0].u == 1);
    assert(result.bridges[0].v == 2);

    assert(
        result.articulationPoints ==
        std::vector<int>{1}
    );
}

void testDisconnectedGraph() {
    UndirectedGraph graph(7);

    graph.addEdge(0, 1);
    graph.addEdge(1, 2);

    graph.addEdge(3, 4);
    graph.addEdge(4, 5);
    graph.addEdge(5, 3);

    const auto result = graph.analyze();

    assert(result.connectedComponents == 3);
    assert(result.bridges.size() == 2);

    assert(
        result.articulationPoints ==
        std::vector<int>{1}
    );
}

void testPathGraph() {
    UndirectedGraph graph(4);

    graph.addEdge(0, 1);
    graph.addEdge(1, 2);
    graph.addEdge(2, 3);

    const auto result = graph.analyze();

    assert(result.bridges.size() == 3);

    assert(
        result.articulationPoints ==
        (std::vector<int>{1, 2})
    );
}

void testSelfLoop() {
    UndirectedGraph graph(1);
    graph.addEdge(0, 0);

    const auto result = graph.analyze();

    assert(result.bridges.empty());
    assert(result.articulationPoints.empty());
}

void testEmptyGraph() {
    UndirectedGraph graph(0);

    const auto result = graph.analyze();

    assert(result.connectedComponents == 0);
    assert(result.bridges.empty());
}

void testInvalidInput() {
    bool caught = false;

    try {
        UndirectedGraph graph(2);
        graph.addEdge(0, 2);
    } catch (const std::out_of_range&) {
        caught = true;
    }

    assert(caught);
}

int main() {
    try {
        std::cout
            << "BRIDGES AND ARTICULATION POINTS\n"
            << "TARJAN LOW-LINK GRAPH ANALYSIS\n";

        UndirectedGraph graph(6);

        const std::vector<std::pair<int, int>> edges = {
            {0, 1},
            {1, 2},
            {1, 3},
            {2, 3},
            {2, 4},
            {3, 4},
            {4, 5}
        };

        for (const auto& [u, v] : edges) {
            graph.addEdge(u, v);
        }

        const AnalysisResult result = graph.analyze();

        graph.printReport(result);

        std::cout
            << "\nTWO-EDGE-CONNECTED: "
            << std::boolalpha
            << graph.isTwoEdgeConnected()
            << "\n";

        std::cout
            << "BICONNECTED: "
            << graph.isBiconnected()
            << "\n";

        testParallelEdges();
        testDisconnectedGraph();
        testPathGraph();
        testSelfLoop();
        testEmptyGraph();
        testInvalidInput();

        std::cout << "\nAll tests passed.\n";

        std::cout
            << "\nCOMPLEXITY\n"
            << "Time: O(V + E)\n"
            << "Space: O(V + E)\n";

    } catch (const std::exception& error) {
        std::cerr
            << "Graph analysis failed: "
            << error.what()
            << "\n";

        return 1;
    }

    return 0;
}
