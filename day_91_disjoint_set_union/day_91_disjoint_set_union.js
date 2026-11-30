"use strict";

/*
 * Disjoint Set Union: Event-Driven Connectivity Engine
 *
 * Features:
 * - Map-based parent, rank and component-size storage.
 * - Iterative path compression.
 * - Union by rank.
 * - Asynchronous connection processing.
 * - Event-driven monitoring.
 * - Network partition reporting.
 * - Connectivity validation.
 * - Failure isolation during batch processing.
 */

const { EventEmitter } = require("node:events");
const assert = require("node:assert/strict");

class DSUError extends Error {
    constructor(message) {
        super(message);
        this.name = "DSUError";
    }
}

class DisjointSet {
    #parent = new Map();
    #rank = new Map();
    #size = new Map();
    #components = 0;

    constructor(elements = []) {
        for (const element of elements) {
            this.add(element);
        }
    }

    #validateElement(element) {
        if (!Number.isSafeInteger(element)) {
            throw new DSUError("Element must be a safe integer.");
        }
    }

    add(element) {
        this.#validateElement(element);

        if (this.#parent.has(element)) {
            return false;
        }

        this.#parent.set(element, element);
        this.#rank.set(element, 0);
        this.#size.set(element, 1);
        this.#components++;

        return true;
    }

    find(element) {
        if (!this.#parent.has(element)) {
            throw new DSUError(`Unknown element: ${element}`);
        }

        let root = element;

        while (this.#parent.get(root) !== root) {
            root = this.#parent.get(root);
        }

        // Compress every node on the traversed path.
        let current = element;

        while (current !== root) {
            const next = this.#parent.get(current);
            this.#parent.set(current, root);
            current = next;
        }

        return root;
    }

    union(first, second) {
        let rootA = this.find(first);
        let rootB = this.find(second);

        if (rootA === rootB) {
            return false;
        }

        const rankA = this.#rank.get(rootA);
        const rankB = this.#rank.get(rootB);

        if (rankA < rankB) {
            [rootA, rootB] = [rootB, rootA];
        }

        this.#parent.set(rootB, rootA);

        this.#size.set(
            rootA,
            this.#size.get(rootA) + this.#size.get(rootB)
        );

        if (rankA === rankB) {
            this.#rank.set(rootA, this.#rank.get(rootA) + 1);
        }

        this.#components--;

        return true;
    }

    connected(first, second) {
        return this.find(first) === this.find(second);
    }

    componentSize(element) {
        return this.#size.get(this.find(element));
    }

    get componentCount() {
        return this.#components;
    }

    groups() {
        const result = new Map();

        for (const element of this.#parent.keys()) {
            const root = this.find(element);

            if (!result.has(root)) {
                result.set(root, []);
            }

            result.get(root).push(element);
        }

        return [...result.values()]
            .map(group => group.sort((a, b) => a - b))
            .sort((a, b) => a[0] - b[0]);
    }

    validate() {
        let roots = 0;

        for (const [element, parent] of this.#parent) {
            if (!this.#parent.has(parent)) {
                return false;
            }

            if (this.#rank.get(element) < 0) {
                return false;
            }

            if (element === parent) {
                roots++;
                if (this.#size.get(element) < 1) {
                    return false;
                }
            }
        }

        return roots === this.#components;
    }
}


class ConnectivityMonitor extends EventEmitter {
    #dsu;
    #edgeCount = 0;
    #operations = 0;

    constructor(nodes) {
        super();
        this.#dsu = new DisjointSet(nodes);
    }

    addNode(node) {
        const added = this.#dsu.add(node);

        if (added) {
            this.emit("nodeAdded", { node });
        }

        return added;
    }

    connect(first, second) {
        const merged = this.#dsu.union(first, second);

        this.#edgeCount++;
        this.#operations++;

        const event = {
            first,
            second,
            merged,
            componentCount: this.#dsu.componentCount
        };

        this.emit(merged ? "componentMerged" : "redundantConnection", event);

        return event;
    }

    isConnected(first, second) {
        return this.#dsu.connected(first, second);
    }

    getReport() {
        return {
            nodes: this.#dsu.groups().flat().length,
            edgesProcessed: this.#edgeCount,
            operations: this.#operations,
            components: this.#dsu.componentCount,
            groups: this.#dsu.groups(),
            minimumAdditionalConnections:
                Math.max(0, this.#dsu.componentCount - 1),
            valid: this.#dsu.validate()
        };
    }
}


class ConnectionProcessor {
    constructor(monitor) {
        this.monitor = monitor;
    }

    /*
     * Sequential execution preserves deterministic union ordering.
     * Invalid records are isolated rather than terminating the batch.
     */
    async processBatch(records) {
        if (!Array.isArray(records)) {
            throw new DSUError("Batch must be an array.");
        }

        const results = [];

        for (let index = 0; index < records.length; index++) {
            const record = records[index];

            try {
                if (
                    !record ||
                    !Number.isSafeInteger(record.first) ||
                    !Number.isSafeInteger(record.second)
                ) {
                    throw new DSUError("Invalid connection record.");
                }

                const result = this.monitor.connect(
                    record.first,
                    record.second
                );

                results.push({
                    index,
                    success: true,
                    result
                });

            } catch (error) {
                results.push({
                    index,
                    success: false,
                    error: error.message
                });
            }

            // Yield control between records for cooperative scheduling.
            await Promise.resolve();
        }

        return results;
    }
}


async function demonstrate() {
    const monitor = new ConnectivityMonitor([
        10, 20, 30, 40, 50, 60, 70
    ]);

    monitor.on("componentMerged", event => {
        console.log(
            `Merged ${event.first} and ${event.second}; ` +
            `${event.componentCount} components remain.`
        );
    });

    monitor.on("redundantConnection", event => {
        console.log(
            `Redundant connection: ${event.first}-${event.second}`
        );
    });

    monitor.on("nodeAdded", event => {
        console.log(`New node registered: ${event.node}`);
    });

    const processor = new ConnectionProcessor(monitor);

    const records = [
        { first: 10, second: 20 },
        { first: 20, second: 30 },
        { first: 40, second: 50 },
        { first: 10, second: 30 },
        { first: 60, second: 70 },
        { first: 30, second: 50 },
        { first: 999, second: 1000 },
        { first: "invalid", second: 20 }
    ];

    console.log("\nProcessing connection events...\n");

    const results = await processor.processBatch(records);

    console.log("\nBatch results:");

    for (const result of results) {
        console.log(result);
    }

    console.log("\nNetwork report:");
    console.log(JSON.stringify(monitor.getReport(), null, 2));

    console.log(
        "\n10 connected to 50:",
        monitor.isConnected(10, 50)
    );

    console.log(
        "10 connected to 60:",
        monitor.isConnected(10, 60)
    );

    monitor.addNode(80);

    console.log("\nUpdated report:");
    console.log(JSON.stringify(monitor.getReport(), null, 2));
}


async function runTests() {
    const dsu = new DisjointSet([1, 2, 3, 4]);

    assert.equal(dsu.componentCount, 4);
    assert.equal(dsu.union(1, 2), true);
    assert.equal(dsu.union(2, 3), true);
    assert.equal(dsu.union(1, 3), false);
    assert.equal(dsu.connected(1, 3), true);
    assert.equal(dsu.connected(1, 4), false);
    assert.equal(dsu.componentSize(2), 3);
    assert.equal(dsu.componentCount, 2);
    assert.equal(dsu.validate(), true);

    assert.throws(() => dsu.find(100), DSUError);
    assert.throws(() => dsu.add(Number.MAX_SAFE_INTEGER + 1), DSUError);

    const empty = new DisjointSet();
    assert.equal(empty.componentCount, 0);

    const monitor = new ConnectivityMonitor([1, 2, 3]);
    const processor = new ConnectionProcessor(monitor);

    const results = await processor.processBatch([
        { first: 1, second: 2 },
        { first: 2, second: 3 },
        { first: 1, second: 3 }
    ]);

    assert.equal(results.length, 3);
    assert.equal(results.every(item => item.success), true);
    assert.equal(monitor.getReport().components, 1);

    console.log("\nAll JavaScript tests passed.");
}


if (require.main === module) {
    demonstrate()
        .then(runTests)
        .catch(error => {
            console.error("Execution failed:", error.message);
            process.exitCode = 1;
        });
}

module.exports = {
    DisjointSet,
    ConnectivityMonitor,
    ConnectionProcessor,
    DSUError
};
