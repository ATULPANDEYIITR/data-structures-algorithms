"use strict";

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

const fs = require("fs");

function parseInput(input) {
    const tokens = input.trim().split(/\s+/).filter(Boolean).map(Number);

    if (tokens.length === 0) {
        throw new Error("Input is empty.");
    }

    if (!tokens.every(Number.isSafeInteger)) {
        throw new Error("All input values must be safe integers.");
    }

    const n = tokens[0];

    if (n < 1) {
        throw new Error("The tree must contain at least one node.");
    }

    const expected = 1 + n + 2 * (n - 1);

    if (tokens.length !== expected) {
        throw new Error("Invalid input size.");
    }

    const weights = tokens.slice(1, n + 1);
    const adjacency = Array.from({ length: n }, () => []);

    let index = n + 1;

    for (let i = 0; i < n - 1; i++) {
        const u = tokens[index++] - 1;
        const v = tokens[index++] - 1;

        if (u < 0 || u >= n || v < 0 || v >= n) {
            throw new Error("Invalid node in edge.");
        }

        if (u === v) {
            throw new Error("Self-loops are not allowed.");
        }

        adjacency[u].push(v);
        adjacency[v].push(u);
    }

    return { n, weights, adjacency };
}

function buildOrder(adjacency) {
    const n = adjacency.length;
    const parent = new Int32Array(n).fill(-1);
    const depth = new Int32Array(n);
    const order = [];

    parent[0] = 0;

    const stack = [0];

    while (stack.length > 0) {
        const u = stack.pop();
        order.push(u);

        for (const v of adjacency[u]) {
            if (v === parent[u]) {
                continue;
            }

            if (parent[v] !== -1) {
                throw new Error("Input contains a cycle.");
            }

            parent[v] = u;
            depth[v] = depth[u] + 1;
            stack.push(v);
        }
    }

    if (order.length !== n) {
        throw new Error("Input tree is disconnected.");
    }

    return { parent, depth, order };
}

function bfsFarthest(start, adjacency) {
    const n = adjacency.length;
    const distances = new Int32Array(n).fill(-1);

    const queue = new Int32Array(n);
    let head = 0;
    let tail = 0;

    queue[tail++] = start;
    distances[start] = 0;

    let farthest = start;

    while (head < tail) {
        const u = queue[head++];

        if (distances[u] > distances[farthest]) {
            farthest = u;
        }

        for (const v of adjacency[u]) {
            if (distances[v] === -1) {
                distances[v] = distances[u] + 1;
                queue[tail++] = v;
            }
        }
    }

    return { farthest, distance: distances[farthest] };
}

function solve() {
    const { n, weights, adjacency } = parseInput(
        fs.readFileSync(0, "utf8")
    );

    const { parent, depth, order } = buildOrder(adjacency);

    // Subtree DP and independent set DP.
    const subtreeSum = [...weights];
    const subtreeSize = new Array(n).fill(1);

    const dpTake = [...weights];
    const dpSkip = new Array(n).fill(0);

    for (let i = order.length - 1; i >= 0; i--) {
        const u = order[i];

        for (const v of adjacency[u]) {
            if (v === parent[u]) {
                continue;
            }

            subtreeSum[u] += subtreeSum[v];
            subtreeSize[u] += subtreeSize[v];

            dpTake[u] += dpSkip[v];
            dpSkip[u] += Math.max(dpTake[v], dpSkip[v]);
        }
    }

    const maxIndependentSet = Math.max(dpTake[0], dpSkip[0]);

    // Rerooting DP.
    const distanceSum = new Array(n).fill(0);

    distanceSum[0] = depth.reduce((sum, value) => sum + value, 0);

    for (const u of order) {
        for (const v of adjacency[u]) {
            if (parent[v] === u) {
                distanceSum[v] =
                    distanceSum[u] + n - 2 * subtreeSize[v];
            }
        }
    }

    // Diameter.
    const first = bfsFarthest(0, adjacency);
    const second = bfsFarthest(first.farthest, adjacency);

    console.log("Subtree sums:");
    console.log(subtreeSum.join(" "));

    console.log("Maximum weight independent set:");
    console.log(maxIndependentSet);

    console.log("Tree diameter:");
    console.log(second.distance);

    console.log("Sum of distances:");
    console.log(distanceSum.join(" "));
}

try {
    solve();
} catch (error) {
    console.error(`Input error: ${error.message}`);
    process.exitCode = 1;
}
