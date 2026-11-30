#include <algorithm>
#include <cassert>
#include <iostream>
#include <numeric>
#include <stdexcept>
#include <string>
#include <unordered_map>
#include <unordered_set>
#include <vector>

using namespace std;

class DSUError : public runtime_error {
public:
    explicit DSUError(const string& message)
        : runtime_error(message) {}
};

class DisjointSet {
private:
    vector<int> parent;
    vector<int> rank;
    vector<int> componentSize;
    int components;

    void validate(int x) const {
        if (x < 0 || x >= static_cast<int>(parent.size())) {
            throw DSUError("Element index is outside the valid range.");
        }
    }

public:
    explicit DisjointSet(int n)
        : parent(n),
          rank(n, 0),
          componentSize(n, 1),
          components(n) {

        if (n < 0) {
            throw DSUError("Number of elements cannot be negative.");
        }

        iota(parent.begin(), parent.end(), 0);
    }

    int find(int x) {
        validate(x);

        int root = x;

        while (parent[root] != root) {
            root = parent[root];
        }

        // Iterative full path compression.
        while (x != root) {
            int next = parent[x];
            parent[x] = root;
            x = next;
        }

        return root;
    }

    bool unite(int a, int b) {
        int rootA = find(a);
        int rootB = find(b);

        if (rootA == rootB) {
            return false;
        }

        if (rank[rootA] < rank[rootB]) {
            swap(rootA, rootB);
        }

        parent[rootB] = rootA;
        componentSize[rootA] += componentSize[rootB];

        if (rank[rootA] == rank[rootB]) {
            rank[rootA]++;
        }

        components--;
        return true;
    }

    bool connected(int a, int b) {
        return find(a) == find(b);
    }

    int size(int x) {
        return componentSize[find(x)];
    }

    int count() const {
        return components;
    }

    vector<vector<int>> groups() {
        unordered_map<int, vector<int>> grouped;

        for (int i = 0; i < static_cast<int>(parent.size()); i++) {
            grouped[find(i)].push_back(i);
        }

        vector<vector<int>> result;

        for (auto& entry : grouped) {
            result.push_back(move(entry.second));
        }

        sort(result.begin(), result.end(),
             [](const vector<int>& a, const vector<int>& b) {
                 return a.front() < b.front();
             });

        return result;
    }

    bool validate() const {
        int roots = 0;

        for (int i = 0; i < static_cast<int>(parent.size()); i++) {
            if (parent[i] < 0 ||
                parent[i] >= static_cast<int>(parent.size())) {
                return false;
            }

            if (rank[i] < 0 || componentSize[i] < 1) {
                return false;
            }

            if (parent[i] == i) {
                roots++;
            }
        }

        return roots == components;
    }
};


struct Connection {
    int first;
    int second;
};

class NetworkGovernance {
private:
    DisjointSet dsu;
    vector<Connection> accepted;
    vector<Connection> redundant;

public:
    explicit NetworkGovernance(int computers)
        : dsu(computers) {}

    bool addConnection(int first, int second) {
        // Validate both endpoints before changing the graph.
        if (first < 0 || second < 0) {
            throw DSUError("Computer identifiers cannot be negative.");
        }

        bool merged = dsu.unite(first, second);

        if (merged) {
            accepted.push_back({first, second});
        } else {
            redundant.push_back({first, second});
        }

        return merged;
    }

    bool canCommunicate(int first, int second) {
        return dsu.connected(first, second);
    }

    int networkCount() const {
        return dsu.count();
    }

    int minimumConnectionsRequired() const {
        return max(0, dsu.count() - 1);
    }

    int componentSize(int computer) {
        return dsu.size(computer);
    }

    void printReport() {
        cout << "\nNETWORK CONNECTIVITY REPORT\n";
        cout << "---------------------------\n";

        cout << "Total computers: "
             << accepted.size() + redundant.size() + dsu.count()
             << "\n";

        cout << "Connected components: "
             << dsu.count() << "\n";

        cout << "Minimum additional connections: "
             << minimumConnectionsRequired() << "\n";

        cout << "\nConnected groups:\n";

        for (const auto& group : dsu.groups()) {
            cout << "{ ";

            for (int node : group) {
                cout << node << " ";
            }

            cout << "}\n";
        }

        cout << "\nRedundant connections:\n";

        for (const auto& edge : redundant) {
            cout << edge.first << " -- " << edge.second << "\n";
        }

        cout << "\nStructural validation: "
             << (dsu.validate() ? "PASSED" : "FAILED")
             << "\n";
    }
};


class GraphAlgorithms {
public:

    static int countProvinces(const vector<vector<int>>& matrix) {
        int n = static_cast<int>(matrix.size());

        for (const auto& row : matrix) {
            if (static_cast<int>(row.size()) != n) {
                throw DSUError("Adjacency matrix must be square.");
            }
        }

        DisjointSet dsu(n);

        for (int i = 0; i < n; i++) {
            for (int j = i + 1; j < n; j++) {
                if (matrix[i][j] == 1) {
                    dsu.unite(i, j);
                }
            }
        }

        return dsu.count();
    }

    static int countIslands(const vector<string>& grid) {
        if (grid.empty()) {
            return 0;
        }

        int rows = static_cast<int>(grid.size());
        int cols = static_cast<int>(grid[0].size());

        for (const auto& row : grid) {
            if (static_cast<int>(row.size()) != cols) {
                throw DSUError("Grid must be rectangular.");
            }

            for (char cell : row) {
                if (cell != '0' && cell != '1') {
                    throw DSUError("Grid cells must be 0 or 1.");
                }
            }
        }

        DisjointSet dsu(rows * cols);
        int landCount = 0;

        auto id = [cols](int r, int c) {
            return r * cols + c;
        };

        for (int r = 0; r < rows; r++) {
            for (int c = 0; c < cols; c++) {
                if (grid[r][c] != '1') {
                    continue;
                }

                landCount++;

                if (r > 0 && grid[r - 1][c] == '1') {
                    dsu.unite(id(r, c), id(r - 1, c));
                }

                if (c > 0 && grid[r][c - 1] == '1') {
                    dsu.unite(id(r, c), id(r, c - 1));
                }
            }
        }

        return landCount == 0
            ? 0
            : dsu.count() - (rows * cols - landCount);
    }

    static vector<int> redundantEdge(
        int n,
        const vector<Connection>& edges
    ) {
        DisjointSet dsu(n);

        for (const auto& edge : edges) {
            if (!dsu.unite(edge.first, edge.second)) {
                return {edge.first, edge.second};
            }
        }

        return {};
    }
};


void demonstrate() {
    cout << "DISJOINT SET UNION: C++17\n";
    cout << "=========================\n";

    NetworkGovernance network(8);

    vector<Connection> connections = {
        {0, 1},
        {1, 2},
        {3, 4},
        {5, 6},
        {2, 0},
        {6, 7},
        {2, 4}
    };

    for (const auto& edge : connections) {
        bool merged = network.addConnection(
            edge.first,
            edge.second
        );

        cout << edge.first << " -- " << edge.second
             << ": "
             << (merged ? "Components merged" : "Redundant edge")
             << "\n";
    }

    cout << "\n0 connected to 4: "
         << boolalpha << network.canCommunicate(0, 4) << "\n";

    cout << "0 connected to 7: "
         << network.canCommunicate(0, 7) << "\n";

    network.printReport();

    cout << "\nPROVINCE DETECTION\n";

    vector<vector<int>> matrix = {
        {1, 1, 0, 0},
        {1, 1, 0, 0},
        {0, 0, 1, 1},
        {0, 0, 1, 1}
    };

    cout << "Provinces: "
         << GraphAlgorithms::countProvinces(matrix)
         << "\n";

    cout << "\nISLAND DETECTION\n";

    vector<string> grid = {
        "11000",
        "11000",
        "00100",
        "00011"
    };

    cout << "Islands: "
         << GraphAlgorithms::countIslands(grid)
         << "\n";

    cout << "\nCYCLE DETECTION\n";

    vector<int> redundant = GraphAlgorithms::redundantEdge(
        4,
        {{0, 1}, {1, 2}, {2, 3}, {0, 3}}
    );

    if (!redundant.empty()) {
        cout << "Cycle-producing edge: "
             << redundant[0] << " -- " << redundant[1]
             << "\n";
    }
}


void runTests() {
    DisjointSet dsu(5);

    assert(dsu.count() == 5);
    assert(dsu.unite(0, 1));
    assert(dsu.unite(1, 2));
    assert(!dsu.unite(0, 2));
    assert(dsu.connected(0, 2));
    assert(!dsu.connected(0, 4));
    assert(dsu.size(1) == 3);
    assert(dsu.count() == 3);
    assert(dsu.validate());

    assert(GraphAlgorithms::countProvinces({
        {1, 1, 0},
        {1, 1, 0},
        {0, 0, 1}
    }) == 2);

    assert(GraphAlgorithms::countIslands({
        "110",
        "010",
        "001"
    }) == 2);

    bool exceptionThrown = false;

    try {
        dsu.find(100);
    } catch (const DSUError&) {
        exceptionThrown = true;
    }

    assert(exceptionThrown);

    cout << "\nAll C++17 tests passed.\n";
}


int main() {
    try {
        demonstrate();
        runTests();
    } catch (const exception& error) {
        cerr << "Execution error: " << error.what() << "\n";
        return 1;
    }

    return 0;
}
