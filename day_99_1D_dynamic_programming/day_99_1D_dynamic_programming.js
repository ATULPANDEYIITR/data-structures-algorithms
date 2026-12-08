
"use strict";

const { EventEmitter } = require("node:events");

class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = "ValidationError";
    }
}

function validateInteger(value, name, minimum = 0) {
    if (!Number.isSafeInteger(value) || value < minimum) {
        throw new ValidationError(
            `${name} must be a safe integer >= ${minimum}.`
        );
    }
}

function fibonacci(n) {
    validateInteger(n, "n");

    let previous = 0;
    let current = 1;

    for (let i = 0; i < n; i++) {
        [previous, current] = [current, previous + current];

        if (!Number.isSafeInteger(current)) {
            throw new RangeError("Fibonacci result exceeds safe integer range.");
        }
    }

    return previous;
}

function climbingStairs(n) {
    validateInteger(n, "n");

    let previous = 1;
    let current = 1;

    for (let i = 2; i <= n; i++) {
        [previous, current] = [current, previous + current];

        if (!Number.isSafeInteger(current)) {
            throw new RangeError("Result exceeds safe integer range.");
        }
    }

    return current;
}

function houseRobber(houses) {
    if (!Array.isArray(houses)) {
        throw new ValidationError("Houses must be an array.");
    }

    for (const value of houses) {
        validateInteger(value, "House value");
    }

    let previousTwo = 0;
    let previousOne = 0;

    for (const value of houses) {
        const current = Math.max(previousOne, previousTwo + value);
        previousTwo = previousOne;
        previousOne = current;
    }

    return previousOne;
}

function maximumNonAdjacentSum(values) {
    if (!Array.isArray(values)) {
        throw new ValidationError("Values must be an array.");
    }

    let previousTwo = 0;
    let previousOne = 0;

    for (const value of values) {
        if (!Number.isSafeInteger(value)) {
            throw new ValidationError("Values must be safe integers.");
        }

        const current = Math.max(previousOne, previousTwo + value);

        previousTwo = previousOne;
        previousOne = current;
    }

    return previousOne;
}

function minimumCoins(amount, denominations) {
    validateInteger(amount, "Amount");

    if (!Array.isArray(denominations) || denominations.length === 0) {
        throw new ValidationError("Denominations must be a non-empty array.");
    }

    const uniqueCoins = new Set();

    for (const coin of denominations) {
        validateInteger(coin, "Coin denomination", 1);
        uniqueCoins.add(coin);
    }

    const dp = new Array(amount + 1).fill(Infinity);
    dp[0] = 0;

    for (let current = 1; current <= amount; current++) {
        for (const coin of uniqueCoins) {
            if (coin <= current) {
                dp[current] = Math.min(
                    dp[current],
                    dp[current - coin] + 1
                );
            }
        }
    }

    return Number.isFinite(dp[amount]) ? dp[amount] : -1;
}

function rodCutting(prices, length) {
    validateInteger(length, "Length");

    if (!Array.isArray(prices) || prices.length < length) {
        throw new ValidationError("Insufficient rod prices.");
    }

    if (prices.some(price => !Number.isSafeInteger(price))) {
        throw new ValidationError("Prices must be safe integers.");
    }

    const dp = new Array(length + 1).fill(0);

    for (let current = 1; current <= length; current++) {
        let best = -Infinity;

        for (let cut = 1; cut <= current; cut++) {
            best = Math.max(
                best,
                prices[cut - 1] + dp[current - cut]
            );
        }

        dp[current] = best;
    }

    return dp[length];
}

class DynamicProgrammingService {
    #cache = new Map();
    #events = new EventEmitter();

    constructor() {
        this.#events.setMaxListeners(20);
    }

    onCalculation(listener) {
        this.#events.on("calculated", listener);

        return () => this.#events.off("calculated", listener);
    }

    async calculate(problem, input) {
        // Yield execution so callers can compose independent requests.
        await Promise.resolve();

        const key = JSON.stringify([problem, input]);

        if (this.#cache.has(key)) {
            return {
                result: this.#cache.get(key),
                cached: true
            };
        }

        const algorithms = {
            fibonacci: fibonacci,
            stairs: climbingStairs,
            robber: houseRobber,
            nonAdjacent: maximumNonAdjacentSum,
            coins: data => minimumCoins(data.amount, data.coins),
            rod: data => rodCutting(data.prices, data.length)
        };

        const algorithm = algorithms[problem];

        if (!algorithm) {
            throw new ValidationError("Unknown DP problem.");
        }

        const result = algorithm(input);

        this.#cache.set(key, result);

        this.#events.emit("calculated", {
            problem,
            result,
            timestamp: new Date().toISOString()
        });

        return { result, cached: false };
    }

    clearCache() {
        this.#cache.clear();
    }

    get cacheSize() {
        return this.#cache.size;
    }
}

async function runTests() {
    console.assert(fibonacci(10) === 55);
    console.assert(climbingStairs(5) === 8);
    console.assert(houseRobber([2, 7, 9, 3, 1]) === 12);
    console.assert(maximumNonAdjacentSum([3, 2, 7, 10]) === 13);
    console.assert(minimumCoins(11, [1, 2, 5]) === 3);
    console.assert(minimumCoins(3, [2]) === -1);
    console.assert(rodCutting([1, 5, 8, 9], 4) === 10);

    let failed = false;

    try {
        fibonacci(-1);
    } catch (error) {
        failed = error instanceof ValidationError;
    }

    console.assert(failed, "Negative input validation failed.");

    const service = new DynamicProgrammingService();
    let eventCount = 0;

    const unsubscribe = service.onCalculation(() => {
        eventCount++;
    });

    const first = await service.calculate("fibonacci", 12);
    const second = await service.calculate("fibonacci", 12);

    console.assert(first.result === 144);
    console.assert(first.cached === false);
    console.assert(second.cached === true);
    console.assert(eventCount === 1);

    unsubscribe();

    console.log("All JavaScript tests passed.");
}

async function main() {
    await runTests();

    const service = new DynamicProgrammingService();

    service.onCalculation(event => {
        console.log("Calculation event:", event);
    });

    const problems = [
        ["fibonacci", 15],
        ["stairs", 6],
        ["robber", [2, 7, 9, 3, 1]],
        ["nonAdjacent", [4, 1, 8, 3, 6]],
        ["coins", { amount: 27, coins: [1, 5, 10, 25] }],
        ["rod", { prices: [1, 5, 8, 9, 10], length: 5 }]
    ];

    const results = await Promise.all(
        problems.map(async ([problem, input]) => ({
            problem,
            ...(await service.calculate(problem, input))
        }))
    );

    console.table(results);
    console.log("Cache entries:", service.cacheSize);
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
