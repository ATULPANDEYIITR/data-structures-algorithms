"use strict";

/*
 * Advanced Greedy Algorithms
 *
 * Event-driven optimization engine for:
 * - Huffman coding
 * - Interval merging
 * - Resource allocation
 * - Deadline scheduling
 * - Activity selection
 *
 * Runtime: Node.js 18+
 * Dependencies: Node.js standard library only.
 */

const { EventEmitter } = require("node:events");
const fs = require("node:fs/promises");
const crypto = require("node:crypto");

class ValidationError extends Error {}
class OptimizationError extends Error {}

function requireFinite(value, name, minimum = 0) {
    if (
        typeof value !== "number" ||
        !Number.isFinite(value) ||
        value < minimum
    ) {
        throw new ValidationError(
            `${name} must be a finite number >= ${minimum}.`
        );
    }
}

function validateInterval(interval) {
    if (
        !interval ||
        !Number.isFinite(interval.start) ||
        !Number.isFinite(interval.end) ||
        interval.start > interval.end
    ) {
        throw new ValidationError("Invalid interval.");
    }
}

class MinHeap {
    constructor(compare) {
        this.items = [];
        this.compare = compare;
    }

    get size() {
        return this.items.length;
    }

    push(value) {
        const items = this.items;
        items.push(value);

        let index = items.length - 1;

        while (index > 0) {
            const parent = Math.floor((index - 1) / 2);

            if (this.compare(items[index], items[parent]) >= 0) {
                break;
            }

            [items[index], items[parent]] =
                [items[parent], items[index]];

            index = parent;
        }
    }

    pop() {
        if (this.size === 0) {
            throw new OptimizationError("Heap is empty.");
        }

        const root = this.items[0];
        const last = this.items.pop();

        if (this.size > 0) {
            this.items[0] = last;
            this.siftDown(0);
        }

        return root;
    }

    siftDown(index) {
        const items = this.items;

        while (true) {
            const left = index * 2 + 1;
            const right = left + 1;
            let smallest = index;

            if (
                left < items.length &&
                this.compare(items[left], items[smallest]) < 0
            ) {
                smallest = left;
            }

            if (
                right < items.length &&
                this.compare(items[right], items[smallest]) < 0
            ) {
                smallest = right;
            }

            if (smallest === index) {
                break;
            }

            [items[index], items[smallest]] =
                [items[smallest], items[index]];

            index = smallest;
        }
    }
}

class HuffmanCodec {
    constructor() {
        this.codes = new Map();
        this.root = null;
    }

    build(text) {
        if (typeof text !== "string" || text.length === 0) {
            throw new ValidationError("Non-empty text is required.");
        }

        const frequencies = new Map();

        for (const character of text) {
            frequencies.set(
                character,
                (frequencies.get(character) || 0) + 1
            );
        }

        let sequence = 0;

        const heap = new MinHeap((a, b) =>
            a.frequency - b.frequency || a.order - b.order
        );

        for (const [character, frequency] of frequencies) {
            heap.push({
                character,
                frequency,
                left: null,
                right: null,
                order: sequence++
            });
        }

        while (heap.size > 1) {
            const left = heap.pop();
            const right = heap.pop();

            heap.push({
                character: null,
                frequency: left.frequency + right.frequency,
                left,
                right,
                order: sequence++
            });
        }

        this.root = heap.pop();
        this.codes.clear();

        const visit = (node, prefix) => {
            if (node.character !== null) {
                this.codes.set(node.character, prefix || "0");
                return;
            }

            visit(node.left, prefix + "0");
            visit(node.right, prefix + "1");
        };

        visit(this.root, "");
        return new Map(this.codes);
    }

    encode(text) {
        if (!this.root) {
            throw new OptimizationError("Huffman tree not initialized.");
        }

        let output = "";

        for (const character of text) {
            const code = this.codes.get(character);

            if (code === undefined) {
                throw new ValidationError(
                    `Unknown character: ${character}`
                );
            }

            output += code;
        }

        return output;
    }

    decode(bits) {
        if (!this.root) {
            throw new OptimizationError("Huffman tree not initialized.");
        }

        if (!/^[01]*$/.test(bits)) {
            throw new ValidationError("Invalid binary sequence.");
        }

        if (this.root.character !== null) {
            if (!/^0*$/.test(bits)) {
                throw new ValidationError("Invalid single-character code.");
            }
            return this.root.character.repeat(bits.length);
        }

        let node = this.root;
        let result = "";

        for (const bit of bits) {
            node = bit === "0" ? node.left : node.right;

            if (!node) {
                throw new ValidationError("Invalid Huffman path.");
            }

            if (node.character !== null) {
                result += node.character;
                node = this.root;
            }
        }

        if (node !== this.root) {
            throw new ValidationError("Incomplete Huffman sequence.");
        }

        return result;
    }
}

function mergeIntervals(intervals) {
    intervals.forEach(validateInterval);

    const ordered = [...intervals].sort(
        (a, b) => a.start - b.start || a.end - b.end
    );

    const merged = [];

    for (const current of ordered) {
        const previous = merged[merged.length - 1];

        if (!previous || current.start > previous.end) {
            merged.push({ ...current });
        } else {
            previous.end = Math.max(previous.end, current.end);
        }
    }

    return merged;
}

function selectActivities(intervals) {
    intervals.forEach(validateInterval);

    const ordered = [...intervals].sort(
        (a, b) => a.end - b.end || a.start - b.start
    );

    const selected = [];
    let lastEnd = -Infinity;

    for (const activity of ordered) {
        if (activity.start >= lastEnd) {
            selected.push({ ...activity });
            lastEnd = activity.end;
        }
    }

    return selected;
}

function allocateResources(resources, capacity) {
    requireFinite(capacity, "Capacity");

    const identifiers = new Set();

    for (const resource of resources) {
        if (
            !resource ||
            typeof resource.id !== "string" ||
            !resource.id.trim()
        ) {
            throw new ValidationError("Resource ID is required.");
        }

        if (identifiers.has(resource.id)) {
            throw new ValidationError("Duplicate resource ID.");
        }

        identifiers.add(resource.id);

        requireFinite(resource.capacity, "Resource capacity");
        requireFinite(resource.value, "Resource value");
    }

    const ordered = [...resources].sort((a, b) => {
        const densityB = b.value / b.capacity;
        const densityA = a.value / a.capacity;

        return densityB - densityA || a.id.localeCompare(b.id);
    });

    let remaining = capacity;
    let totalValue = 0;

    const allocations = [];

    for (const resource of ordered) {
        if (remaining <= 0) break;

        const amount = Math.min(remaining, resource.capacity);
        const value = amount * resource.value / resource.capacity;

        allocations.push({
            resourceId: resource.id,
            amount,
            value
        });

        totalValue += value;
        remaining -= amount;
    }

    return {
        allocations,
        usedCapacity: capacity - remaining,
        totalValue
    };
}

function scheduleJobs(jobs) {
    const identifiers = new Set();

    for (const job of jobs) {
        if (
            !job ||
            typeof job.id !== "string" ||
            !job.id.trim() ||
            !Number.isSafeInteger(job.deadline) ||
            job.deadline < 1 ||
            !Number.isFinite(job.profit) ||
            job.profit < 0
        ) {
            throw new ValidationError("Invalid job.");
        }

        if (identifiers.has(job.id)) {
            throw new ValidationError("Duplicate job ID.");
        }

        identifiers.add(job.id);
    }

    if (jobs.length === 0) {
        return { slots: [], totalProfit: 0 };
    }

    const maxDeadline = Math.min(
        jobs.length,
        Math.max(...jobs.map(job => job.deadline))
    );

    const parent = Array.from(
        { length: maxDeadline + 1 },
        (_, index) => index
    );

    const find = slot => {
        if (parent[slot] !== slot) {
            parent[slot] = find(parent[slot]);
        }
        return parent[slot];
    };

    const slots = Array(maxDeadline).fill(null);

    const ordered = [...jobs].sort(
        (a, b) =>
            b.profit - a.profit ||
            a.deadline - b.deadline ||
            a.id.localeCompare(b.id)
    );

    for (const job of ordered) {
        const slot = find(Math.min(job.deadline, maxDeadline));

        if (slot > 0) {
            slots[slot - 1] = job;
            parent[slot] = find(slot - 1);
        }
    }

    return {
        slots,
        totalProfit: slots.reduce(
            (sum, job) => sum + (job ? job.profit : 0),
            0
        )
    };
}

class OptimizationCoordinator extends EventEmitter {
    constructor() {
        super();
        this.results = new Map();
        this.running = new Set();
    }

    async execute(name, operation) {
        if (this.running.has(name)) {
            throw new OptimizationError(
                `Operation ${name} is already running.`
            );
        }

        this.running.add(name);

        const executionId = crypto.randomUUID();

        this.emit("started", { name, executionId });

        try {
            // Yield control to the event loop before expensive computation.
            await new Promise(resolve => setImmediate(resolve));

            const result = operation();

            this.results.set(name, {
                executionId,
                completedAt: new Date().toISOString(),
                result
            });

            this.emit("completed", { name, executionId, result });

            return result;
        } catch (error) {
            this.emit("failed", {
                name,
                executionId,
                message: error.message
            });

            throw error;
        } finally {
            this.running.delete(name);
        }
    }

    getResult(name) {
        return this.results.get(name) ?? null;
    }

    async exportResults(filePath) {
        const serialized = JSON.stringify(
            Object.fromEntries(this.results),
            null,
            2
        );

        // Atomic replacement prevents partially written reports.
        const temporaryPath = `${filePath}.${crypto.randomUUID()}.tmp`;

        try {
            await fs.writeFile(temporaryPath, serialized, {
                encoding: "utf8",
                flag: "wx",
                mode: 0o600
            });

            await fs.rename(temporaryPath, filePath);
        } catch (error) {
            await fs.rm(temporaryPath, { force: true });
            throw error;
        }
    }
}

async function runTests() {
    const codec = new HuffmanCodec();
    codec.build("BANANA BANDANA");

    const encoded = codec.encode("BANANA BANDANA");
    if (codec.decode(encoded) !== "BANANA BANDANA") {
        throw new OptimizationError("Huffman test failed.");
    }

    const merged = mergeIntervals([
        { start: 1, end: 4 },
        { start: 3, end: 6 },
        { start: 8, end: 10 },
        { start: 10, end: 12 }
    ]);

    if (merged.length !== 2) {
        throw new OptimizationError("Interval test failed.");
    }

    const selected = selectActivities([
        { start: 1, end: 3 },
        { start: 2, end: 5 },
        { start: 4, end: 7 },
        { start: 6, end: 9 }
    ]);

    if (selected.length !== 3) {
        throw new OptimizationError("Activity test failed.");
    }

    const allocation = allocateResources([
        { id: "CPU", capacity: 10, value: 60 },
        { id: "RAM", capacity: 20, value: 100 },
        { id: "DISK", capacity: 30, value: 120 }
    ], 50);

    if (Math.abs(allocation.totalValue - 240) > 1e-9) {
        throw new OptimizationError("Allocation test failed.");
    }

    const schedule = scheduleJobs([
        { id: "J1", deadline: 2, profit: 100 },
        { id: "J2", deadline: 1, profit: 19 },
        { id: "J3", deadline: 2, profit: 27 },
        { id: "J4", deadline: 1, profit: 25 },
        { id: "J5", deadline: 3, profit: 15 }
    ]);

    if (schedule.totalProfit !== 142) {
        throw new OptimizationError("Scheduling test failed.");
    }

    console.log("All JavaScript tests passed.");
}

async function main() {
    await runTests();

    const coordinator = new OptimizationCoordinator();

    for (const event of ["started", "completed", "failed"]) {
        coordinator.on(event, data => {
            console.log(`[${event.toUpperCase()}]`, data.name);
        });
    }

    const results = await Promise.all([
        coordinator.execute("intervals", () =>
            mergeIntervals([
                { start: 1, end: 5 },
                { start: 3, end: 7 },
                { start: 9, end: 11 }
            ])
        ),

        coordinator.execute("activities", () =>
            selectActivities([
                { start: 1, end: 3 },
                { start: 2, end: 4 },
                { start: 4, end: 6 }
            ])
        ),

        coordinator.execute("resources", () =>
            allocateResources([
                { id: "COMPUTE", capacity: 20, value: 160 },
                { id: "NETWORK", capacity: 10, value: 100 },
                { id: "STORAGE", capacity: 30, value: 120 }
            ], 35)
        ),

        coordinator.execute("scheduling", () =>
            scheduleJobs([
                { id: "DATABASE", deadline: 2, profit: 100 },
                { id: "SECURITY", deadline: 1, profit: 80 },
                { id: "BACKUP", deadline: 3, profit: 60 },
                { id: "AUDIT", deadline: 2, profit: 90 }
            ])
        )
    ]);

    console.log("\nOptimization results:");
    console.log(JSON.stringify(results, null, 2));

    const codec = new HuffmanCodec();
    codec.build("GREEDY OPTIMIZATION");

    const message = "GREEDY OPTIMIZATION";
    const compressed = codec.encode(message);

    console.log("\nHuffman encoded length:", compressed.length);
    console.log("Decoded correctly:", codec.decode(compressed) === message);

    // Reports are written only when explicitly enabled.
    if (process.env.SAVE_OPTIMIZATION_REPORT === "1") {
        await coordinator.exportResults("./optimization-report.json");
        console.log("Report saved.");
    }
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
