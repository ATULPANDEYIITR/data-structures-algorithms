"use strict";

const { EventEmitter } = require("node:events");
const { performance } = require("node:perf_hooks");

class GraphValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = "GraphValidationError";
    }
}

class DisjointSet {
    #parent;
    #rank;
    #components;

    constructor(size) {
        if (!Number.isSafeInteger(size) || size < 0) {
            throw new GraphValidationError("Invalid vertex count.");
        }

        this.#parent = Array.from({ length: size }, (_, i) => i);
        this.#rank = new Array(size).fill(0);
        this.#components = size;
    }

    find(vertex) {
        this.#validate(vertex);

        let root = vertex;

        while (root !== this.#parent[root]) {
            root = this.#parent[root];
        }

        // Iterative path compression avoids recursive stack growth.
        while (vertex !== root) {
            const next = this.#parent[vertex];
            this.#parent[vertex] = root;
            vertex = next;
        }

        return root;
    }

    union(a, b) {
        let rootA = this.find(a);
        let rootB = this.find(b);

        if (rootA === rootB) return false;

        if (this.#rank[rootA] < this.#rank[rootB]) {
            [rootA, rootB] = [rootB, rootA];
        }

        this.#parent[rootB] = rootA;

        if (this.#rank[rootA] === this.#rank[rootB]) {
            this.#rank[rootA]++;
        }

        this.#components--;
        return true;
    }

    get components() {
        return this.#components;
    }

    #validate(vertex) {
        if (!Number.isSafeInteger(vertex) ||
            vertex < 0 ||
            vertex >= this.#parent.length) {
            throw new GraphValidationError(`Invalid vertex: ${vertex}`);
        }
    }
}

class WeightedGraph extends EventEmitter {
    #vertices;
    #edges = [];
    #nextEdgeId = 1;

    constructor(vertices) {
        super();

        if (!Number.isSafeInteger(vertices) || vertices < 0) {
            throw new GraphValidationError("Vertex count must be nonnegative.");
        }

        this.#vertices = vertices;
    }

    get vertexCount() {
        return this.#vertices;
    }

    get edgeCount() {
        return this.#edges.length;
    }

    addEdge(source, destination, weight) {
        if (!Number.isSafeInteger(source) ||
            !Number.isSafeInteger(destination) ||
            source < 0 ||
            destination < 0 ||
            source >= this.#vertices ||
            destination >= this.#vertices) {
            throw new GraphValidationError("Edge contains an invalid vertex.");
        }

        if (source === destination) {
            throw new GraphValidationError("Self-loops are not accepted.");
        }

        if (typeof weight !== "number" || !Number.isFinite(weight)) {
            throw new GraphValidationError("Weight must be a finite number.");
        }

        const edge = Object.freeze({
            id: this.#nextEdgeId++,
            source,
            destination,
            weight
        });

        this.#edges.push(edge);
        this.emit("edgeAdded", edge);

        return edge;
    }

    snapshot() {
        return Object.freeze([...this.#edges]);
    }

    async minimumSpanningForest(options = {}) {
        const { signal, yieldEvery = 10000 } = options;

        if (!Number.isSafeInteger(yieldEvery) || yieldEvery < 1) {
            throw new GraphValidationError("yieldEvery must be positive.");
        }

        const started = performance.now();
        const edges = [...this.#edges];

        // Stable ordering ensures repeatable output for equal weights.
        edges.sort((a, b) =>
            a.weight - b.weight ||
            a.source - b.source ||
            a.destination - b.destination ||
            a.id - b.id
        );

        const dsu = new DisjointSet(this.#vertices);
        const selected = [];
        let totalWeight = 0;

        for (let i = 0; i < edges.length; i++) {
            if (signal?.aborted) {
                throw new Error("MST computation was cancelled.");
            }

            const edge = edges[i];

            if (dsu.union(edge.source, edge.destination)) {
                selected.push(edge);
                totalWeight += edge.weight;

                this.emit("edgeSelected", edge);

                if (selected.length === this.#vertices - 1) {
                    break;
                }
            } else {
                this.emit("cycleRejected", edge);
            }

            // Yield periodically so large workloads do not monopolize
            // the JavaScript event loop.
            if ((i + 1) % yieldEvery === 0) {
                await new Promise(resolve => setImmediate(resolve));
            }
        }

        const result = Object.freeze({
            edges: Object.freeze(selected),
            totalWeight,
            vertices: this.#vertices,
            components: dsu.components,
            connected: this.#vertices <= 1 || dsu.components === 1,
            elapsedMilliseconds: performance.now() - started
        });

        this.emit("completed", result);
        return result;
    }
}

class NetworkPlanner {
    constructor(graph) {
        if (!(graph instanceof WeightedGraph)) {
            throw new TypeError("A WeightedGraph instance is required.");
        }

        this.graph = graph;
    }

    async buildNetwork() {
        const result = await this.graph.minimumSpanningForest();

        if (!result.connected) {
            return {
                ...result,
                status: "PARTIALLY_CONNECTED",
                message: "The network contains multiple components."
            };
        }

        return {
            ...result,
            status: "READY",
            message: "A minimum-cost connected network is available."
        };
    }
}

function printResult(result) {
    console.log("\nMINIMUM SPANNING FOREST");
    console.log("-".repeat(48));

    result.edges.forEach((edge, index) => {
        console.log(
            `${index + 1}. ${edge.source} -- ${edge.destination} ` +
            `weight=${edge.weight}`
        );
    });

    console.log("-".repeat(48));
    console.log(`Total cost: ${result.totalWeight}`);
    console.log(`Components: ${result.components}`);
    console.log(`Connected: ${result.connected}`);
    console.log(`Runtime: ${result.elapsedMilliseconds.toFixed(4)} ms`);
}

async function main() {
    const graph = new WeightedGraph(6);

    const eventCounts = new Map([
        ["edgeAdded", 0],
        ["edgeSelected", 0],
        ["cycleRejected", 0]
    ]);

    for (const event of eventCounts.keys()) {
        graph.on(event, () => {
            eventCounts.set(event, eventCounts.get(event) + 1);
        });
    }

    graph.addEdge(0, 1, 4);
    graph.addEdge(0, 2, 4);
    graph.addEdge(1, 2, 2);
    graph.addEdge(1, 3, 5);
    graph.addEdge(2, 3, 8);
    graph.addEdge(2, 4, 10);
    graph.addEdge(3, 4, 2);
    graph.addEdge(3, 5, 6);
    graph.addEdge(4, 5, 3);

    const planner = new NetworkPlanner(graph);
    const result = await planner.buildNetwork();

    printResult(result);

    console.log("\nEVENT AUDIT");
    for (const [event, count] of eventCounts) {
        console.log(`${event}: ${count}`);
    }

    if (result.totalWeight !== 15 || result.edges.length !== 5) {
        throw new Error("MST validation failed.");
    }

    // Disconnected graph demonstrates minimum spanning forest behavior.
    const disconnected = new WeightedGraph(5);
    disconnected.addEdge(0, 1, 2);
    disconnected.addEdge(1, 2, 3);
    disconnected.addEdge(3, 4, 1);

    const forest = await disconnected.minimumSpanningForest();

    console.log("\nDISCONNECTED GRAPH");
    console.log(`Selected edges: ${forest.edges.length}`);
    console.log(`Components: ${forest.components}`);
    console.log(`Total weight: ${forest.totalWeight}`);

    if (forest.components !== 2 || forest.totalWeight !== 6) {
        throw new Error("Disconnected graph validation failed.");
    }

    // Negative edge weights are valid.
    const negative = new WeightedGraph(3);
    negative.addEdge(0, 1, -5);
    negative.addEdge(1, 2, -2);
    negative.addEdge(0, 2, 4);

    const negativeResult = await negative.minimumSpanningForest();

    if (negativeResult.totalWeight !== -7) {
        throw new Error("Negative-weight validation failed.");
    }

    // Invalid input is rejected before changing graph state.
    try {
        graph.addEdge(0, 99, 5);
    } catch (error) {
        console.log(`\nExpected validation error: ${error.message}`);
    }

    // Empty graph.
    const empty = new WeightedGraph(0);
    const emptyResult = await empty.minimumSpanningForest();

    if (emptyResult.edges.length !== 0) {
        throw new Error("Empty graph validation failed.");
    }

    console.log("\nALL JAVASCRIPT TESTS PASSED.");
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
