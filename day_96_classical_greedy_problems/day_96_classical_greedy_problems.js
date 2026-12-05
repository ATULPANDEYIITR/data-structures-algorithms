'use strict';

/**
 * Classical Greedy Algorithms
 *
 * Node.js 18+
 * No external dependencies.
 *
 * Event-driven execution of:
 * 1. Activity Selection
 * 2. Fractional Knapsack
 * 3. Job Sequencing
 * 4. Interval Scheduling
 * 5. Minimum Railway Platforms
 */

const { EventEmitter } = require('node:events');
const assert = require('node:assert/strict');

class ValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = 'ValidationError';
    }
}

function requireFinite(value, name) {
    if (typeof value !== 'number' || !Number.isFinite(value)) {
        throw new ValidationError(`${name} must be a finite number.`);
    }
}

function validateRecords(records, type) {
    if (!Array.isArray(records)) {
        throw new ValidationError(`${type} input must be an array.`);
    }

    const ids = new Set();

    for (const record of records) {
        if (!record || typeof record !== 'object') {
            throw new ValidationError(`Invalid ${type} record.`);
        }

        if (typeof record.id !== 'string' || !record.id.trim()) {
            throw new ValidationError(`${type} ID must be non-empty.`);
        }

        if (ids.has(record.id)) {
            throw new ValidationError(`Duplicate ${type} ID: ${record.id}`);
        }

        ids.add(record.id);
    }
}

function validateActivities(activities) {
    validateRecords(activities, 'Activity');

    for (const activity of activities) {
        requireFinite(activity.start, 'Activity start');
        requireFinite(activity.finish, 'Activity finish');

        if (activity.start < 0 || activity.finish <= activity.start) {
            throw new ValidationError(
                `Invalid interval for ${activity.id}.`
            );
        }
    }
}

function validateItems(items) {
    validateRecords(items, 'Item');

    for (const item of items) {
        requireFinite(item.weight, 'Weight');
        requireFinite(item.value, 'Value');

        if (item.weight <= 0 || item.value < 0) {
            throw new ValidationError(`Invalid item ${item.id}.`);
        }
    }
}

function validateJobs(jobs) {
    validateRecords(jobs, 'Job');

    for (const job of jobs) {
        if (!Number.isSafeInteger(job.deadline) || job.deadline < 1) {
            throw new ValidationError(
                `Invalid deadline for ${job.id}.`
            );
        }

        requireFinite(job.profit, 'Profit');

        if (job.profit < 0) {
            throw new ValidationError(`Negative profit for ${job.id}.`);
        }
    }
}

function activitySelection(activities) {
    validateActivities(activities);

    const sorted = [...activities].sort(
        (a, b) =>
            a.finish - b.finish ||
            a.start - b.start ||
            a.id.localeCompare(b.id)
    );

    const selected = [];
    let lastFinish = -Infinity;

    for (const activity of sorted) {
        if (activity.start >= lastFinish) {
            selected.push(activity);
            lastFinish = activity.finish;
        }
    }

    return selected;
}

function intervalScheduling(intervals) {
    return activitySelection(intervals);
}

function fractionalKnapsack(items, capacity) {
    validateItems(items);
    requireFinite(capacity, 'Capacity');

    if (capacity < 0) {
        throw new ValidationError('Capacity cannot be negative.');
    }

    const sorted = [...items].sort((a, b) => {
        const difference =
            b.value / b.weight - a.value / a.weight;

        return difference ||
            a.id.localeCompare(b.id);
    });

    let remaining = capacity;
    let totalValue = 0;
    let totalWeight = 0;

    const selected = [];

    for (const item of sorted) {
        if (remaining <= 0) break;

        const fraction = Math.min(1, remaining / item.weight);
        const weight = item.weight * fraction;
        const value = item.value * fraction;

        selected.push({
            id: item.id,
            fraction,
            weight,
            value
        });

        remaining -= weight;
        totalWeight += weight;
        totalValue += value;
    }

    return {
        selected,
        totalWeight,
        totalValue
    };
}

/**
 * Latest-free-slot allocation using Disjoint Set Union.
 */
function jobSequencing(jobs) {
    validateJobs(jobs);

    if (jobs.length === 0) {
        return { assignments: [], totalProfit: 0 };
    }

    const maxDeadline = Math.min(
        jobs.length,
        Math.max(...jobs.map(job => job.deadline))
    );

    const parent = Array.from(
        { length: maxDeadline + 1 },
        (_, index) => index
    );

    function find(slot) {
        if (parent[slot] !== slot) {
            parent[slot] = find(parent[slot]);
        }
        return parent[slot];
    }

    function occupy(slot) {
        parent[slot] = find(slot - 1);
    }

    const sorted = [...jobs].sort(
        (a, b) =>
            b.profit - a.profit ||
            a.deadline - b.deadline ||
            a.id.localeCompare(b.id)
    );

    const assignments = [];
    let totalProfit = 0;

    for (const job of sorted) {
        const slot = find(Math.min(job.deadline, maxDeadline));

        if (slot > 0) {
            assignments.push({
                id: job.id,
                slot,
                profit: job.profit
            });

            totalProfit += job.profit;
            occupy(slot);
        }
    }

    assignments.sort((a, b) => a.slot - b.slot);

    return { assignments, totalProfit };
}

/**
 * Train events use integer minutes.
 * Overnight departure times are normalized to the next day.
 */
function minimumPlatforms(trains) {
    validateRecords(trains, 'Train');

    const events = [];

    for (const train of trains) {
        const { arrival, departure } = train;

        if (
            !Number.isSafeInteger(arrival) ||
            !Number.isSafeInteger(departure) ||
            arrival < 0 ||
            arrival >= 1440 ||
            departure < 0 ||
            departure >= 1440
        ) {
            throw new ValidationError(`Invalid time for ${train.id}.`);
        }

        if (arrival === departure) {
            throw new ValidationError(
                `Zero-duration journey: ${train.id}.`
            );
        }

        const normalizedDeparture =
            departure < arrival ? departure + 1440 : departure;

        events.push({
            time: arrival,
            change: 1,
            trainId: train.id
        });

        events.push({
            time: normalizedDeparture,
            change: -1,
            trainId: train.id
        });
    }

    events.sort(
        (a, b) =>
            a.time - b.time ||
            b.change - a.change ||
            a.trainId.localeCompare(b.trainId)
    );

    let current = 0;
    let maximum = 0;

    const timeline = [];

    for (const event of events) {
        current += event.change;

        if (current < 0) {
            throw new Error('Invalid platform occupancy.');
        }

        maximum = Math.max(maximum, current);

        timeline.push({
            ...event,
            occupiedPlatforms: current
        });
    }

    return { minimum: maximum, timeline };
}

class GreedyScheduler extends EventEmitter {
    constructor() {
        super();
        this.executionCount = 0;
        this.results = new Map();
        this.running = false;
    }

    async execute(name, operation) {
        if (this.running) {
            throw new Error('Concurrent execution is not permitted.');
        }

        if (typeof operation !== 'function') {
            throw new ValidationError('Operation must be a function.');
        }

        this.running = true;
        const executionId = ++this.executionCount;

        this.emit('started', { name, executionId });

        try {
            // Promise scheduling allows asynchronous orchestration.
            const result = await Promise.resolve().then(operation);

            this.results.set(name, result);

            this.emit('completed', {
                name,
                executionId,
                result
            });

            return result;
        } catch (error) {
            this.emit('failed', {
                name,
                executionId,
                message: error.message
            });

            throw error;
        } finally {
            this.running = false;
        }
    }

    getResult(name) {
        return this.results.get(name);
    }
}

async function runTests() {
    const activities = [
        { id: 'A1', start: 1, finish: 3 },
        { id: 'A2', start: 2, finish: 5 },
        { id: 'A3', start: 4, finish: 7 },
        { id: 'A4', start: 1, finish: 8 },
        { id: 'A5', start: 8, finish: 10 },
        { id: 'A6', start: 9, finish: 11 }
    ];

    assert.deepEqual(
        activitySelection(activities).map(a => a.id),
        ['A1', 'A3', 'A5']
    );

    const items = [
        { id: 'I1', weight: 10, value: 60 },
        { id: 'I2', weight: 20, value: 100 },
        { id: 'I3', weight: 30, value: 120 }
    ];

    const knapsack = fractionalKnapsack(items, 50);
    assert.ok(Math.abs(knapsack.totalValue - 240) < 1e-9);

    const jobs = [
        { id: 'J1', deadline: 2, profit: 100 },
        { id: 'J2', deadline: 1, profit: 19 },
        { id: 'J3', deadline: 2, profit: 27 },
        { id: 'J4', deadline: 1, profit: 25 },
        { id: 'J5', deadline: 3, profit: 15 }
    ];

    const schedule = jobSequencing(jobs);
    assert.equal(schedule.totalProfit, 142);

    const intervals = [
        { id: 'X1', start: 0, finish: 2 },
        { id: 'X2', start: 2, finish: 4 },
        { id: 'X3', start: 1, finish: 3 },
        { id: 'X4', start: 4, finish: 6 }
    ];

    assert.equal(intervalScheduling(intervals).length, 3);

    const trains = [
        { id: 'T1', arrival: 900, departure: 940 },
        { id: 'T2', arrival: 910, departure: 1200 },
        { id: 'T3', arrival: 950, departure: 1120 },
        { id: 'T4', arrival: 1100, departure: 1130 }
    ];

    assert.equal(minimumPlatforms(trains).minimum, 3);

    assert.equal(activitySelection([]).length, 0);
    assert.equal(fractionalKnapsack([], 0).totalValue, 0);
    assert.equal(jobSequencing([]).totalProfit, 0);
    assert.equal(minimumPlatforms([]).minimum, 0);

    assert.throws(
        () => fractionalKnapsack(items, -5),
        ValidationError
    );

    assert.throws(
        () => activitySelection([
            { id: 'D1', start: 1, finish: 2 },
            { id: 'D1', start: 3, finish: 4 }
        ]),
        ValidationError
    );

    console.log('All JavaScript tests passed.');
}

async function main() {
    const scheduler = new GreedyScheduler();

    scheduler.on('started', event => {
        console.log(`Started: ${event.name} #${event.executionId}`);
    });

    scheduler.on('completed', event => {
        console.log(`Completed: ${event.name}`);
    });

    scheduler.on('failed', event => {
        console.error(`Failed: ${event.name}: ${event.message}`);
    });

    const activities = [
        { id: 'A1', start: 1, finish: 3 },
        { id: 'A2', start: 2, finish: 5 },
        { id: 'A3', start: 4, finish: 7 },
        { id: 'A4', start: 1, finish: 8 },
        { id: 'A5', start: 8, finish: 10 },
        { id: 'A6', start: 9, finish: 11 }
    ];

    const items = [
        { id: 'I1', weight: 10, value: 60 },
        { id: 'I2', weight: 20, value: 100 },
        { id: 'I3', weight: 30, value: 120 }
    ];

    const jobs = [
        { id: 'J1', deadline: 2, profit: 100 },
        { id: 'J2', deadline: 1, profit: 19 },
        { id: 'J3', deadline: 2, profit: 27 },
        { id: 'J4', deadline: 1, profit: 25 },
        { id: 'J5', deadline: 3, profit: 15 }
    ];

    const intervals = [
        { id: 'X1', start: 0, finish: 2 },
        { id: 'X2', start: 2, finish: 4 },
        { id: 'X3', start: 1, finish: 3 },
        { id: 'X4', start: 4, finish: 6 }
    ];

    const trains = [
        { id: 'T1', arrival: 900, departure: 940 },
        { id: 'T2', arrival: 910, departure: 1200 },
        { id: 'T3', arrival: 950, departure: 1120 },
        { id: 'T4', arrival: 1100, departure: 1130 }
    ];

    console.log('\nCLASSICAL GREEDY ALGORITHMS\n');

    console.log(
        'Activity selection:',
        await scheduler.execute(
            'activities',
            () => activitySelection(activities)
        )
    );

    console.log(
        'Fractional knapsack:',
        await scheduler.execute(
            'knapsack',
            () => fractionalKnapsack(items, 50)
        )
    );

    console.log(
        'Job sequencing:',
        await scheduler.execute(
            'jobs',
            () => jobSequencing(jobs)
        )
    );

    console.log(
        'Interval scheduling:',
        await scheduler.execute(
            'intervals',
            () => intervalScheduling(intervals)
        )
    );

    console.log(
        'Minimum platforms:',
        await scheduler.execute(
            'platforms',
            () => minimumPlatforms(trains)
        )
    );

    await runTests();
}

main().catch(error => {
    console.error('Execution terminated:', error.message);
    process.exitCode = 1;
});
