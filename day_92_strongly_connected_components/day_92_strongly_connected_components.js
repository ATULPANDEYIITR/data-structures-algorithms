"use strict";

/*
 * Strongly Connected Components:
 * Kosaraju's and Tarjan's algorithms.
 *
 * Runtime: Node.js 18+
 *
 * This implementation uses:
 * - Map for graph adjacency.
 * - Set for membership and active-stack tracking.
 * - Explicit DFS frames to avoid recursion limits.
 * - EventEmitter for graph-analysis lifecycle events.
 * - Promise-based execution for asynchronous analysis.
 */

const { EventEmitter } = require("node:events");
const fs = require("node:fs/promises");
const { performance } = require("node:perf_hooks");

class GraphError extends Error {
    constructor(message) {
        super(message);
        this.name = "GraphError";
    }
}

class DirectedGraph extends EventEmitter {
    #adjacency = new Map();
    #edgeCount = 0;

    addVertex(vertex) {
        if (!Number.isSafeInteger(vertex)) {
            throw new GraphError("Vertex must be a safe integer.");
        }

        if (!this.#adjacency.has(vertex)) {
            this.#adjacency.set(vertex, new Set());
            this.emit("vertexAdded", { vertex });
        }

        return this;
    }

    addEdge(source, target) {
        this.addVertex(source);
        this.addVertex(target);

        const neighbors = this.#adjacency.get(source);

        if (!neighbors.has(target)) {
            neighbors.add(target);
            this.#edgeCount++;
            this.emit("edgeAdded", { source, target });
        }

        return this;
    }

    get vertices() {
        return [...this.#adjacency.keys()].sort((a, b) => a - b);
    }

    get vertexCount() {
        return this.#adjacency.size;
    }

    get edgeCount() {
        return this.#edgeCount;
    }

    get neighbors() {
        return this.#adjacency;
    }

    transpose() {
        const reversed = new DirectedGraph();

        for (const vertex of this.vertices) {
            reversed.addVertex(vertex);
        }

        for (const [source, destinations] of this.#adjacency) {
            for (const target of destinations) {
                reversed.addEdge(target, source);
            }
        }

        return reversed;
    }

    toJSON() {
        return {
            vertices: this.vertices,
            edges: [...this.#adjacency.entries()].flatMap(
                ([source, destinations]) =>
                    [...destinations].map(target => ({
                        source,
                        target
                    }))
            )
        };
    }

    static fromJSON(data) {
        if (!data || !Array.isArray(data.vertices) ||
            !Array.isArray(data.edges)) {
            throw new GraphError("Invalid graph document.");
        }

        const graph = new DirectedGraph();

        for (const vertex of data.vertices) {
            graph.addVertex(vertex);
        }

        for (const edge of data.edges) {
            if (!edge || !Number.isSafeInteger(edge.source) ||
                !Number.isSafeInteger(edge.target)) {
                throw new GraphError("Invalid edge record.");
            }

            graph.addEdge(edge.source, edge.target);
        }

        return graph;
    }
}

function kosaraju(graph) {
    const started = performance.now();
    const adjacency = graph.neighbors;

    const visited = new Set();
    const finishOrder = [];

    // First pass: iterative DFS finishing times.
    for (const root of graph.vertices) {
        if (visited.has(root)) continue;

        const stack = [{ vertex: root, exiting: false }];

        while (stack.length > 0) {
            const frame = stack.pop();
            const vertex = frame.vertex;

            if (frame.exiting) {
                finishOrder.push(vertex);
                continue;
            }

            if (visited.has(vertex)) continue;

            visited.add(vertex);
            stack.push({ vertex, exiting: true });

            const neighbors = [...adjacency.get(vertex)].reverse();

            for (const neighbor of neighbors) {
                if (!visited.has(neighbor)) {
                    stack.push({
                        vertex: neighbor,
                        exiting: false
                    });
                }
            }
        }
    }

    // Second pass: DFS on the transposed graph.
    const reversed = graph.transpose();
    const reverseAdjacency = reversed.neighbors;

    visited.clear();

    const components = [];

    for (const root of finishOrder.reverse()) {
        if (visited.has(root)) continue;

        const component = [];
        const stack = [root];
        visited.add(root);

        while (stack.length > 0) {
            const vertex = stack.pop();
            component.push(vertex);

            for (const neighbor of reverseAdjacency.get(vertex)) {
                if (!visited.has(neighbor)) {
                    visited.add(neighbor);
                    stack.push(neighbor);
                }
            }
        }

        components.push(component.sort((a, b) => a - b));
    }

    components.sort((a, b) => a[0] - b[0]);

    return createResult(
        "kosaraju",
        components,
        graph.vertexCount,
        started
    );
}

function tarjan(graph) {
    const started = performance.now();
    const adjacency = graph.neighbors;

    const discovery = new Map();
    const low = new Map();

    const active = new Set();
    const componentStack = [];
    const components = [];

    let timestamp = 0;

    for (const root of graph.vertices) {
        if (discovery.has(root)) continue;

        discovery.set(root, timestamp);
        low.set(root, timestamp);
        timestamp++;

        active.add(root);
        componentStack.push(root);

        // Frame: vertex and next adjacency index.
        const frames = [{
            vertex: root,
            index: 0
        }];

        while (frames.length > 0) {
            const frame = frames[frames.length - 1];
            const vertex = frame.vertex;
            const neighbors = [...adjacency.get(vertex)];

            if (frame.index < neighbors.length) {
                const neighbor = neighbors[frame.index];
                frame.index++;

                if (!discovery.has(neighbor)) {
                    discovery.set(neighbor, timestamp);
                    low.set(neighbor, timestamp);
                    timestamp++;

                    active.add(neighbor);
                    componentStack.push(neighbor);

                    frames.push({
                        vertex: neighbor,
                        index: 0
                    });
                } else if (active.has(neighbor)) {
                    low.set(
                        vertex,
                        Math.min(
                            low.get(vertex),
                            discovery.get(neighbor)
                        )
                    );
                }
            } else {
                frames.pop();

                // Child completion updates its parent's low-link.
                if (frames.length > 0) {
                    const parent = frames[frames.length - 1].vertex;

                    low.set(
                        parent,
                        Math.min(low.get(parent), low.get(vertex))
                    );
                }

                if (low.get(vertex) === discovery.get(vertex)) {
                    const component = [];

                    while (componentStack.length > 0) {
                        const member = componentStack.pop();
                        active.delete(member);
                        component.push(member);

                        if (member === vertex) break;
                    }

                    components.push(
                        component.sort((a, b) => a - b)
                    );
                }
            }
        }
    }

    components.sort((a, b) => a[0] - b[0]);

    return createResult(
        "tarjan",
        components,
        graph.vertexCount,
        started
    );
}

function createResult(algorithm, components, vertexCount, started) {
    const componentOf = new Map();

    components.forEach((component, index) => {
        for (const vertex of component) {
            if (componentOf.has(vertex)) {
                throw new GraphError("Duplicate SCC assignment.");
            }

            componentOf.set(vertex, index);
        }
    });

    if (componentOf.size !== vertexCount) {
        throw new GraphError("Incomplete SCC partition.");
    }

    return Object.freeze({
        algorithm,
        components,
        componentOf,
        count: components.length,
        executionTimeMs: performance.now() - started
    });
}

function verifyResults(first, second, vertices) {
    for (const source of vertices) {
        for (const target of vertices) {
            const firstSame =
                first.componentOf.get(source) ===
                first.componentOf.get(target);

            const secondSame =
                second.componentOf.get(source) ===
                second.componentOf.get(target);

            if (firstSame !== secondSame) {
                throw new GraphError(
                    `SCC disagreement: ${source}, ${target}`
                );
            }
        }
    }
}

function createCondensationGraph(graph, result) {
    const dag = new Map();

    for (let index = 0; index < result.count; index++) {
        dag.set(index, new Set());
    }

    for (const [source, destinations] of graph.neighbors) {
        const sourceComponent = result.componentOf.get(source);

        for (const target of destinations) {
            const targetComponent = result.componentOf.get(target);

            if (sourceComponent !== targetComponent) {
                dag.get(sourceComponent).add(targetComponent);
            }
        }
    }

    return dag;
}

function topologicalSort(dag) {
    const indegree = new Map(
        [...dag.keys()].map(vertex => [vertex, 0])
    );

    for (const destinations of dag.values()) {
        for (const destination of destinations) {
            indegree.set(
                destination,
                indegree.get(destination) + 1
            );
        }
    }

    const queue = [...indegree.entries()]
        .filter(([, degree]) => degree === 0)
        .map(([vertex]) => vertex)
        .sort((a, b) => a - b);

    const order = [];

    // Head index avoids the repeated O(n) cost of Array.shift().
    let head = 0;

    while (head < queue.length) {
        const vertex = queue[head++];
        order.push(vertex);

        for (const destination of dag.get(vertex)) {
            const degree = indegree.get(destination) - 1;
            indegree.set(destination, degree);

            if (degree === 0) queue.push(destination);
        }
    }

    if (order.length !== dag.size) {
        throw new GraphError("Condensation graph is cyclic.");
    }

    return order;
}

class SCCAnalyzer extends EventEmitter {
    constructor(graph) {
        super();

        if (!(graph instanceof DirectedGraph)) {
            throw new GraphError("A DirectedGraph is required.");
        }

        this.graph = graph;
    }

    async analyze() {
        this.emit("analysisStarted", {
            vertices: this.graph.vertexCount,
            edges: this.graph.edgeCount
        });

        // Yield between independent algorithm executions.
        const first = await Promise.resolve().then(
            () => kosaraju(this.graph)
        );

        const second = await Promise.resolve().then(
            () => tarjan(this.graph)
        );

        verifyResults(first, second, this.graph.vertices);

        const dag = createCondensationGraph(this.graph, first);
        const order = topologicalSort(dag);

        const report = {
            vertices: this.graph.vertexCount,
            edges: this.graph.edgeCount,
            components: first.components,
            componentCount: first.count,
            kosarajuTimeMs: first.executionTimeMs,
            tarjanTimeMs: second.executionTimeMs,
            condensationDAG: Object.fromEntries(
                [...dag.entries()].map(
                    ([key, values]) => [
                        key,
                        [...values].sort((a, b) => a - b)
                    ]
                )
            ),
            topologicalOrder: order,
            algorithmsAgree: true
        };

        this.emit("analysisCompleted", report);

        return report;
    }
}

function buildExample() {
    const graph = new DirectedGraph();

    for (let vertex = 0; vertex < 12; vertex++) {
        graph.addVertex(vertex);
    }

    const edges = [
        [0, 1],
        [1, 2], [1, 4], [1, 5],
        [2, 3], [2, 6],
        [3, 2], [3, 7],
        [4, 0], [4, 5],
        [5, 6],
        [6, 5],
        [7, 3], [7, 6],
        [8, 9],
        [9, 10],
        [10, 8],
        [11, 11]
    ];

    for (const [source, target] of edges) {
        graph.addEdge(source, target);
    }

    return graph;
}

async function runTests() {
    const expected = [
        [0, 1, 4],
        [2, 3, 7],
        [5, 6],
        [8, 9, 10],
        [11]
    ];

    const graph = buildExample();

    const first = kosaraju(graph);
    const second = tarjan(graph);

    if (JSON.stringify(first.components) !== JSON.stringify(expected)) {
        throw new Error("Kosaraju test failed.");
    }

    if (JSON.stringify(second.components) !== JSON.stringify(expected)) {
        throw new Error("Tarjan test failed.");
    }

    verifyResults(first, second, graph.vertices);

    const empty = new DirectedGraph();

    if (tarjan(empty).count !== 0) {
        throw new Error("Empty graph test failed.");
    }

    const disconnected = new DirectedGraph([1, 2, 3]);

    if (kosaraju(disconnected).count !== 3) {
        throw new Error("Disconnected graph test failed.");
    }

    const cycle = new DirectedGraph();

    for (let i = 0; i < 5000; i++) {
        cycle.addVertex(i);
    }

    for (let i = 0; i < 4999; i++) {
        cycle.addEdge(i, i + 1);
    }

    cycle.addEdge(4999, 0);

    if (tarjan(cycle).count !== 1) {
        throw new Error("Large cycle test failed.");
    }

    const duplicate = new DirectedGraph();
    duplicate.addEdge(1, 2);
    duplicate.addEdge(1, 2);

    if (duplicate.edgeCount !== 1) {
        throw new Error("Duplicate edge test failed.");
    }

    try {
        duplicate.addVertex(Number.MAX_SAFE_INTEGER + 1);
        throw new Error("Invalid identifier was accepted.");
    } catch (error) {
        if (!(error instanceof GraphError)) throw error;
    }

    console.log("All JavaScript SCC tests passed.");
}

async function main() {
    await runTests();

    const graph = buildExample();

    const analyzer = new SCCAnalyzer(graph);

    analyzer.on("analysisStarted", event => {
        console.log("Analysis started:", event);
    });

    analyzer.on("analysisCompleted", () => {
        console.log("Analysis completed.");
    });

    const report = await analyzer.analyze();

    console.log(JSON.stringify(report, null, 2));

    // Atomic-style report replacement: write a temporary file first.
    const temporaryPath = "scc-analysis.json.tmp";
    const finalPath = "scc-analysis.json";

    await fs.writeFile(
        temporaryPath,
        JSON.stringify(report, null, 2),
        { encoding: "utf8", flag: "w", mode: 0o600 }
    );

    await fs.rename(temporaryPath, finalPath);

    console.log(`Report saved to ${finalPath}`);
}

main().catch(error => {
    console.error("SCC analysis failed:", error.message);
    process.exitCode = 1;
});
