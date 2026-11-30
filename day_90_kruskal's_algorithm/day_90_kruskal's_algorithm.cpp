#include <algorithm>
#include <chrono>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <numeric>
#include <stdexcept>
#include <string>
#include <vector>

using namespace std;

enum class GraphStatus {
    CONNECTED,
    DISCONNECTED
};

struct Edge {
    int source;
    int destination;
    double weight;
    int id;
};

struct MSTResult {
    vector<Edge> selectedEdges;
    double totalWeight = 0.0;
    int components = 0;
    GraphStatus status = GraphStatus::DISCONNECTED;
    double executionMilliseconds = 0.0;
};

class DisjointSet {
private:
    vector<int> parent;
    vector<int> rank;
    int componentCount;

public:
    explicit DisjointSet(int vertices)
        : parent(vertices), rank(vertices, 0),
          componentCount(vertices) {
        if (vertices < 0) {
            throw invalid_argument("Negative vertex count.");
        }

        iota(parent.begin(), parent.end(), 0);
    }

    int find(int vertex) {
        if (vertex < 0 || vertex >= static_cast<int>(parent.size())) {
            throw out_of_range("Invalid vertex.");
        }

        if (parent[vertex] != vertex) {
            parent[vertex] = find(parent[vertex]);
        }

        return parent[vertex];
    }

    bool unite(int first, int second) {
        int rootFirst = find(first);
        int rootSecond = find(second);

        if (rootFirst == rootSecond) {
            return false;
        }

        if (rank[rootFirst] < rank[rootSecond]) {
            swap(rootFirst, rootSecond);
        }

        parent[rootSecond] = rootFirst;

        if (rank[rootFirst] == rank[rootSecond]) {
            ++rank[rootFirst];
        }

        --componentCount;
        return true;
    }

    int components() const {
        return componentCount;
    }
};

class WeightedGraph {
private:
    int vertices;
    int nextEdgeId = 0;
    vector<Edge> edges;

public:
    explicit WeightedGraph(int vertexCount)
        : vertices(vertexCount) {
        if (vertexCount < 0) {
            throw invalid_argument("Vertex count cannot be negative.");
        }
    }

    void addEdge(int source, int destination, double weight) {
        if (source < 0 || source >= vertices ||
            destination < 0 || destination >= vertices) {
            throw out_of_range("Vertex identifier outside graph.");
        }

        if (source == destination) {
            throw invalid_argument("Self-loops are not permitted.");
        }

        if (!isfinite(weight)) {
            throw invalid_argument("Weight must be finite.");
        }

        edges.push_back({
            source, destination, weight, nextEdgeId++
        });
    }

    int vertexCount() const {
        return vertices;
    }

    int edgeCount() const {
        return static_cast<int>(edges.size());
    }

    MSTResult kruskal() const {
        auto start = chrono::steady_clock::now();

        vector<Edge> sortedEdges = edges;

        // Deterministic ordering for equal-weight edges.
        sort(
            sortedEdges.begin(),
            sortedEdges.end(),
            [](const Edge& a, const Edge& b) {
                if (a.weight != b.weight) {
                    return a.weight < b.weight;
                }
                if (a.source != b.source) {
                    return a.source < b.source;
                }
                if (a.destination != b.destination) {
                    return a.destination < b.destination;
                }
                return a.id < b.id;
            }
        );

        DisjointSet dsu(vertices);
        MSTResult result;

        for (const Edge& edge : sortedEdges) {
            // Rejecting an edge whose endpoints share a root
            // prevents cycles in the growing forest.
            if (dsu.unite(edge.source, edge.destination)) {
                result.selectedEdges.push_back(edge);
                result.totalWeight += edge.weight;

                if (static_cast<int>(result.selectedEdges.size()) ==
                    vertices - 1) {
                    break;
                }
            }
        }

        result.components = dsu.components();

        result.status =
            (vertices <= 1 || result.components == 1)
            ? GraphStatus::CONNECTED
            : GraphStatus::DISCONNECTED;

        auto finish = chrono::steady_clock::now();

        result.executionMilliseconds =
            chrono::duration<double, milli>(finish - start).count();

        return result;
    }
};

class NetworkGovernance {
public:
    static bool validate(const WeightedGraph& graph,
                         const MSTResult& result) {
        if (graph.vertexCount() == 0) {
            return result.selectedEdges.empty() &&
                   result.totalWeight == 0.0;
        }

        if (result.selectedEdges.size() !=
            static_cast<size_t>(graph.vertexCount() -
                result.components)) {
            return false;
        }

        DisjointSet verifier(graph.vertexCount());
        double calculatedWeight = 0.0;

        for (const Edge& edge : result.selectedEdges) {
            if (!verifier.unite(edge.source, edge.destination)) {
                return false;
            }

            calculatedWeight += edge.weight;
        }

        return verifier.components() == result.components &&
               abs(calculatedWeight - result.totalWeight) < 1e-9;
    }
};

void printResult(const MSTResult& result) {
    cout << "\nMINIMUM SPANNING FOREST\n";
    cout << string(48, '-') << "\n";

    for (size_t i = 0; i < result.selectedEdges.size(); ++i) {
        const Edge& edge = result.selectedEdges[i];

        cout << i + 1 << ". "
             << edge.source << " -- " << edge.destination
             << " | Weight: " << edge.weight << "\n";
    }

    cout << string(48, '-') << "\n";
    cout << "Total weight: " << result.totalWeight << "\n";
    cout << "Components: " << result.components << "\n";
    cout << "Status: "
         << (result.status == GraphStatus::CONNECTED
             ? "CONNECTED" : "DISCONNECTED")
         << "\n";

    cout << fixed << setprecision(6);
    cout << "Execution time: "
         << result.executionMilliseconds << " ms\n";
}

void demonstrateConnectedGraph() {
    cout << "\nEXAMPLE 1: CONNECTED GRAPH\n";

    WeightedGraph graph(6);

    graph.addEdge(0, 1, 4);
    graph.addEdge(0, 2, 4);
    graph.addEdge(1, 2, 2);
    graph.addEdge(1, 3, 5);
    graph.addEdge(2, 3, 8);
    graph.addEdge(2, 4, 10);
    graph.addEdge(3, 4, 2);
    graph.addEdge(3, 5, 6);
    graph.addEdge(4, 5, 3);

    MSTResult result = graph.kruskal();

    printResult(result);

    if (result.totalWeight != 15 ||
        result.selectedEdges.size() != 5 ||
        !NetworkGovernance::validate(graph, result)) {
        throw runtime_error("Connected graph test failed.");
    }
}

void demonstrateDisconnectedGraph() {
    cout << "\nEXAMPLE 2: DISCONNECTED GRAPH\n";

    WeightedGraph graph(5);

    graph.addEdge(0, 1, 3);
    graph.addEdge(1, 2, 2);
    graph.addEdge(3, 4, 5);

    MSTResult result = graph.kruskal();

    printResult(result);

    if (result.components != 2 || result.totalWeight != 10) {
        throw runtime_error("Disconnected graph test failed.");
    }
}

void demonstrateNegativeWeights() {
    cout << "\nEXAMPLE 3: NEGATIVE WEIGHTS\n";

    WeightedGraph graph(4);

    graph.addEdge(0, 1, -5);
    graph.addEdge(1, 2, -2);
    graph.addEdge(2, 3, 1);
    graph.addEdge(0, 3, 4);
    graph.addEdge(0, 2, 3);

    MSTResult result = graph.kruskal();

    printResult(result);

    if (result.totalWeight != -6) {
        throw runtime_error("Negative-weight test failed.");
    }
}

void demonstrateParallelEdges() {
    cout << "\nEXAMPLE 4: PARALLEL EDGES\n";

    WeightedGraph graph(2);

    graph.addEdge(0, 1, 10);
    graph.addEdge(0, 1, 3);
    graph.addEdge(0, 1, 7);

    MSTResult result = graph.kruskal();

    printResult(result);

    if (result.totalWeight != 3 ||
        result.selectedEdges.size() != 1) {
        throw runtime_error("Parallel-edge test failed.");
    }
}

void demonstrateEdgeCases() {
    cout << "\nEXAMPLE 5: EMPTY AND SINGLE-VERTEX GRAPHS\n";

    WeightedGraph empty(0);
    MSTResult emptyResult = empty.kruskal();

    if (!emptyResult.selectedEdges.empty() ||
        emptyResult.components != 0) {
        throw runtime_error("Empty graph test failed.");
    }

    WeightedGraph single(1);
    MSTResult singleResult = single.kruskal();

    if (!singleResult.selectedEdges.empty() ||
        singleResult.components != 1 ||
        singleResult.status != GraphStatus::CONNECTED) {
        throw runtime_error("Single-vertex test failed.");
    }

    cout << "Both edge cases passed.\n";
}

int main() {
    try {
        cout << "KRUSKAL'S ALGORITHM: C++17 IMPLEMENTATION\n";

        demonstrateConnectedGraph();
        demonstrateDisconnectedGraph();
        demonstrateNegativeWeights();
        demonstrateParallelEdges();
        demonstrateEdgeCases();

        cout << "\nALL C++17 TESTS PASSED.\n";
        return 0;
    }
    catch (const exception& error) {
        cerr << "Execution error: " << error.what() << "\n";
        return 1;
    }
}
