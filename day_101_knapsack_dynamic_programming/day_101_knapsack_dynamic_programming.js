"use strict";

/*
 * Knapsack Dynamic Programming Engine
 *
 * Algorithms:
 * - 0/1 Knapsack
 * - Unbounded Knapsack
 * - Subset Sum
 * - Equal Partition
 * - Minimum Coin Change
 * - Coin Change Combinations
 *
 * Runtime: Node.js 18+
 * Dependencies: None
 */

const EventEmitter = require("node:events");
const assert = require("node:assert/strict");

const MAX_CAPACITY = 1_000_000;

class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = "ValidationError";
    }
}

class Item {
    constructor(id, weight, value) {
        if (typeof id !== "string" || !id.trim()) {
            throw new ValidationError("Item ID must be a non-empty string.");
        }

        validateInteger(weight, "Weight");
        validateInteger(value, "Value");

        if (weight <= 0) {
            throw new ValidationError("Weight must be positive.");
        }

        if (value < 0) {
            throw new ValidationError("Value cannot be negative.");
        }

        this.id = id;
        this.weight = weight;
        this.value = value;

        Object.freeze(this);
    }
}

function validateInteger(value, field) {
    if (!Number.isSafeInteger(value)) {
        throw new ValidationError(
            `${field} must be a safe integer.`
        );
    }
}

function validateCapacity(capacity) {
    validateInteger(capacity, "Capacity");

    if (capacity < 0 || capacity > MAX_CAPACITY) {
        throw new ValidationError(
            `Capacity must be between 0 and ${MAX_CAPACITY}.`
        );
    }
}

function validateItems(items) {
    if (!Array.isArray(items)) {
        throw new ValidationError("Items must be an array.");
    }

    const ids = new Set();

    for (const item of items) {
        if (!(item instanceof Item)) {
            throw new ValidationError("Invalid item object.");
        }

        if (ids.has(item.id)) {
            throw new ValidationError("Duplicate item IDs are not allowed.");
        }

        ids.add(item.id);
    }
}

function validateNumbers(numbers, allowZero = true) {
    if (!Array.isArray(numbers)) {
        throw new ValidationError("Input must be an array.");
    }

    for (const number of numbers) {
        validateInteger(number, "Array element");

        if (allowZero ? number < 0 : number <= 0) {
            throw new ValidationError(
                allowZero
                    ? "Values must be non-negative."
                    : "Values must be positive."
            );
        }
    }
}

class DynamicProgrammingEngine extends EventEmitter {

    constructor() {
        super();
        this.executionCount = 0;
    }

    publish(algorithm, result) {
        this.executionCount++;

        const event = Object.freeze({
            algorithm,
            execution: this.executionCount,
            timestamp: new Date().toISOString(),
            result
        });

        this.emit("completed", event);
        return event;
    }

    zeroOneKnapsack(items, capacity) {
        validateItems(items);
        validateCapacity(capacity);

        const n = items.length;

        const dp = Array.from(
            { length: n + 1 },
            () => new Array(capacity + 1).fill(0)
        );

        for (let i = 1; i <= n; i++) {
            const item = items[i - 1];

            for (let w = 0; w <= capacity; w++) {
                dp[i][w] = dp[i - 1][w];

                if (item.weight <= w) {
                    dp[i][w] = Math.max(
                        dp[i][w],
                        dp[i - 1][w - item.weight] + item.value
                    );
                }
            }
        }

        const selected = [];
        let remaining = capacity;

        for (let i = n; i > 0; i--) {
            if (dp[i][remaining] !== dp[i - 1][remaining]) {
                const item = items[i - 1];
                selected.push(item.id);
                remaining -= item.weight;
            }
        }

        selected.reverse();

        return this.publish("0/1 Knapsack", {
            maximumValue: dp[n][capacity],
            selectedItems: selected,
            totalWeight: selected.reduce(
                (sum, id) =>
                    sum + items.find(item => item.id === id).weight,
                0
            )
        });
    }

    unboundedKnapsack(items, capacity) {
        validateItems(items);
        validateCapacity(capacity);

        const dp = new Array(capacity + 1).fill(0);
        const choices = new Array(capacity + 1).fill(-1);

        for (let i = 0; i < items.length; i++) {
            const item = items[i];

            for (let w = item.weight; w <= capacity; w++) {
                const candidate = dp[w - item.weight] + item.value;

                if (candidate > dp[w]) {
                    dp[w] = candidate;
                    choices[w] = i;
                }
            }
        }

        const counts = {};
        let remaining = capacity;
        let totalWeight = 0;

        while (remaining > 0 && choices[remaining] !== -1) {
            const item = items[choices[remaining]];

            counts[item.id] = (counts[item.id] || 0) + 1;
            totalWeight += item.weight;
            remaining -= item.weight;
        }

        return this.publish("Unbounded Knapsack", {
            maximumValue: dp[capacity],
            counts,
            totalWeight
        });
    }

    subsetSum(numbers, target) {
        validateNumbers(numbers);
        validateCapacity(target);

        const dp = new Uint8Array(target + 1);
        dp[0] = 1;

        for (const number of numbers) {
            for (let sum = target; sum >= number; sum--) {
                if (dp[sum - number]) {
                    dp[sum] = 1;
                }
            }
        }

        return this.publish("Subset Sum", {
            target,
            possible: Boolean(dp[target])
        });
    }

    equalPartition(numbers) {
        validateNumbers(numbers);

        const total = numbers.reduce((sum, value) => sum + value, 0);

        if (!Number.isSafeInteger(total)) {
            throw new ValidationError("Total sum exceeds safe integer range.");
        }

        if (total % 2 !== 0) {
            return this.publish("Equal Partition", {
                possible: false,
                reason: "Total sum is odd."
            });
        }

        const target = total / 2;
        validateCapacity(target);

        const dp = new Uint8Array(target + 1);
        dp[0] = 1;

        for (const number of numbers) {
            for (let sum = target; sum >= number; sum--) {
                if (dp[sum - number]) {
                    dp[sum] = 1;
                }
            }
        }

        return this.publish("Equal Partition", {
            possible: Boolean(dp[target]),
            target
        });
    }

    minimumCoinChange(coins, amount) {
        validateNumbers(coins, false);
        validateCapacity(amount);

        if (new Set(coins).size !== coins.length) {
            throw new ValidationError("Coin denominations must be unique.");
        }

        const dp = new Array(amount + 1).fill(Infinity);
        dp[0] = 0;

        for (const coin of coins) {
            for (let value = coin; value <= amount; value++) {
                dp[value] = Math.min(
                    dp[value],
                    dp[value - coin] + 1
                );
            }
        }

        return this.publish("Minimum Coin Change", {
            amount,
            minimumCoins: Number.isFinite(dp[amount])
                ? dp[amount]
                : -1
        });
    }

    coinChangeCombinations(coins, amount) {
        validateNumbers(coins, false);
        validateCapacity(amount);

        if (new Set(coins).size !== coins.length) {
            throw new ValidationError("Coin denominations must be unique.");
        }

        const dp = new Array(amount + 1).fill(0n);
        dp[0] = 1n;

        for (const coin of coins) {
            for (let value = coin; value <= amount; value++) {
                dp[value] += dp[value - coin];
            }
        }

        return this.publish("Coin Change Combinations", {
            amount,
            combinations: dp[amount].toString()
        });
    }

    async executeBatch(tasks) {
        if (!Array.isArray(tasks)) {
            throw new ValidationError("Tasks must be an array.");
        }

        // Each task is independent. Results retain input order.
        return Promise.all(
            tasks.map(async task => {
                try {
                    return await Promise.resolve().then(task);
                } catch (error) {
                    return {
                        error: error.message,
                        name: error.name
                    };
                }
            })
        );
    }
}

async function main() {
    const engine = new DynamicProgrammingEngine();

    engine.on("completed", event => {
        console.log(
            `[${event.algorithm}] Execution ${event.execution} completed.`
        );
    });

    const items = [
        new Item("Laptop", 3, 2000),
        new Item("Camera", 2, 1500),
        new Item("Tablet", 1, 1000),
        new Item("Monitor", 4, 2500)
    ];

    console.log("\n0/1 Knapsack");
    console.log(engine.zeroOneKnapsack(items, 5));

    console.log("\nUnbounded Knapsack");
    console.log(engine.unboundedKnapsack(items, 5));

    console.log("\nSubset Sum");
    console.log(engine.subsetSum([3, 34, 4, 12, 5, 2], 9));

    console.log("\nEqual Partition");
    console.log(engine.equalPartition([1, 5, 11, 5]));

    console.log("\nMinimum Coin Change");
    console.log(engine.minimumCoinChange([1, 2, 5], 11));

    console.log("\nCoin Change Combinations");
    console.log(engine.coinChangeCombinations([1, 2, 5], 5));

    assert.equal(
        engine.subsetSum([3, 4, 5], 9).result.possible,
        true
    );

    assert.equal(
        engine.minimumCoinChange([2], 3).result.minimumCoins,
        -1
    );

    assert.equal(
        engine.coinChangeCombinations([1, 2, 5], 5)
            .result.combinations,
        "4"
    );

    assert.equal(
        engine.equalPartition([1, 5, 11, 5]).result.possible,
        true
    );

    assert.equal(
        engine.subsetSum([], 0).result.possible,
        true
    );

    assert.throws(
        () => engine.minimumCoinChange([0, 1], 5),
        ValidationError
    );

    assert.throws(
        () => engine.zeroOneKnapsack(
            [new Item("A", 1, 5), new Item("A", 2, 6)],
            3
        ),
        ValidationError
    );

    const batchResults = await engine.executeBatch([
        () => engine.subsetSum([2, 4, 6], 8),
        () => engine.minimumCoinChange([3, 5], 7),
        () => engine.equalPartition([1, 2, 3, 4])
    ]);

    console.log("\nAsynchronous batch results:");
    console.log(batchResults);

    console.log("\nAll JavaScript tests passed.");
}

main().catch(error => {
    console.error("Application failure:", error.message);
    process.exitCode = 1;
});
