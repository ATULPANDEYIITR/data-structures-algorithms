"use strict";

/*
 * Greedy Algorithms: Strategy Evaluation and Event-Driven Scheduling.
 *
 * Demonstrates:
 * 1. Activity selection.
 * 2. Fractional knapsack.
 * 3. Job scheduling.
 * 4. Greedy versus optimal coin change.
 * 5. Greedy set cover.
 * 6. Strategy validation and event-driven execution.
 *
 * Runtime: Node.js 18+
 */

const { EventEmitter } = require("node:events");
const assert = require("node:assert/strict");

class ValidationError extends Error {}
class StrategyError extends Error {}

function validateNumber(value, name, minimum = 0) {
    if (
        typeof value !== "number" ||
        !Number.isFinite(value) ||
        value < minimum
    ) {
        throw new ValidationError(`${name} must be a finite number >= ${minimum}.`);
    }
}

function validateName(name) {
    if (typeof name !== "string" || !name.trim()) {
        throw new ValidationError("A nonempty name is required.");
    }
}

class Activity {
    constructor(name, start, finish) {
        validateName(name);
        validateNumber(start, "start");
        validateNumber(finish, "finish");

        if (finish <= start) {
            throw new ValidationError("Finish must be greater than start.");
        }

        this.name = name;
        this.start = start;
        this.finish = finish;
        Object.freeze(this);
    }
}

class Item {
    constructor(name, value, weight) {
        validateName(name);
        validateNumber(value, "value");
        validateNumber(weight, "weight");

        if (weight === 0) {
            throw new ValidationError("Weight must be positive.");
        }

        this.name = name;
        this.value = value;
        this.weight = weight;
        Object.freeze(this);
    }

    get ratio() {
        return this.value / this.weight;
    }
}

class GreedyEngine extends EventEmitter {
    constructor() {
        super();
        this.metrics = new Map();
        this.executionHistory = [];
    }

    record(event, data) {
        this.metrics.set(
            event,
            (this.metrics.get(event) ?? 0) + 1
        );

        this.executionHistory.push({
            event,
            timestamp: new Date().toISOString(),
            data
        });

        this.emit(event, data);
    }

    execute(name, strategy, input) {
        validateName(name);

        if (typeof strategy !== "function") {
            throw new StrategyError("A valid strategy function is required.");
        }

        this.record("strategy:start", { name });

        try {
            const result = strategy(input);

            this.record("strategy:success", {
                name,
                result
            });

            return result;
        } catch (error) {
            this.record("strategy:failure", {
                name,
                message: error.message
            });

            throw error;
        }
    }

    report() {
        return {
            metrics: Object.fromEntries(this.metrics),
            history: [...this.executionHistory]
        };
    }
}

function activitySelection(activities) {
    if (!Array.isArray(activities)) {
        throw new ValidationError("Activities must be an array.");
    }

    const sorted = [...activities].sort(
        (a, b) =>
            a.finish - b.finish ||
            a.start - b.start ||
            a.name.localeCompare(b.name)
    );

    const selected = [];
    let lastFinish = -Infinity;

    for (const activity of sorted) {
        if (!(activity instanceof Activity)) {
            throw new ValidationError("Invalid activity object.");
        }

        if (activity.start >= lastFinish) {
            selected.push(activity);
            lastFinish = activity.finish;
        }
    }

    return selected;
}

function fractionalKnapsack(items, capacity) {
    validateNumber(capacity, "capacity");

    if (!Array.isArray(items)) {
        throw new ValidationError("Items must be an array.");
    }

    const ordered = [...items].sort((a, b) => b.ratio - a.ratio);

    let remaining = capacity;
    let totalValue = 0;
    let totalWeight = 0;

    const selected = [];

    for (const item of ordered) {
        if (!(item instanceof Item)) {
            throw new ValidationError("Invalid item.");
        }

        if (remaining === 0) break;

        const fraction = Math.min(1, remaining / item.weight);

        selected.push({
            name: item.name,
            fraction
        });

        totalValue += item.value * fraction;
        totalWeight += item.weight * fraction;
        remaining -= item.weight * fraction;
    }

    return {
        selected,
        totalValue,
        totalWeight,
        remainingCapacity: remaining
    };
}

function validateCoins(coins, amount) {
    validateNumber(amount, "amount");

    if (!Number.isSafeInteger(amount)) {
        throw new ValidationError("Amount must be a safe integer.");
    }

    if (
        !Array.isArray(coins) ||
        coins.length === 0 ||
        coins.some(
            coin =>
                !Number.isSafeInteger(coin) ||
                coin <= 0
        )
    ) {
        throw new ValidationError("Coins must be positive safe integers.");
    }

    if (new Set(coins).size !== coins.length) {
        throw new ValidationError("Duplicate denominations are not allowed.");
    }
}

function greedyCoinChange(coins, amount) {
    validateCoins(coins, amount);

    let remaining = amount;
    const result = [];

    const ordered = [...coins].sort((a, b) => b - a);

    for (const coin of ordered) {
        const count = Math.floor(remaining / coin);

        for (let i = 0; i < count; i++) {
            result.push(coin);
        }

        remaining %= coin;
    }

    if (remaining !== 0) {
        throw new StrategyError("Amount cannot be represented.");
    }

    return result;
}

function optimalCoinChange(coins, amount) {
    validateCoins(coins, amount);

    const dp = Array(amount + 1).fill(Infinity);
    const previous = Array(amount + 1).fill(-1);

    dp[0] = 0;

    for (let current = 1; current <= amount; current++) {
        for (const coin of coins) {
            if (coin <= current && dp[current - coin] + 1 < dp[current]) {
                dp[current] = dp[current - coin] + 1;
                previous[current] = coin;
            }
        }
    }

    if (!Number.isFinite(dp[amount])) return null;

    const result = [];
    let current = amount;

    while (current > 0) {
        const coin = previous[current];

        if (coin === -1) {
            throw new StrategyError("Invalid reconstruction state.");
        }

        result.push(coin);
        current -= coin;
    }

    return result;
}

function jobSequencing(jobs) {
    if (!Array.isArray(jobs)) {
        throw new ValidationError("Jobs must be an array.");
    }

    const ordered = [...jobs].sort(
        (a, b) => b.profit - a.profit
    );

    const maxDeadline = Math.max(
        0,
        ...ordered.map(job => {
            validateName(job.name);
            validateNumber(job.deadline, "deadline", 1);
            validateNumber(job.profit, "profit");

            if (!Number.isInteger(job.deadline)) {
                throw new ValidationError("Deadlines must be integers.");
            }

            return job.deadline;
        })
    );

    const slots = Array(maxDeadline + 1).fill(null);
    let totalProfit = 0;

    for (const job of ordered) {
        for (let slot = Math.min(job.deadline, maxDeadline); slot >= 1; slot--) {
            if (slots[slot] === null) {
                slots[slot] = job;
                totalProfit += job.profit;
                break;
            }
        }
    }

    return {
        schedule: slots.slice(1).filter(Boolean),
        totalProfit
    };
}

/*
 * Greedy set cover:
 * Select the set covering the greatest number of currently
 * uncovered elements per unit cost.
 *
 * This is an approximation algorithm, not an exact solver.
 */
function greedySetCover(universe, candidates) {
    if (!(universe instanceof Set) || !Array.isArray(candidates)) {
        throw new ValidationError("Invalid set-cover input.");
    }

    const uncovered = new Set(universe);
    const selected = [];
    const remaining = [...candidates];

    for (const candidate of remaining) {
        validateName(candidate.name);
        validateNumber(candidate.cost, "cost");

        if (candidate.cost === 0 || !(candidate.elements instanceof Set)) {
            throw new ValidationError("Each candidate needs a positive cost and a Set.");
        }

        for (const element of candidate.elements) {
            if (!universe.has(element)) {
                throw new ValidationError(
                    `Candidate ${candidate.name} contains an unknown element.`
                );
            }
        }
    }

    while (uncovered.size > 0) {
        let best = null;
        let bestRatio = 0;

        for (const candidate of remaining) {
            const coverage = [...candidate.elements].filter(
                element => uncovered.has(element)
            ).length;

            const ratio = coverage / candidate.cost;

            if (
                ratio > bestRatio ||
                (ratio === bestRatio && ratio > 0 &&
                    candidate.name.localeCompare(best?.name ?? "") < 0)
            ) {
                best = candidate;
                bestRatio = ratio;
            }
        }

        if (!best) {
            throw new StrategyError("The universe cannot be completely covered.");
        }

        selected.push(best);

        for (const element of best.elements) {
            uncovered.delete(element);
        }

        remaining.splice(remaining.indexOf(best), 1);
    }

    return {
        selected,
        totalCost: selected.reduce((sum, item) => sum + item.cost, 0)
    };
}

function demonstrate() {
    const engine = new GreedyEngine();

    engine.on("strategy:success", event => {
        console.log(`Completed strategy: ${event.name}`);
    });

    const activities = [
        new Activity("A", 1, 4),
        new Activity("B", 3, 5),
        new Activity("C", 0, 6),
        new Activity("D", 5, 7),
        new Activity("E", 8, 9),
        new Activity("F", 5, 9)
    ];

    const selected = engine.execute(
        "Activity Selection",
        activitySelection,
        activities
    );

    console.log("\nACTIVITY SELECTION");
    console.log(selected.map(a => a.name));

    const items = [
        new Item("Laptop", 600, 10),
        new Item("Camera", 500, 20),
        new Item("Tablet", 300, 15),
        new Item("Phone", 200, 5)
    ];

    const knapsack = engine.execute(
        "Fractional Knapsack",
        data => fractionalKnapsack(data.items, data.capacity),
        { items, capacity: 30 }
    );

    console.log("\nFRACTIONAL KNAPSACK");
    console.log(knapsack);

    console.log("\nCOIN CHANGE");
    console.log("Greedy:", greedyCoinChange([25, 10, 5, 1], 63));
    console.log("Counterexample greedy:", greedyCoinChange([1, 3, 4], 6));
    console.log("Counterexample optimal:", optimalCoinChange([1, 3, 4], 6));

    const jobs = [
        { name: "J1", deadline: 2, profit: 100 },
        { name: "J2", deadline: 1, profit: 19 },
        { name: "J3", deadline: 2, profit: 27 },
        { name: "J4", deadline: 1, profit: 25 },
        { name: "J5", deadline: 3, profit: 15 }
    ];

    console.log("\nJOB SEQUENCING");
    console.log(jobSequencing(jobs));

    const universe = new Set(["A", "B", "C", "D", "E"]);

    const coverage = greedySetCover(universe, [
        { name: "Team1", cost: 3, elements: new Set(["A", "B", "C"]) },
        { name: "Team2", cost: 2, elements: new Set(["C", "D"]) },
        { name: "Team3", cost: 2, elements: new Set(["D", "E"]) },
        { name: "Team4", cost: 5, elements: new Set(["A", "E"]) }
    ]);

    console.log("\nGREEDY SET COVER");
    console.log(coverage);

    console.log("\nEXECUTION METRICS");
    console.log(engine.report());
}

function runTests() {
    const activities = [
        new Activity("A", 1, 3),
        new Activity("B", 2, 5),
        new Activity("C", 3, 4)
    ];

    assert.deepEqual(
        activitySelection(activities).map(a => a.name),
        ["A", "C"]
    );

    const result = fractionalKnapsack(
        [new Item("A", 60, 10), new Item("B", 100, 20)],
        15
    );

    assert.equal(result.totalValue, 80);

    assert.equal(greedyCoinChange([1, 3, 4], 6).length, 3);
    assert.equal(optimalCoinChange([1, 3, 4], 6).length, 2);

    assert.throws(
        () => greedyCoinChange([4, 6], 5),
        StrategyError
    );

    assert.throws(
        () => fractionalKnapsack([new Item("A", 10, 2)], -1),
        ValidationError
    );

    const schedule = jobSequencing([
        { name: "A", deadline: 1, profit: 50 },
        { name: "B", deadline: 1, profit: 40 }
    ]);

    assert.equal(schedule.totalProfit, 50);

    const cover = greedySetCover(
        new Set([1, 2]),
        [
            { name: "A", cost: 1, elements: new Set([1]) },
            { name: "B", cost: 1, elements: new Set([2]) }
        ]
    );

    assert.equal(cover.selected.length, 2);

    console.log("\nAll JavaScript tests passed.");
}

try {
    demonstrate();
    runTests();
} catch (error) {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
}
