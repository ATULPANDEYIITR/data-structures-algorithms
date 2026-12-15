import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStreamReader;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.StringTokenizer;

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

public class Main {

    private final int n;
    private final long[] weights;
    private final List<List<Integer>> adjacency;

    private final int[] parent;
    private final int[] depth;
    private final int[] order;

    private final long[] subtreeSum;
    private final long[] subtreeSize;
    private final long[] dpTake;
    private final long[] dpSkip;
    private final long[] distanceSum;

    private int orderSize = 0;

    public Main(int n, long[] weights) {
        this.n = n;
        this.weights = weights;

        adjacency = new ArrayList<>(n);

        for (int i = 0; i < n; i++) {
            adjacency.add(new ArrayList<>());
        }

        parent = new int[n];
        depth = new int[n];
        order = new int[n];

        subtreeSum = new long[n];
        subtreeSize = new long[n];
        dpTake = new long[n];
        dpSkip = new long[n];
        distanceSum = new long[n];

        Arrays.fill(parent, -1);
        Arrays.fill(subtreeSize, 1);
    }

    private void addEdge(int u, int v) {
        if (u < 0 || u >= n || v < 0 || v >= n) {
            throw new IllegalArgumentException("Invalid edge endpoint.");
        }

        if (u == v) {
            throw new IllegalArgumentException("Self-loops are not allowed.");
        }

        adjacency.get(u).add(v);
        adjacency.get(v).add(u);
    }

    private void buildOrder() {
        int[] stack = new int[n];
        int top = 0;

        parent[0] = 0;
        stack[top++] = 0;

        while (top > 0) {
            int u = stack[--top];
            order[orderSize++] = u;

            for (int v : adjacency.get(u)) {
                if (v == parent[u]) {
                    continue;
                }

                if (parent[v] != -1) {
                    throw new IllegalArgumentException(
                        "Input contains a cycle."
                    );
                }

                parent[v] = u;
                depth[v] = depth[u] + 1;
                stack[top++] = v;
            }
        }

        if (orderSize != n) {
            throw new IllegalArgumentException(
                "Input tree is disconnected."
            );
        }
    }

    private void calculateSubtreeAndIndependentSet() {
        for (int i = 0; i < n; i++) {
            subtreeSum[i] = weights[i];
            dpTake[i] = weights[i];
            dpSkip[i] = 0;
        }

        for (int i = orderSize - 1; i >= 0; i--) {
            int u = order[i];

            for (int v : adjacency.get(u)) {
                if (v == parent[u]) {
                    continue;
                }

                subtreeSum[u] += subtreeSum[v];
                subtreeSize[u] += subtreeSize[v];

                dpTake[u] += dpSkip[v];
                dpSkip[u] += Math.max(dpTake[v], dpSkip[v]);
            }
        }
    }

    private void calculateDistanceSums() {
        long rootDistanceSum = 0;

        for (int d : depth) {
            rootDistanceSum += d;
        }

        distanceSum[0] = rootDistanceSum;

        for (int i = 0; i < orderSize; i++) {
            int u = order[i];

            for (int v : adjacency.get(u)) {
                if (parent[v] == u) {
                    distanceSum[v] =
                        distanceSum[u] + n - 2 * subtreeSize[v];
                }
            }
        }
    }

    private int[] bfsFarthest(int start) {
        int[] dist = new int[n];
        Arrays.fill(dist, -1);

        ArrayDeque<Integer> queue = new ArrayDeque<>();
        queue.add(start);
        dist[start] = 0;

        int farthest = start;

        while (!queue.isEmpty()) {
            int u = queue.removeFirst();

            if (dist[u] > dist[farthest]) {
                farthest = u;
            }

            for (int v : adjacency.get(u)) {
                if (dist[v] == -1) {
                    dist[v] = dist[u] + 1;
                    queue.addLast(v);
                }
            }
        }

        return new int[]{farthest, dist[farthest]};
    }

    private int calculateDiameter() {
        int endpoint = bfsFarthest(0)[0];
        return bfsFarthest(endpoint)[1];
    }

    private void run() {
        buildOrder();
        calculateSubtreeAndIndependentSet();
        calculateDistanceSums();

        System.out.println("Subtree sums:");
        printArray(subtreeSum);

        System.out.println("Maximum weight independent set:");
        System.out.println(Math.max(dpTake[0], dpSkip[0]));

        System.out.println("Tree diameter:");
        System.out.println(calculateDiameter());

        System.out.println("Sum of distances:");
        printArray(distanceSum);
    }

    private static void printArray(long[] values) {
        StringBuilder result = new StringBuilder();

        for (int i = 0; i < values.length; i++) {
            if (i > 0) {
                result.append(' ');
            }

            result.append(values[i]);
        }

        System.out.println(result);
    }

    private static class FastScanner {
        private final BufferedReader reader;
        private StringTokenizer tokenizer;

        FastScanner() {
            reader = new BufferedReader(new InputStreamReader(System.in));
        }

        String next() throws IOException {
            while (tokenizer == null || !tokenizer.hasMoreTokens()) {
                String line = reader.readLine();

                if (line == null) {
                    return null;
                }

                tokenizer = new StringTokenizer(line);
            }

            return tokenizer.nextToken();
        }

        long nextLong() throws IOException {
            String token = next();

            if (token == null) {
                throw new IllegalArgumentException("Unexpected end of input.");
            }

            try {
                return Long.parseLong(token);
            } catch (NumberFormatException e) {
                throw new IllegalArgumentException("Invalid integer: " + token);
            }
        }
    }

    public static void main(String[] args) {
        try {
            FastScanner scanner = new FastScanner();

            long first = scanner.nextLong();

            if (first < 1 || first > 1_000_000) {
                throw new IllegalArgumentException(
                    "Node count must be between 1 and 1000000."
                );
            }

            int n = (int) first;

            long[] weights = new long[n];

            for (int i = 0; i < n; i++) {
                weights[i] = scanner.nextLong();
            }

            Main tree = new Main(n, weights);

            for (int i = 0; i < n - 1; i++) {
                long u = scanner.nextLong();
                long v = scanner.nextLong();

                if (u < 1 || u > n || v < 1 || v > n) {
                    throw new IllegalArgumentException(
                        "Invalid edge endpoint."
                    );
                }

                tree.addEdge((int) u - 1, (int) v - 1);
            }

            if (scanner.next() != null) {
                throw new IllegalArgumentException("Unexpected extra input.");
            }

            tree.run();

        } catch (IOException | IllegalArgumentException e) {
            System.err.println("Input error: " + e.getMessage());
            System.exit(1);
        }
    }
}
