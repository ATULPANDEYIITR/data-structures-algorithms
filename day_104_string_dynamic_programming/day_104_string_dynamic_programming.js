"use strict";

/*
 * Interval Dynamic Programming Toolkit
 *
 * Implements:
 * 1. Matrix Chain Multiplication
 * 2. Burst Balloons
 * 3. Optimal Binary Search Tree
 * 4. Interval Partitioning
 *
 * Runtime: Node.js 18+
 */

const fs = require("node:fs");

function requirePositiveIntegers(values, name) {
    if (!Array.isArray(values) || values.length === 0) {
        throw new TypeError(`${name} must be a non-empty array.`);
    }

    for (const value of values) {
        if (!Number.isSafeInteger(value) || value <= 0) {
            throw new RangeError(`${name} must contain positive safe integers.`);
        }
    }
}

function matrixChainMultiplication(dimensions) {
    requirePositiveIntegers(dimensions, "Dimensions");

    if (dimensions.length < 2) {
        throw new RangeError("At least two dimensions are required.");
    }

    const n = dimensions.length - 1;
    const dp = Array.from({ length: n }, () => Array(n).fill(0n));
    const split = Array.from({ length: n }, () => Array(n).fill(-1));

    for (let length = 2; length <= n; length++) {
        for (let i = 0; i <= n - length; i++) {
            const j = i + length - 1;
            let best = null;

            for (let k = i; k < j; k++) {
                const cost =
                    dp[i][k] +
                    dp[k + 1][j] +
                    BigInt(dimensions[i]) *
                    BigInt(dimensions[k + 1]) *
                    BigInt(dimensions[j + 1]);

                if (best === null || cost < best) {
                    best = cost;
                    split[i][j] = k;
                }
            }

            dp[i][j] = best;
        }
    }

    function reconstruct(i, j) {
        if (i === j) return `A${i + 1}`;

        const k = split[i][j];

        return `(${reconstruct(i, k)} × ${reconstruct(k + 1, j)})`;
    }

    return {
        minimumCost: dp[0][n - 1].toString(),
        parenthesization: reconstruct(0, n - 1)
    };
}

function burstBalloons(values) {
    if (!Array.isArray(values)) {
        throw new TypeError("Balloons must be an array.");
    }

    for (const value of values) {
        if (!Number.isSafeInteger(value) || value < 0) {
            throw new RangeError("Balloon values must be non-negative safe integers.");
        }
    }

    const n = values.length;

    if (n === 0) {
        return { maximumCoins: "0", lastBalloons: [] };
    }

    const nums = [1, ...values, 1];

    const dp = Array.from(
        { length: n + 2 },
        () => Array(n + 2).fill(0n)
    );

    const choice = Array.from(
        { length: n + 2 },
        () => Array(n + 2).fill(-1)
    );

    for (let length = 1; length <= n; length++) {
        for (let left = 1; left <= n - length + 1; left++) {
            const right = left + length - 1;

            for (let k = left; k <= right; k++) {
                const coins =
                    dp[left][k - 1] +
                    dp[k + 1][right] +
                    BigInt(nums[left - 1]) *
                    BigInt(nums[k]) *
                    BigInt(nums[right + 1]);

                if (coins > dp[left][right]) {
                    dp[left][right] = coins;
                    choice[left][right] = k;
                }
            }
        }
    }

    const order = [];

    function reconstruct(left, right) {
        if (left > right) return;

        const k = choice[left][right];

        reconstruct(left, k - 1);
        reconstruct(k + 1, right);
        order.push(k - 1);
    }

    reconstruct(1, n);

    return {
        maximumCoins: dp[1][n].toString(),
        lastBalloons: order
    };
}

function optimalBST(keys, probabilities) {
    if (!Array.isArray(keys) || !Array.isArray(probabilities)) {
        throw new TypeError("Keys and probabilities must be arrays.");
    }

    const n = keys.length;

    if (n === 0 || probabilities.length !== n) {
        throw new RangeError("Keys and probabilities must have equal nonzero lengths.");
    }

    for (let i = 0; i < n; i++) {
        if (!Number.isSafeInteger(keys[i])) {
            throw new TypeError("Keys must be safe integers.");
        }

        if (i > 0 && keys[i] <= keys[i - 1]) {
            throw new RangeError("Keys must be strictly increasing.");
        }

        if (
            typeof probabilities[i] !== "number" ||
            !Number.isFinite(probabilities[i]) ||
            probabilities[i] < 0
        ) {
            throw new RangeError("Probabilities must be finite and non-negative.");
        }
    }

    const sum = probabilities.reduce((a, b) => a + b, 0);

    if (Math.abs(sum - 1) > 1e-9) {
        throw new RangeError("Probabilities must sum to 1.");
    }

    const dp = Array.from({ length: n }, () => Array(n).fill(0));
    const root = Array.from({ length: n }, () => Array(n).fill(-1));
    const prefix = [0];

    for (const p of probabilities) {
        prefix.push(prefix[prefix.length - 1] + p);
    }

    for (let length = 1; length <= n; length++) {
        for (let i = 0; i <= n - length; i++) {
            const j = i + length - 1;
            const weight = prefix[j + 1] - prefix[i];

            let best = Infinity;

            for (let r = i; r <= j; r++) {
                const left = r > i ? dp[i][r - 1] : 0;
                const right = r < j ? dp[r + 1][j] : 0;
                const cost = left + right + weight;

                if (cost < best) {
                    best = cost;
                    root[i][j] = r;
                }
            }

            dp[i][j] = best;
        }
    }

    function reconstruct(i, j) {
        if (i > j) return null;

        const r = root[i][j];

        return {
            key: keys[r],
            left: reconstruct(i, r - 1),
            right: reconstruct(r + 1, j)
        };
    }

    return {
        minimumExpectedCost: dp[0][n - 1],
        tree: reconstruct(0, n - 1),
        costModel: "Successful searches only; expected comparisons."
    };
}

function intervalPartitioning(intervals) {
    if (!Array.isArray(intervals)) {
        throw new TypeError("Intervals must be an array.");
    }

    const normalized = intervals.map((interval, index) => {
        if (!Array.isArray(interval) || interval.length !== 2) {
            throw new TypeError("Each interval must contain two boundaries.");
        }

        const [start, end] = interval;

        if (
            typeof start !== "number" ||
            typeof end !== "number" ||
            !Number.isFinite(start) ||
            !Number.isFinite(end) ||
            start >= end
        ) {
            throw new RangeError("Each interval must have finite start < end.");
        }

        return { start, end, index };
    });

    normalized.sort((a, b) =>
        a.start - b.start || a.end - b.end || a.index - b.index
    );

    // Binary min-heap: [endTime, resourceId].
    const heap = [];

    function push(item) {
        heap.push(item);

        let i = heap.length - 1;

        while (i > 0) {
            const parent = Math.floor((i - 1) / 2);

            if (heap[parent][0] <= heap[i][0]) break;

            [heap[parent], heap[i]] = [heap[i], heap[parent]];
            i = parent;
        }
    }

    function pop() {
        if (heap.length === 0) return null;

        const result = heap[0];
        const last = heap.pop();

        if (heap.length > 0) {
            heap[0] = last;
            let i = 0;

            while (true) {
                const left = 2 * i + 1;
                const right = left + 1;
                let smallest = i;

                if (
                    left < heap.length &&
                    heap[left][0] < heap[smallest][0]
                ) {
                    smallest = left;
                }

                if (
                    right < heap.length &&
                    heap[right][0] < heap[smallest][0]
                ) {
                    smallest = right;
                }

                if (smallest === i) break;

                [heap[i], heap[smallest]] = [heap[smallest], heap[i]];
                i = smallest;
            }
        }

        return result;
    }

    const assignments = Array(intervals.length).fill(-1);
    let resourceCount = 0;

    for (const interval of normalized) {
        let resourceId;

        if (heap.length > 0 && heap[0][0] <= interval.start) {
            resourceId = pop()[1];
        } else {
            resourceId = resourceCount++;
        }

        assignments[interval.index] = resourceId;
        push([interval.end, resourceId]);
    }

    return {
        minimumResources: resourceCount,
        assignments,
        intervalConvention: "[start, end)"
    };
}

function runDemo() {
    return {
        matrixChain: matrixChainMultiplication([40, 20, 30, 10, 30]),
        burstBalloons: burstBalloons([3, 1, 5, 8]),
        optimalBST: optimalBST(
            [10, 20, 30],
            [0.3, 0.2, 0.5]
        ),
        intervalPartitioning: intervalPartitioning([
            [1, 4],
            [2, 5],
            [7, 9],
            [3, 6],
            [5, 8]
        ])
    };
}

function main() {
    try {
        const inputPath = process.argv[2];
        let results;

        if (inputPath) {
            const data = JSON.parse(fs.readFileSync(inputPath, "utf8"));

            if (!data || typeof data !== "object" || Array.isArray(data)) {
                throw new TypeError("Input JSON must be an object.");
            }

            results = {};

            if ("matrix_dimensions" in data) {
                results.matrixChain =
                    matrixChainMultiplication(data.matrix_dimensions);
            }

            if ("balloons" in data) {
                results.burstBalloons = burstBalloons(data.balloons);
            }

            if ("keys" in data || "probabilities" in data) {
                if (!("keys" in data) || !("probabilities" in data)) {
                    throw new Error("Both keys and probabilities are required.");
                }

                results.optimalBST = optimalBST(
                    data.keys,
                    data.probabilities
                );
            }

            if ("intervals" in data) {
                results.intervalPartitioning =
                    intervalPartitioning(data.intervals);
            }

            if (Object.keys(results).length === 0) {
                throw new Error("No supported problem was supplied.");
            }
        } else {
            results = runDemo();
        }

        process.stdout.write(JSON.stringify(results, null, 2) + "\n");
    } catch (error) {
        process.stderr.write(`Error: ${error.message}\n`);
        process.exitCode = 1;
    }
}

if (require.main === module) {
    main();
}

module.exports = {
    matrixChainMultiplication,
    burstBalloons,
    optimalBST,
    intervalPartitioning
};
