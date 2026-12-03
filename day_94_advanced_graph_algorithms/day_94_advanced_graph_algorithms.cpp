#include <algorithm>
#include <cassert>
#include <functional>
#include <iostream>
#include <map>
#include <queue>
#include <set>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>

using namespace std;

class GraphError : public runtime_error {
public:
    explicit GraphError(const string& message)
        : runtime_error(message) {}
};

enum class GraphType {
    Directed,
    Undirected
};

class Graph {
private:
    map<int, vector<int>> adjacency;
    GraphType type;
    vector<pair<int, int>> edges;

public:
    Graph(
        const vector<int>& vertices,
        const vector<pair<int, int>>& inputEdges,
        GraphType graphType = GraphType::Undirected
    ) : type(graphType) {

        for (int vertex : vertices) {
            if (!adjacency.emplace(vertex, vector<int>{}).second) {
                throw GraphError("Duplicate vertex.");
            }
        }

        if (adjacency.empty()) {
            throw GraphError("Graph cannot be empty.");
        }

        for (const auto& [u, v] : inputEdges) {
            if (!adjacency.count(u) || !adjacency.count(v)) {
                throw GraphError("Edge references unknown vertex.");
            }

            adjacency[u].push_back(v);

            if (type == GraphType::Undirected && u != v) {
                adjacency[v].push_back(u);
            }

            edges.emplace_back(u, v);
        }

        for (auto& [vertex, neighbors] : adjacency) {
            sort(neighbors.begin(), neighbors.end());
        }
    }

    void requireUndirected() const {
        if (type != GraphType::Undirected) {
            throw GraphError("Undirected graph required.");
        }
    }

    const map<int, vector<int>>& getAdjacency() const {
        return adjacency;
    }

    const vector<pair<int, int>>& getEdges() const {
        return edges;
    }

    bool contains(int vertex) const {
        return adjacency.count(vertex) != 0;
    }

    size_t vertexCount() const {
        return adjacency.size();
    }

    size_t edgeCount() const {
        return edges.size();
    }

    size_t degree(int vertex) const {
        if (!contains(vertex)) {
            throw GraphError("Unknown vertex.");
        }

        return adjacency.at(vertex).size();
    }

    GraphType getType() const {
        return type;
    }
};

class GraphAlgorithms {
public:

    static vector<int> bfs(const Graph& graph, int start) {
        if (!graph.contains(start)) {
            throw GraphError("Invalid BFS starting vertex.");
        }

        const auto& adjacency = graph.getAdjacency();

        set<int> visited{start};
        queue<int> q;
        vector<int> result;

        q.push(start);

        while (!q.empty()) {
            int vertex = q.front();
            q.pop();

            result.push_back(vertex);

            for (int neighbor : adjacency.at(vertex)) {
                if (visited.insert(neighbor).second) {
                    q.push(neighbor);
                }
            }
        }

        return result;
    }

    static vector<int> dfs(const Graph& graph, int start) {
        if (!graph.contains(start)) {
            throw GraphError("Invalid DFS starting vertex.");
        }

        const auto& adjacency = graph.getAdjacency();

        set<int> visited;
        vector<int> stack{start};
        vector<int> result;

        while (!stack.empty()) {
            int vertex = stack.back();
            stack.pop_back();

            if (!visited.insert(vertex).second) {
                continue;
            }

            result.push_back(vertex);

            const auto& neighbors = adjacency.at(vertex);

            for (auto it = neighbors.rbegin();
                 it != neighbors.rend(); ++it) {
                if (!visited.count(*it)) {
                    stack.push_back(*it);
                }
            }
        }

        return result;
    }

    static vector<vector<int>> components(const Graph& graph) {
        graph.requireUndirected();

        const auto& adjacency = graph.getAdjacency();
        set<int> visited;
        vector<vector<int>> result;

        for (const auto& [start, neighbors] : adjacency) {
            if (visited.count(start)) continue;

            queue<int> q;
            vector<int> component;

            q.push(start);
            visited.insert(start);

            while (!q.empty()) {
                int vertex = q.front();
                q.pop();

                component.push_back(vertex);

                for (int neighbor : adjacency.at(vertex)) {
                    if (visited.insert(neighbor).second) {
                        q.push(neighbor);
                    }
                }
            }

            result.push_back(component);
        }

        return result;
    }

    static pair<bool, map<int, int>> bipartite(const Graph& graph) {
        graph.requireUndirected();

        const auto& adjacency = graph.getAdjacency();
        map<int, int> colors;

        for (const auto& [start, neighbors] : adjacency) {
            if (colors.count(start)) continue;

            queue<int> q;
            colors[start] = 0;
            q.push(start);

            while (!q.empty()) {
                int vertex = q.front();
                q.pop();

                for (int neighbor : adjacency.at(vertex)) {
                    if (!colors.count(neighbor)) {
                        colors[neighbor] = 1 - colors[vertex];
                        q.push(neighbor);
                    } else if (colors[neighbor] == colors[vertex]) {
                        return {false, {}};
                    }
                }
            }
        }

        return {true, colors};
    }

    static optional<map<int, int>> colorGraph(
        const Graph& graph,
        int maximumColors
    ) {
        graph.requireUndirected();

        if (maximumColors < 1) {
            throw GraphError("Color count must be positive.");
        }

        const auto& adjacency = graph.getAdjacency();

        map<int, int> colors;

        for (const auto& [vertex, neighbors] : adjacency) {
            if (find(neighbors.begin(), neighbors.end(), vertex)
                != neighbors.end()) {
                return nullopt;
            }
        }

        function<int()> selectVertex = [&]() {
            int selected = -1;
            int bestSaturation = -1;
            int bestDegree = -1;

            for (const auto& [vertex, neighbors] : adjacency) {
                if (colors.count(vertex)) continue;

                set<int> saturation;

                for (int neighbor : neighbors) {
                    if (colors.count(neighbor)) {
                        saturation.insert(colors[neighbor]);
                    }
                }

                int sat = static_cast<int>(saturation.size());
                int degree = static_cast<int>(neighbors.size());

                if (sat > bestSaturation ||
                    (sat == bestSaturation && degree > bestDegree)) {
                    selected = vertex;
                    bestSaturation = sat;
                    bestDegree = degree;
                }
            }

            return selected;
        };

        function<bool()> solve = [&]() {
            if (colors.size() == adjacency.size()) {
                return true;
            }

            int vertex = selectVertex();
            set<int> forbidden;

            for (int neighbor : adjacency.at(vertex)) {
                if (colors.count(neighbor)) {
                    forbidden.insert(colors[neighbor]);
                }
            }

            for (int color = 0; color < maximumColors; ++color) {
                if (forbidden.count(color)) continue;

                colors[vertex] = color;

                if (solve()) return true;

                colors.erase(vertex);
            }

            return false;
        };

        if (solve()) return colors;
        return nullopt;
    }

    static optional<vector<int>> eulerianCircuit(
        const Graph& graph,
        int requestedStart = -1
    ) {
        graph.requireUndirected();

        const auto& adjacency = graph.getAdjacency();

        vector<int> active;

        for (const auto& [vertex, neighbors] : adjacency) {
            if (neighbors.size() % 2 != 0) {
                return nullopt;
            }

            if (!neighbors.empty()) {
                active.push_back(vertex);
            }
        }

        if (active.empty()) {
            if (requestedStart != -1 && !graph.contains(requestedStart)) {
                return nullopt;
            }

            return vector<int>{
                requestedStart == -1
                    ? adjacency.begin()->first
                    : requestedStart
            };
        }

        int start = requestedStart == -1 ? active.front() : requestedStart;

        if (!graph.contains(start) ||
            find(active.begin(), active.end(), start) == active.end()) {
            return nullopt;
        }

        set<int> visited;
        queue<int> q;

        q.push(start);
        visited.insert(start);

        while (!q.empty()) {
            int vertex = q.front();
            q.pop();

            for (int neighbor : adjacency.at(vertex)) {
                if (visited.insert(neighbor).second) {
                    q.push(neighbor);
                }
            }
        }

        for (int vertex : active) {
            if (!visited.count(vertex)) return nullopt;
        }

        auto remaining = adjacency;
        vector<int> stack{start};
        vector<int> circuit;

        while (!stack.empty()) {
            int vertex = stack.back();

            if (remaining[vertex].empty()) {
                circuit.push_back(vertex);
                stack.pop_back();
            } else {
                int neighbor = remaining[vertex].back();
                remaining[vertex].pop_back();

                auto& reverse = remaining[neighbor];

                auto it = find(
                    reverse.begin(),
                    reverse.end(),
                    vertex
                );

                if (it == reverse.end()) {
                    throw GraphError("Inconsistent adjacency.");
                }

                reverse.erase(it);
                stack.push_back(neighbor);
            }
        }

        reverse(circuit.begin(), circuit.end());

        if (circuit.size() != graph.edgeCount() + 1) {
            return nullopt;
        }

        return circuit;
    }

    static optional<vector<int>> hamiltonianPath(
        const Graph& graph,
        int maximumVertices = 22
    ) {
        graph.requireUndirected();

        if (static_cast<int>(graph.vertexCount()) > maximumVertices) {
            throw GraphError("Hamiltonian search exceeds size limit.");
        }

        const auto& adjacency = graph.getAdjacency();

        vector<int> starts;

        for (const auto& [vertex, neighbors] : adjacency) {
            starts.push_back(vertex);
        }

        stable_sort(
            starts.begin(),
            starts.end(),
            [&](int a, int b) {
                return adjacency.at(a).size() < adjacency.at(b).size();
            }
        );

        vector<int> path;
        set<int> visited;

        function<bool(int)> search = [&](int vertex) {
            path.push_back(vertex);
            visited.insert(vertex);

            if (path.size() == adjacency.size()) {
                return true;
            }

            vector<int> candidates;

            for (int neighbor : adjacency.at(vertex)) {
                if (!visited.count(neighbor)) {
                    candidates.push_back(neighbor);
                }
            }

            stable_sort(
                candidates.begin(),
                candidates.end(),
                [&](int a, int b) {
                    return adjacency.at(a).size() <
                           adjacency.at(b).size();
                }
            );

            for (int neighbor : candidates) {
                if (search(neighbor)) return true;
            }

            path.pop_back();
            visited.erase(vertex);
            return false;
        };

        if (adjacency.size() == 1) {
            return vector<int>{adjacency.begin()->first};
        }

        for (int start : starts) {
            if (search(start)) return path;
        }

        return nullopt;
    }

    static optional<vector<int>> topologicalSort(const Graph& graph) {
        if (graph.getType() != GraphType::Directed) {
            throw GraphError("Directed graph required.");
        }

        const auto& adjacency = graph.getAdjacency();
        map<int, int> indegree;

        for (const auto& [vertex, neighbors] : adjacency) {
            indegree[vertex] = 0;
        }

        for (const auto& [vertex, neighbors] : adjacency) {
            for (int neighbor : neighbors) {
                ++indegree[neighbor];
            }
        }

        queue<int> q;

        for (const auto& [vertex, degree] : indegree) {
            if (degree == 0) q.push(vertex);
        }

        vector<int> result;

        while (!q.empty()) {
            int vertex = q.front();
            q.pop();

            result.push_back(vertex);

            for (int neighbor : adjacency.at(vertex)) {
                if (--indegree[neighbor] == 0) {
                    q.push(neighbor);
                }
            }
        }

        if (result.size() != adjacency.size()) {
            return nullopt;
        }

        return result;
    }
};

void runTests() {
    Graph bipartiteGraph(
        {1, 2, 3, 4, 5, 6},
        {{1, 4}, {1, 5}, {2, 4}, {2, 6}, {3, 5}}
    );

    auto bipartite = GraphAlgorithms::bipartite(bipartiteGraph);
    assert(bipartite.first);

    Graph triangle(
        {1, 2, 3},
        {{1, 2}, {2, 3}, {3, 1}}
    );

    assert(!GraphAlgorithms::bipartite(triangle).first);
    assert(!GraphAlgorithms::colorGraph(triangle, 2).has_value());
    assert(GraphAlgorithms::colorGraph(triangle, 3).has_value());

    Graph square(
        {1, 2, 3, 4},
        {{1, 2}, {2, 3}, {3, 4}, {4, 1}}
    );

    auto euler = GraphAlgorithms::eulerianCircuit(square);
    assert(euler.has_value());
    assert(euler->size() == 5);

    assert(GraphAlgorithms::hamiltonianPath(square).has_value());

    Graph path(
        {1, 2, 3, 4},
        {{1, 2}, {2, 3}, {3, 4}}
    );

    assert(!GraphAlgorithms::eulerianCircuit(path).has_value());

    Graph dag(
        {1, 2, 3, 4},
        {{1, 2}, {1, 3}, {2, 4}, {3, 4}},
        GraphType::Directed
    );

    assert(GraphAlgorithms::topologicalSort(dag).has_value());

    Graph cycle(
        {1, 2, 3},
        {{1, 2}, {2, 3}, {3, 1}},
        GraphType::Directed
    );

    assert(!GraphAlgorithms::topologicalSort(cycle).has_value());

    Graph isolated({1, 2, 3}, {});
    assert(GraphAlgorithms::components(isolated).size() == 3);

    cout << "All C++17 graph tests passed.\n";
}

int main() {
    try {
        runTests();

        Graph graph(
            {1, 2, 3, 4, 5, 6},
            {
                {1, 2}, {1, 3}, {2, 4},
                {3, 4}, {4, 5}, {5, 6}
            }
        );

        cout << "\nADVANCED GRAPH ALGORITHMS\n";
        cout << "BFS: ";

        for (int vertex : GraphAlgorithms::bfs(graph, 1)) {
            cout << vertex << ' ';
        }

        cout << "\nDFS: ";

        for (int vertex : GraphAlgorithms::dfs(graph, 1)) {
            cout << vertex << ' ';
        }

        cout << "\nBipartite: "
             << boolalpha
             << GraphAlgorithms::bipartite(graph).first;

        auto coloring = GraphAlgorithms::colorGraph(graph, 3);

        cout << "\nThree-color assignment:\n";

        if (coloring) {
            for (const auto& [vertex, color] : *coloring) {
                cout << vertex << " -> " << color << '\n';
            }
        } else {
            cout << "No valid coloring.\n";
        }

        auto path = GraphAlgorithms::hamiltonianPath(graph);

        cout << "Hamiltonian path: ";

        if (path) {
            for (int vertex : *path) cout << vertex << ' ';
        } else {
            cout << "Not found";
        }

        cout << '\n';

        return 0;

    } catch (const exception& error) {
        cerr << "Graph execution error: "
             << error.what() << '\n';

        return 1;
    }
}
