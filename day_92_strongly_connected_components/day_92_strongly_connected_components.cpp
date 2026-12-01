#include <algorithm>
#include <chrono>
#include <cstddef>
#include <iostream>
#include <map>
#include <numeric>
#include <queue>
#include <set>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <utility>
#include <vector>

using namespace std;

enum class Algorithm {
    Kosaraju,
    Tarjan
};

struct SCCResult {
    string algorithm;
    vector<vector<int>> components;
    unordered_map<int, int> componentOf;
    double executionTimeMs = 0.0;
};

class DirectedGraph {
private:
    map<int, vector<int>> adjacency;
    size_t edges = 0;

public:
    void addVertex(int vertex) {
        adjacency.try_emplace(vertex);
    }

    void addEdge(int source, int target) {
        addVertex(source);
        addVertex(target);

        auto& neighbors = adjacency[source];

        if (find(neighbors.begin(), neighbors.end(), target)
            == neighbors.end()) {
            neighbors.push_back(target);
            ++edges;
        }
    }

    const map<int, vector<int>>& getAdjacency() const {
        return adjacency;
    }

    vector<int> vertices() const {
        vector<int> result;

        for (const auto& [vertex, neighbors] : adjacency) {
            result.push_back(vertex);
        }

        return result;
    }

    size_t vertexCount() const {
        return adjacency.size();
    }

    size_t edgeCount() const {
        return edges;
    }

    DirectedGraph transpose() const {
        DirectedGraph reversed;

        for (const auto& [vertex, neighbors] : adjacency) {
            reversed.addVertex(vertex);

            for (int neighbor : neighbors) {
                reversed.addEdge(neighbor, vertex);
            }
        }

        return reversed;
    }
};

class SCCEngine {
private:
    static void validate(const DirectedGraph& graph) {
        for (const auto& [vertex, neighbors] : graph.getAdjacency()) {
            unordered_set<int> unique;

            for (int neighbor : neighbors) {
                if (graph.getAdjacency().find(neighbor)
                    == graph.getAdjacency().end()) {
                    throw invalid_argument("Invalid graph destination.");
                }

                if (!unique.insert(neighbor).second) {
                    throw invalid_argument("Duplicate edge detected.");
                }
            }
        }
    }

    static SCCResult finalize(
        const string& algorithm,
        vector<vector<int>> components,
        size_t expectedVertices,
        chrono::steady_clock::time_point started
    ) {
        sort(
            components.begin(),
            components.end(),
            [](const auto& first, const auto& second) {
                return first.front() < second.front();
            }
        );

        SCCResult result;
        result.algorithm = algorithm;
        result.components = move(components);

        for (size_t index = 0;
             index < result.components.size();
             ++index) {

            for (int vertex : result.components[index]) {
                if (!result.componentOf.emplace(
                    vertex,
                    static_cast<int>(index)
                ).second) {
                    throw logic_error("Duplicate SCC assignment.");
                }
            }
        }

        if (result.componentOf.size() != expectedVertices) {
            throw logic_error("Incomplete SCC partition.");
        }

        const auto finished = chrono::steady_clock::now();

        result.executionTimeMs =
            chrono::duration<double, milli>(
                finished - started
            ).count();

        return result;
    }

public:
    static SCCResult kosaraju(const DirectedGraph& graph) {
        validate(graph);

        const auto started = chrono::steady_clock::now();

        const auto& adjacency = graph.getAdjacency();

        unordered_set<int> visited;
        vector<int> finishOrder;

        struct Frame {
            int vertex;
            bool exiting;
        };

        // First pass: finishing order.
        for (const auto& [root, neighbors] : adjacency) {
            if (visited.count(root)) continue;

            vector<Frame> stack;
            stack.push_back({root, false});

            while (!stack.empty()) {
                Frame frame = stack.back();
                stack.pop_back();

                if (frame.exiting) {
                    finishOrder.push_back(frame.vertex);
                    continue;
                }

                if (!visited.insert(frame.vertex).second) {
                    continue;
                }

                stack.push_back({frame.vertex, true});

                const auto& destinations = adjacency.at(frame.vertex);

                for (auto it = destinations.rbegin();
                     it != destinations.rend();
                     ++it) {

                    if (!visited.count(*it)) {
                        stack.push_back({*it, false});
                    }
                }
            }
        }

        // Second pass: transposed graph.
        DirectedGraph reversed = graph.transpose();

        visited.clear();

        vector<vector<int>> components;

        for (auto it = finishOrder.rbegin();
             it != finishOrder.rend();
             ++it) {

            int root = *it;

            if (visited.count(root)) continue;

            vector<int> component;
            vector<int> stack = {root};

            visited.insert(root);

            while (!stack.empty()) {
                int vertex = stack.back();
                stack.pop_back();

                component.push_back(vertex);

                const auto& neighbors =
                    reversed.getAdjacency().at(vertex);

                for (int neighbor : neighbors) {
                    if (visited.insert(neighbor).second) {
                        stack.push_back(neighbor);
                    }
                }
            }

            sort(component.begin(), component.end());
            components.push_back(move(component));
        }

        return finalize(
            "Kosaraju",
            move(components),
            graph.vertexCount(),
            started
        );
    }

    static SCCResult tarjan(const DirectedGraph& graph) {
        validate(graph);

        const auto started = chrono::steady_clock::now();

        const auto& adjacency = graph.getAdjacency();

        unordered_map<int, int> discovery;
        unordered_map<int, int> low;

        unordered_set<int> active;
        vector<int> componentStack;
        vector<vector<int>> components;

        struct Frame {
            int vertex;
            size_t nextIndex;
        };

        int timestamp = 0;

        for (const auto& [root, neighbors] : adjacency) {
            if (discovery.count(root)) continue;

            discovery[root] = timestamp;
            low[root] = timestamp;
            ++timestamp;

            active.insert(root);
            componentStack.push_back(root);

            vector<Frame> frames = {{root, 0}};

            while (!frames.empty()) {
                Frame& frame = frames.back();

                int vertex = frame.vertex;
                const auto& destinations = adjacency.at(vertex);

                if (frame.nextIndex < destinations.size()) {
                    int neighbor = destinations[frame.nextIndex];
                    ++frame.nextIndex;

                    if (!discovery.count(neighbor)) {
                        discovery[neighbor] = timestamp;
                        low[neighbor] = timestamp;
                        ++timestamp;

                        active.insert(neighbor);
                        componentStack.push_back(neighbor);

                        frames.push_back({neighbor, 0});
                    } else if (active.count(neighbor)) {
                        low[vertex] = min(
                            low[vertex],
                            discovery.at(neighbor)
                        );
                    }
                } else {
                    frames.pop_back();

                    // The child has finished. Propagate its low-link.
                    if (!frames.empty()) {
                        int parent = frames.back().vertex;

                        low[parent] = min(
                            low[parent],
                            low[vertex]
                        );
                    }

                    if (low[vertex] == discovery[vertex]) {
                        vector<int> component;

                        while (!componentStack.empty()) {
                            int member = componentStack.back();
                            componentStack.pop_back();

                            active.erase(member);
                            component.push_back(member);

                            if (member == vertex) break;
                        }

                        sort(component.begin(), component.end());
                        components.push_back(move(component));
                    }
                }
            }
        }

        return finalize(
            "Tarjan",
            move(components),
            graph.vertexCount(),
            started
        );
    }
};

class GovernanceEngine {
public:
    static void verify(
        const SCCResult& first,
        const SCCResult& second,
        const vector<int>& vertices
    ) {
        for (int source : vertices) {
            for (int target : vertices) {
                bool firstSame =
                    first.componentOf.at(source)
                    == first.componentOf.at(target);

                bool secondSame =
                    second.componentOf.at(source)
                    == second.componentOf.at(target);

                if (firstSame != secondSame) {
                    throw logic_error(
                        "Kosaraju and Tarjan disagree."
                    );
                }
            }
        }
    }

    static map<int, set<int>> buildCondensation(
        const DirectedGraph& graph,
        const SCCResult& result
    ) {
        map<int, set<int>> dag;

        for (size_t i = 0; i < result.components.size(); ++i) {
            dag[static_cast<int>(i)];
        }

        for (const auto& [source, neighbors] : graph.getAdjacency()) {
            int sourceComponent = result.componentOf.at(source);

            for (int target : neighbors) {
                int targetComponent = result.componentOf.at(target);

                if (sourceComponent != targetComponent) {
                    dag[sourceComponent].insert(targetComponent);
                }
            }
        }

        return dag;
    }

    static vector<int> topologicalSort(
        const map<int, set<int>>& dag
    ) {
        map<int, int> indegree;

        for (const auto& [vertex, neighbors] : dag) {
            indegree[vertex] = 0;
        }

        for (const auto& [vertex, neighbors] : dag) {
            for (int neighbor : neighbors) {
                ++indegree[neighbor];
            }
        }

        queue<int> ready;

        for (const auto& [vertex, degree] : indegree) {
            if (degree == 0) ready.push(vertex);
        }

        vector<int> order;

        while (!ready.empty()) {
            int vertex = ready.front();
            ready.pop();

            order.push_back(vertex);

            for (int neighbor : dag.at(vertex)) {
                --indegree[neighbor];

                if (indegree[neighbor] == 0) {
                    ready.push(neighbor);
                }
            }
        }

        if (order.size() != dag.size()) {
            throw logic_error("Condensation graph contains a cycle.");
        }

        return order;
    }
};

DirectedGraph buildExample() {
    DirectedGraph graph;

    for (int vertex = 0; vertex < 12; ++vertex) {
        graph.addVertex(vertex);
    }

    const vector<pair<int, int>> edges = {
        {0, 1},
        {1, 2}, {1, 4}, {1, 5},
        {2, 3}, {2, 6},
        {3, 2}, {3, 7},
        {4, 0}, {4, 5},
        {5, 6},
        {6, 5},
        {7, 3}, {7, 6},
        {8, 9},
        {9, 10},
        {10, 8},
        {11, 11}
    };

    for (const auto& [source, target] : edges) {
        graph.addEdge(source, target);
    }

    return graph;
}

void runTests() {
    DirectedGraph graph = buildExample();

    const vector<vector<int>> expected = {
        {0, 1, 4},
        {2, 3, 7},
        {5, 6},
        {8, 9, 10},
        {11}
    };

    SCCResult first = SCCEngine::kosaraju(graph);
    SCCResult second = SCCEngine::tarjan(graph);

    if (first.components != expected ||
        second.components != expected) {
        throw runtime_error("Main SCC test failed.");
    }

    GovernanceEngine::verify(
        first,
        second,
        graph.vertices()
    );

    // Empty graph.
    DirectedGraph empty;

    if (SCCEngine::tarjan(empty).components.size() != 0) {
        throw runtime_error("Empty graph test failed.");
    }

    // Isolated vertices.
    DirectedGraph isolated;

    isolated.addVertex(1);
    isolated.addVertex(2);
    isolated.addVertex(3);

    if (SCCEngine::kosaraju(isolated).components.size() != 3) {
        throw runtime_error("Isolated vertex test failed.");
    }

    // Self-loop.
    DirectedGraph selfLoop;
    selfLoop.addEdge(5, 5);

    if (SCCEngine::tarjan(selfLoop).components.size() != 1) {
        throw runtime_error("Self-loop test failed.");
    }

    // Large directed cycle.
    DirectedGraph largeCycle;

    constexpr int N = 100000;

    for (int i = 0; i < N; ++i) {
        largeCycle.addVertex(i);
    }

    for (int i = 0; i < N - 1; ++i) {
        largeCycle.addEdge(i, i + 1);
    }

    largeCycle.addEdge(N - 1, 0);

    if (SCCEngine::tarjan(largeCycle).components.size() != 1) {
        throw runtime_error("Large cycle test failed.");
    }

    cout << "All C++17 SCC tests passed.\n";
}

void printResult(const SCCResult& result) {
    cout << "\n" << result.algorithm << "\n";
    cout << "Components: " << result.components.size() << "\n";

    for (size_t i = 0; i < result.components.size(); ++i) {
        cout << "SCC " << i << ": ";

        for (int vertex : result.components[i]) {
            cout << vertex << " ";
        }

        cout << "\n";
    }

    cout << "Execution time: "
         << result.executionTimeMs
         << " ms\n";
}

int main() {
    try {
        runTests();

        DirectedGraph graph = buildExample();

        SCCResult kosaraju = SCCEngine::kosaraju(graph);
        SCCResult tarjan = SCCEngine::tarjan(graph);

        GovernanceEngine::verify(
            kosaraju,
            tarjan,
            graph.vertices()
        );

        printResult(kosaraju);
        printResult(tarjan);

        auto dag = GovernanceEngine::buildCondensation(
            graph,
            kosaraju
        );

        cout << "\nCONDENSATION DAG\n";

        for (const auto& [component, destinations] : dag) {
            cout << component << " -> ";

            for (int destination : destinations) {
                cout << destination << " ";
            }

            cout << "\n";
        }

        const auto order = GovernanceEngine::topologicalSort(dag);

        cout << "\nTopological order: ";

        for (int vertex : order) {
            cout << vertex << " ";
        }

        cout << "\n";

        cout << "\nAlgorithms agree: YES\n";
        cout << "Vertices: " << graph.vertexCount() << "\n";
        cout << "Edges: " << graph.edgeCount() << "\n";

    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
