"use strict";

/*
 * Dynamic Programming: Event-Driven Problem Solving
 *
 * Features:
 * - Memoization using Maps
 * - Tabulation using arrays
 * - State transition tracking
 * - Fibonacci computation
 * - Grid path counting
 * - 0/1 Knapsack
 * - Longest Common Subsequence
 * - Minimum coin change
 * - Longest Increasing Subsequence
 * - Asynchronous execution
 * - Input validation and error handling
 *
 * Runtime: Node.js 18+
 *
 * Execute:
 * node dynamic_programming.js
 */

const { performance } = require("node:perf_hooks");
const { EventEmitter } = require("node:events");
const assert = require("node:assert/strict");

class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = "ValidationError";
    }
}

class DynamicProgrammingEngine extends EventEmitter {
    constructor() {
        super();
        this.cache = new Map();
        this.statistics = {
            cacheHits: 0,
            cacheMisses: 0,
            stateTransitions: 0
        };
    }

    reset() {
        this.cache.clear();

        this.statistics = {
            cacheHits: 0,
            cacheMisses: 0,
            stateTransitions: 0
        };

        this.emit("reset");
    }

    getStatistics() {
        return Object.freeze({ ...this.statistics });
    }

    fibonacciMemoized(n) {
        validateInteger(n, "n", 0);

        const solve = (state) => {
            const key = `fibonacci:${state}`;

            if (this.cache.has(key)) {
                this.statistics.cacheHits++;
                this.emit("cacheHit", { state });
                return this.cache.get(key);
            }

            this.statistics.cacheMisses++;

            let result;

            if (state <= 1) {
                result = BigInt(state);
            } else {
                this.statistics.stateTransitions++;

                result =
                    solve(state - 1) +
                    solve(state - 2);
            }

            this.cache.set(key, result);

            this.emit("stateComputed", {
                state,
                result: result.toString()
            });

            return result;
        };

        return solve(n);
    }

    fibonacciTabulated(n) {
        validateInteger(n, "n", 0);

        if (n <= 1) {
            return BigInt(n);
        }

        const dp = Array(n + 1).fill(0n);
        dp[1] = 1n;

        for (let i = 2; i <= n; i++) {
            dp[i] = dp[i - 1] + dp[i - 2];

            this.emit("stateComputed", {
                state: i,
                result: dp[i].toString()
            });
        }

        return dp[n];
    }

    fibonacciOptimized(n) {
        validateInteger(n, "n", 0);

        let previous = 0n;
        let current = 1n;

        for (let i = 0; i < n; i++) {
            [previous, current] = [
                current,
                previous + current
            ];
        }

        return previous;
    }

    gridPaths(rows, columns) {
        validateInteger(rows, "rows", 1);
        validateInteger(columns, "columns", 1);

        const dp = Array(columns).fill(0n);
        dp[0] = 1n;

        for (let row = 0; row < rows; row++) {
            for (let column = 1; column < columns; column++) {
                dp[column] += dp[column - 1];
            }
        }

        return dp[columns - 1];
    }

    knapsack(items, capacity) {
        validateInteger(capacity, "capacity", 0);

        if (!Array.isArray(items)) {
            throw new ValidationError("Items must be an array.");
        }

        for (const item of items) {
            if (
                !item ||
                typeof item.name !== "string" ||
                item.name.trim() === "" ||
                !Number.isSafeInteger(item.weight) ||
                item.weight <= 0 ||
                !Number.isSafeInteger(item.value) ||
                item.value < 0
            ) {
                throw new ValidationError("Invalid knapsack item.");
            }
        }

        const dp = Array.from(
            { length: items.length + 1 },
            () => Array(capacity + 1).fill(0)
        );

        for (let i = 1; i <= items.length; i++) {
            const item = items[i - 1];

            for (let w = 0; w <= capacity; w++) {
                dp[i][w] = dp[i - 1][w];

                if (item.weight <= w) {
                    const candidate =
                        dp[i - 1][w - item.weight] +
                        item.value;

                    dp[i][w] = Math.max(
                        dp[i][w],
                        candidate
                    );
                }
            }
        }

        const selected = [];
        let remaining = capacity;

        for (let i = items.length; i > 0; i--) {
            if (dp[i][remaining] !== dp[i - 1][remaining]) {
                selected.push(items[i - 1]);
                remaining -= items[i - 1].weight;
            }
        }

        selected.reverse();

        return Object.freeze({
            maximumValue: dp[items.length][capacity],
            selectedItems: selected.map(item => item.name),
            totalWeight: selected.reduce(
                (total, item) => total + item.weight,
                0
            )
        });
    }

    longestCommonSubsequence(first, second) {
        if (
            typeof first !== "string" ||
            typeof second !== "string"
        ) {
            throw new ValidationError("Both inputs must be strings.");
        }

        const a = Array.from(first);
        const b = Array.from(second);

        const m = a.length;
        const n = b.length;

        const dp = Array.from(
            { length: m + 1 },
            () => Array(n + 1).fill(0)
        );

        for (let i = 1; i <= m; i++) {
            for (let j = 1; j <= n; j++) {
                if (a[i - 1] === b[j - 1]) {
                    dp[i][j] = dp[i - 1][j - 1] + 1;
                } else {
                    dp[i][j] = Math.max(
                        dp[i - 1][j],
                        dp[i][j - 1]
                    );
                }
            }
        }

        const result = [];
        let i = m;
        let j = n;

        while (i > 0 && j > 0) {
            if (a[i - 1] === b[j - 1]) {
                result.push(a[i - 1]);
                i--;
                j--;
            } else if (dp[i - 1][j] >= dp[i][j - 1]) {
                i--;
            } else {
                j--;
            }
        }

        result.reverse();

        return {
            length: dp[m][n],
            sequence: result.join("")
        };
    }

    minimumCoinChange(coins, amount) {
        validateInteger(amount, "amount", 0);

        if (!Array.isArray(coins) || coins.length === 0) {
            if (amount === 0) {
                return { count: 0, selectedCoins: [] };
            }

            throw new ValidationError("Coin denominations are required.");
        }

        if (
            coins.some(
                coin => !Number.isSafeInteger(coin) || coin <= 0
            )
        ) {
            throw new ValidationError(
                "Coin values must be positive safe integers."
            );
        }

        const dp = Array(amount + 1).fill(Infinity);
        const parent = Array(amount + 1).fill(-1);

        dp[0] = 0;

        for (let value = 1; value <= amount; value++) {
            for (const coin of coins) {
                if (
                    coin <= value &&
                    dp[value - coin] + 1 < dp[value]
                ) {
                    dp[value] = dp[value - coin] + 1;
                    parent[value] = coin;
                }
            }
        }

        if (!Number.isFinite(dp[amount])) {
            return { count: -1, selectedCoins: [] };
        }

        const selectedCoins = [];
        let remaining = amount;

        while (remaining > 0) {
            const coin = parent[remaining];

            if (coin === -1) {
                throw new Error("Invalid reconstruction state.");
            }

            selectedCoins.push(coin);
            remaining -= coin;
        }

        return {
            count: dp[amount],
            selectedCoins
        };
    }

    longestIncreasingSubsequence(numbers) {
        if (
            !Array.isArray(numbers) ||
            numbers.some(
                value => !Number.isSafeInteger(value)
            )
        ) {
            throw new ValidationError(
                "Input must be an array of safe integers."
            );
        }

        if (numbers.length === 0) {
            return [];
        }

        const tails = [];
        const tailIndices = [];
        const previous = Array(numbers.length).fill(-1);

        for (let i = 0; i < numbers.length; i++) {
            const value = numbers[i];

            let left = 0;
            let right = tails.length;

            while (left < right) {
                const middle = Math.floor((left + right) / 2);

                if (tails[middle] < value) {
                    left = middle + 1;
                } else {
                    right = middle;
                }
            }

            if (left > 0) {
                previous[i] = tailIndices[left - 1];
            }

            tails[left] = value;
            tailIndices[left] = i;
        }

        const result = [];
        let current = tailIndices[tails.length - 1];

        while (current !== -1) {
            result.push(numbers[current]);
            current = previous[current];
        }

        return result.reverse();
    }
}

function validateInteger(value, name, minimum) {
    if (!Number.isSafeInteger(value) || value < minimum) {
        throw new ValidationError(
            `${name} must be a safe integer >= ${minimum}.`
        );
    }
}

async function executeTask(name, operation) {
    const start = performance.now();

    try {
        const result = await Promise.resolve().then(operation);

        return {
            name,
            status: "SUCCESS",
            result,
            elapsedMilliseconds: Number(
                (performance.now() - start).toFixed(4)
            )
        };
    } catch (error) {
        return {
            name,
            status: "FAILED",
            error: error.message,
            elapsedMilliseconds: Number(
                (performance.now() - start).toFixed(4)
            )
        };
    }
}

async function runTests(engine) {
    assert.equal(engine.fibonacciMemoized(0), 0n);
    assert.equal(engine.fibonacciMemoized(10), 55n);
    assert.equal(engine.fibonacciTabulated(20), 6765n);
    assert.equal(engine.fibonacciOptimized(50), 12586269025n);

    assert.equal(engine.gridPaths(3, 3), 6n);

    const result = engine.knapsack(
        [
            { name: "Laptop", weight: 3, value: 40 },
            { name: "Camera", weight: 2, value: 50 },
            { name: "Book", weight: 1, value: 20 }
        ],
        3
    );

    assert.equal(result.maximumValue, 70);

    const lcs = engine.longestCommonSubsequence(
        "ABCBDAB",
        "BDCABA"
    );

    assert.equal(lcs.length, 4);
    assert.equal(Array.from(lcs.sequence).length, 4);

    const coins = engine.minimumCoinChange([1, 3, 4], 6);
    assert.equal(coins.count, 2);

    const lis = engine.longestIncreasingSubsequence(
        [10, 9, 2, 5, 3, 7, 101, 18]
    );

    assert.deepEqual(lis, [2, 3, 7, 18]);

    assert.throws(
        () => engine.fibonacciMemoized(-1),
        ValidationError
    );

    assert.throws(
        () => engine.gridPaths(0, 3),
        ValidationError
    );

    assert.deepEqual(
        engine.minimumCoinChange([2], 3),
        { count: -1, selectedCoins: [] }
    );

    return "All tests passed.";
}

async function main() {
    const engine = new DynamicProgrammingEngine();

    engine.on("cacheHit", event => {
        console.log(`Cache hit: Fibonacci(${event.state})`);
    });

    engine.on("stateComputed", event => {
        if (event.state <= 3) {
            console.log(
                `Computed state ${event.state}: ${event.result}`
            );
        }
    });

    engine.on("reset", () => {
        console.log("Memoization cache cleared.");
    });

    console.log("DYNAMIC PROGRAMMING ENGINE");
    console.log("==========================");

    const tasks = [
        executeTask("Fibonacci memoization", () => {
            engine.reset();
            return engine.fibonacciMemoized(40).toString();
        }),

        executeTask("Fibonacci tabulation", () => {
            return engine.fibonacciTabulated(40).toString();
        }),

        executeTask("Grid paths", () => {
            return engine.gridPaths(10, 10).toString();
        }),

        executeTask("0/1 Knapsack", () => {
            return engine.knapsack(
                [
                    { name: "Laptop", weight: 3, value: 40 },
                    { name: "Camera", weight: 2, value: 50 },
                    { name: "Book", weight: 1, value: 20 },
                    { name: "Tablet", weight: 4, value: 70 }
                ],
                5
            );
        }),

        executeTask("Longest Common Subsequence", () => {
            return engine.longestCommonSubsequence(
                "ABCBDAB",
                "BDCABA"
            );
        }),

        executeTask("Minimum Coin Change", () => {
            return engine.minimumCoinChange(
                [1, 3, 4], 6
            );
        }),

        executeTask("Longest Increasing Subsequence", () => {
            return engine.longestIncreasingSubsequence(
                [10, 9, 2, 5, 3, 7, 101, 18]
            );
        })
    ];

    const results = await Promise.all(tasks);

    console.log("\nTask Results");

    for (const result of results) {
        console.log(JSON.stringify(result));
    }

    console.log("\nMemoization Statistics");
    console.log(engine.getStatistics());

    console.log("\nValidation");
    console.log(await runTests(engine));

    console.log("\nComplexity Reference");
    console.log("Memoization: O(number of unique states)");
    console.log("Tabulation: O(number of states and transitions)");
    console.log("Grid paths: O(rows * columns)");
    console.log("0/1 Knapsack: O(items * capacity)");
    console.log("LCS: O(m * n)");
    console.log("Coin change: O(amount * denominations)");
    console.log("LIS: O(n log n)");
}

main().catch(error => {
    console.error("Application failure:", error.message);
    process.exitCode = 1;
});
