"use strict";

/*
 * Bridges and Articulation Points
 * Event-driven graph analysis using Tarjan's low-link algorithm.
 *
 * Runtime: Node.js 18+
 * Dependencies: Node.js standard library only.
 *
 * Complexity:
 *   Time:  O(V + E)
 *   Space: O(V + E)
 */

const { EventEmitter } = require("node:events");
const assert = require("node:assert/strict");

class GraphError extends Error {
    constructor(message) {
        super(message);
        this.name = "GraphError";
    }
}

class UndirectedGraph extends EventEmitter {
    #adjacency;
    #edges;
    #vertexCount;

    constructor(vertexCount) {
        super();

        if (
            !Number.isSafeInteger(vertexCount) ||
            vertexCount < 0
        ) {
            throw new GraphError(
                "Vertex count must be a non-negative safe integer."
            );
        }

        this.#vertexCount = vertexCount;
        this.#adjacency = Array.from(
            { length: vertexCount },
            () => []
        );
        this.#edges = [];
    }

    get vertexCount() {
        return this.#vertexCount;
    }

    get edgeCount() {
        return this.#edges.length;
    }

    #validateVertex(vertex) {
        if (
            !Number.isSafeInteger(vertex) ||
            vertex < 0 ||
            vertex >= this.#vertexCount
        ) {
            throw new GraphError(`Invalid vertex: ${vertex}`);
        }
    }

    addEdge(u, v) {
        this.#validateVertex(u);
        this.#validateVertex(v);

        const edgeId = this.#edges.length;
        const edge = Object.freeze({ id: edgeId, u, v });

        this.#edges.push(edge);

        this.#adjacency[u].push({ vertex: v, edgeId });
        this.#adjacency[v].push({ vertex: u, edgeId });

        this.emit("edgeAdded", edge);

        return edgeId;
    }

    getEdges() {
        return this.#edges.map(edge => ({ ...edge }));
    }

    /*
     * A frame stores the vertex and its next unprocessed adjacency index.
     * This avoids recursive function calls and call-stack exhaustion.
     */
    analyze() {
        const n = this.#vertexCount;

        const discovery = new Array(n).fill(-1);
        const low = new Array(n).fill(-1);
        const parent = new Array(n).fill(-1);
        const parentEdge = new Array(n).fill(-1);
        const childCount = new Array(n).fill(0);
        const nextNeighbor = new Array(n).fill(0);
        const articulation = new Set();

        const bridges = [];
        const traversalOrder = [];

        let timer = 0;
        let components = 0;

        const emit = (event, payload) => {
            this.emit(event, Object.freeze({ ...payload }));
        };

        for (let root = 0; root < n; root++) {
            if (discovery[root] !== -1) {
                continue;
            }

            components++;

            discovery[root] = timer;
            low[root] = timer;
            timer++;

            traversalOrder.push(root);

            emit("vertexDiscovered", {
                vertex: root,
                parent: null,
                discovery: discovery[root]
            });

            const stack = [root];

            while (stack.length > 0) {
                const u = stack[stack.length - 1];

                if (nextNeighbor[u] < this.#adjacency[u].length) {
                    const item =
                        this.#adjacency[u][nextNeighbor[u]];

                    nextNeighbor[u]++;

                    const v = item.vertex;
                    const edgeId = item.edgeId;

                    if (edgeId === parentEdge[u]) {
                        continue;
                    }

                    if (discovery[v] === -1) {
                        parent[v] = u;
                        parentEdge[v] = edgeId;
                        childCount[u]++;

                        discovery[v] = timer;
                        low[v] = timer;
                        timer++;

                        traversalOrder.push(v);
                        stack.push(v);

                        emit("vertexDiscovered", {
                            vertex: v,
                            parent: u,
                            discovery: discovery[v]
                        });

                    } else {
                        low[u] = Math.min(low[u], discovery[v]);
                    }

                } else {
                    stack.pop();

                    const p = parent[u];

                    if (p !== -1) {
                        low[p] = Math.min(low[p], low[u]);

                        if (low[u] > discovery[p]) {
                            const edge = this.#edges[parentEdge[u]];

                            bridges.push({
                                edgeId: edge.id,
                                u: Math.min(edge.u, edge.v),
                                v: Math.max(edge.u, edge.v)
                            });

                            emit("bridgeFound", bridges.at(-1));
                        }

                        if (
                            parent[p] !== -1 &&
                            low[u] >= discovery[p]
                        ) {
                            articulation.add(p);
                        }

                    } else if (childCount[u] > 1) {
                        articulation.add(u);
                    }
                }
            }
        }

        bridges.sort(
            (a, b) =>
                a.u - b.u ||
                a.v - b.v ||
                a.edgeId - b.edgeId
        );

        const articulationPoints = [...articulation].sort(
            (a, b) => a - b
        );

        const result = {
            vertexCount: n,
            edgeCount: this.#edges.length,
            discovery: [...discovery],
            low: [...low],
            parent: [...parent],
            bridges,
            articulationPoints,
            connectedComponents: components,
            traversalOrder
        };

        emit("analysisCompleted", {
            bridges: bridges.length,
            articulationPoints: articulationPoints.length,
            connectedComponents: components
        });

        return Object.freeze(result);
    }

    isTwoEdgeConnected() {
        if (this.#vertexCount === 0) {
            return false;
        }

        const result = this.analyze();

        return (
            result.connectedComponents === 1 &&
            result.bridges.length === 0
        );
    }

    isBiconnected() {
        if (this.#vertexCount < 2) {
            return false;
        }

        const result = this.analyze();

        return (
            result.connectedComponents === 1 &&
            result.articulationPoints.length === 0
        );
    }

    printReport(result) {
        console.log("\nDISCOVERY:", result.discovery);
        console.log("LOW:", result.low);
        console.log("PARENTS:", result.parent);

        console.log("\nBRIDGES:");
        console.table(result.bridges);

        console.log("\nARTICULATION POINTS:");
        console.log(result.articulationPoints);

        console.log(
            "\nCONNECTED COMPONENTS:",
            result.connectedComponents
        );
    }
}

function createSampleGraph() {
    const graph = new UndirectedGraph(6);

    const events = [];

    graph.on("edgeAdded", edge => {
        events.push(`Added edge ${edge.u}-${edge.v}`);
    });

    graph.on("bridgeFound", bridge => {
        console.log(
            `Bridge detected: ${bridge.u} -- ${bridge.v}`
        );
    });

    graph.on("vertexDiscovered", event => {
        console.log(
            `Discovered vertex ${event.vertex}, time ${event.discovery}`
        );
    });

    graph.on("analysisCompleted", event => {
        console.log("\nAnalysis event:", event);
    });

    [
        [0, 1],
        [1, 2],
        [1, 3],
        [2, 3],
        [2, 4],
        [3, 4],
        [4, 5]
    ].forEach(([u, v]) => graph.addEdge(u, v));

    console.log("\nGRAPH CONSTRUCTION EVENTS:");
    console.log(events);

    return graph;
}

function testParallelEdges() {
    const graph = new UndirectedGraph(3);

    graph.addEdge(0, 1);
    graph.addEdge(0, 1);
    graph.addEdge(1, 2);

    const result = graph.analyze();

    assert.deepEqual(
        result.bridges.map(b => [b.u, b.v]),
        [[1, 2]]
    );

    assert.deepEqual(result.articulationPoints, [1]);
}

function testDisconnectedGraph() {
    const graph = new UndirectedGraph(7);

    [
        [0, 1],
        [1, 2],
        [3, 4],
        [4, 5],
        [5, 3]
    ].forEach(edge => graph.addEdge(...edge));

    const result = graph.analyze();

    assert.equal(result.connectedComponents, 3);
    assert.deepEqual(
        result.articulationPoints,
        [1]
    );

    assert.equal(result.bridges.length, 2);
}

function testSelfLoop() {
    const graph = new UndirectedGraph(1);
    graph.addEdge(0, 0);

    const result = graph.analyze();

    assert.deepEqual(result.bridges, []);
    assert.deepEqual(result.articulationPoints, []);
}

function testInvalidInput() {
    assert.throws(
        () => new UndirectedGraph(-1),
        GraphError
    );

    const graph = new UndirectedGraph(2);

    assert.throws(
        () => graph.addEdge(0, 2),
        GraphError
    );
}

function testPathGraph() {
    const graph = new UndirectedGraph(4);

    [[0, 1], [1, 2], [2, 3]].forEach(
        edge => graph.addEdge(...edge)
    );

    const result = graph.analyze();

    assert.equal(result.bridges.length, 3);
    assert.deepEqual(result.articulationPoints, [1, 2]);
}

async function runTests() {
    testParallelEdges();
    testDisconnectedGraph();
    testSelfLoop();
    testInvalidInput();
    testPathGraph();

    // Asynchronous execution allows integration with event-driven
    // repository, network and monitoring workflows.
    await Promise.resolve();

    console.log("\nAll graph tests passed.");
}

async function main() {
    console.log("BRIDGES AND ARTICULATION POINTS");
    console.log("TARJAN LOW-LINK ALGORITHM");

    const graph = createSampleGraph();
    const result = graph.analyze();

    graph.printReport(result);

    console.log(
        "\nTwo-edge-connected:",
        graph.isTwoEdgeConnected()
    );

    console.log(
        "Biconnected:",
        graph.isBiconnected()
    );

    await runTests();

    console.log("\nCOMPLEXITY");
    console.log("Time: O(V + E)");
    console.log("Space: O(V + E)");
}

main().catch(error => {
    console.error("Execution failed:", error.message);
    process.exitCode = 1;
});
