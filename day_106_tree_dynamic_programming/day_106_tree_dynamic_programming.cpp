#include <algorithm>
#include <cstdlib>
#include <iostream>
#include <limits>
#include <queue>
#include <stdexcept>
#include <vector>

using namespace std;

/*
 * Tree Dynamic Programming
 *
 * Features:
 * 1. Subtree sums.
 * 2. Maximum-weight independent set.
 * 3. Tree diameter.
 * 4. Rerooting DP for distance sums.
 *
 * Input:
 * n
 * w1 w2 ... wn
 * u1 v1
 * ...
 * u(n-1) v(n-1)
 *
 * Nodes are numbered from 1 to n.
 */

using ll = long long;

struct TreeDP {
    int n;
    vector<ll> weight;
    vector<vector<int>> adj;

    vector<int> parent;
    vector<int> depth;
    vector<int> order;

    vector<ll> subtreeSum;
    vector<ll> subtreeSize;
    vector<ll> dpTake;
    vector<ll> dpSkip;
    vector<ll> distanceSum;

    explicit TreeDP(int size)
        : n(size),
          weight(n),
          adj(n),
          parent(n, -1),
          depth(n, 0),
          subtreeSum(n, 0),
          subtreeSize(n, 1),
          dpTake(n, 0),
          dpSkip(n, 0),
          distanceSum(n, 0) {}

    void addEdge(int u, int v) {
        if (u < 0 || u >= n || v < 0 || v >= n) {
            throw invalid_argument("Invalid edge endpoint.");
        }

        if (u == v) {
            throw invalid_argument("Self-loops are not allowed.");
        }

        adj[u].push_back(v);
        adj[v].push_back(u);
    }

    void buildOrder() {
        parent[0] = 0;
        vector<int> stack = {0};

        while (!stack.empty()) {
            int u = stack.back();
            stack.pop_back();

            order.push_back(u);

            for (int v : adj[u]) {
                if (v == parent[u]) {
                    continue;
                }

                if (parent[v] != -1) {
                    throw invalid_argument("Input contains a cycle.");
                }

                parent[v] = u;
                depth[v] = depth[u] + 1;
                stack.push_back(v);
            }
        }

        if (static_cast<int>(order.size()) != n) {
            throw invalid_argument("Input tree is disconnected.");
        }
    }

    void calculateSubtreeAndIndependentSet() {
        for (int i = 0; i < n; ++i) {
            subtreeSum[i] = weight[i];
            dpTake[i] = weight[i];
            dpSkip[i] = 0;
        }

        for (int i = n - 1; i >= 0; --i) {
            int u = order[i];

            for (int v : adj[u]) {
                if (v == parent[u]) {
                    continue;
                }

                subtreeSum[u] += subtreeSum[v];
                subtreeSize[u] += subtreeSize[v];

                dpTake[u] += dpSkip[v];
                dpSkip[u] += max(dpTake[v], dpSkip[v]);
            }
        }
    }

    void calculateDistanceSums() {
        ll rootDistanceSum = 0;

        for (int d : depth) {
            rootDistanceSum += d;
        }

        distanceSum[0] = rootDistanceSum;

        for (int u : order) {
            for (int v : adj[u]) {
                if (parent[v] == u) {
                    distanceSum[v] =
                        distanceSum[u] + n - 2 * subtreeSize[v];
                }
            }
        }
    }

    pair<int, int> bfsFarthest(int start) const {
        vector<int> dist(n, -1);
        queue<int> q;

        q.push(start);
        dist[start] = 0;

        int farthest = start;

        while (!q.empty()) {
            int u = q.front();
            q.pop();

            if (dist[u] > dist[farthest]) {
                farthest = u;
            }

            for (int v : adj[u]) {
                if (dist[v] == -1) {
                    dist[v] = dist[u] + 1;
                    q.push(v);
                }
            }
        }

        return {farthest, dist[farthest]};
    }

    int diameter() const {
        int endpoint = bfsFarthest(0).first;
        return bfsFarthest(endpoint).second;
    }

    void run() {
        buildOrder();
        calculateSubtreeAndIndependentSet();
        calculateDistanceSums();

        cout << "Subtree sums:\n";

        for (ll x : subtreeSum) {
            cout << x << " ";
        }

        cout << "\nMaximum weight independent set:\n";
        cout << max(dpTake[0], dpSkip[0]) << "\n";

        cout << "Tree diameter:\n";
        cout << diameter() << "\n";

        cout << "Sum of distances:\n";

        for (ll x : distanceSum) {
            cout << x << " ";
        }

        cout << "\n";
    }
};

int main() {
    ios::sync_with_stdio(false);
    cin.tie(nullptr);

    try {
        int n;

        if (!(cin >> n)) {
            throw invalid_argument("Missing number of nodes.");
        }

        if (n < 1 || n > 1000000) {
            throw invalid_argument("Node count must be between 1 and 1000000.");
        }

        TreeDP tree(n);

        for (int i = 0; i < n; ++i) {
            if (!(cin >> tree.weight[i])) {
                throw invalid_argument("Missing node weight.");
            }
        }

        for (int i = 0; i < n - 1; ++i) {
            int u, v;

            if (!(cin >> u >> v)) {
                throw invalid_argument("Missing edge.");
            }

            tree.addEdge(u - 1, v - 1);
        }

        tree.run();

    } catch (const exception& e) {
        cerr << "Input error: " << e.what() << "\n";
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}
