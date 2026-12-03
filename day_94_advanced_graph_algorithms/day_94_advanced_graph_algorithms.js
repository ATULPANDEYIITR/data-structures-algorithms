'use strict';

const { EventEmitter } = require('node:events');

class GraphError extends Error {
    constructor(message) {
        super(message);
        this.name = 'GraphError';
    }
}

class Graph {
    constructor(vertices, edges, directed = false) {
        if (!Array.isArray(vertices) || vertices.length === 0) {
            throw new GraphError('Vertices must be a nonempty array.');
        }

        this.vertices = new Set(vertices);
        this.directed = directed;
        this.adjacency = new Map();

        if (this.vertices.size !== vertices.length) {
            throw new GraphError('Duplicate vertices are not permitted.');
        }

        for (const vertex of this.vertices) {
            if (!Number.isSafeInteger(vertex)) {
                throw new GraphError('Vertices must be safe integers.');
            }
            this.adjacency.set(vertex, []);
        }

        this.edges = [];

        for (const edge of edges) {
            if (!Array.isArray(edge) || edge.length !== 2) {
                throw new GraphError('Each edge must contain two vertices.');
            }

            const [u, v] = edge;

            if (!this.vertices.has(u) || !this.vertices.has(v)) {
                throw new GraphError(`Invalid edge: ${u}-${v}`);
            }

            this.adjacency.get(u).push(v);

            if (!directed && u !== v) {
                this.adjacency.get(v).push(u);
            }

            this.edges.push([u, v]);
        }

        for (const neighbors of this.adjacency.values()) {
            neighbors.sort((a, b) => a - b);
        }
    }

    requireUndirected() {
        if (this.directed) {
            throw new GraphError('Operation requires an undirected graph.');
        }
    }

    degree(vertex) {
        return this.adjacency.get(vertex).length;
    }
}

class GraphAnalyzer extends EventEmitter {
    constructor(graph) {
        super();
        this.graph = graph;
        this.results = new Map();
    }

    publish(name, result) {
        this.results.set(name, result);
        this.emit('analysis', {
            algorithm: name,
            result,
            timestamp: new Date().toISOString()
        });
        return result;
    }

    bfs(start) {
        const graph = this.graph;

        if (!graph.vertices.has(start)) {
            throw new GraphError('Starting vertex does not exist.');
        }

        const visited = new Set([start]);
        const queue = [start];
        const order = [];

        let head = 0;

        while (head < queue.length) {
            const vertex = queue[head++];
            order.push(vertex);

            for (const neighbor of graph.adjacency.get(vertex)) {
                if (!visited.has(neighbor)) {
                    visited.add(neighbor);
                    queue.push(neighbor);
                }
            }
        }

        return this.publish('BFS', order);
    }

    dfs(start) {
        const graph = this.graph;

        if (!graph.vertices.has(start)) {
            throw new GraphError('Starting vertex does not exist.');
        }

        const visited = new Set();
        const stack = [start];
        const order = [];

        while (stack.length) {
            const vertex = stack.pop();

            if (visited.has(vertex)) continue;

            visited.add(vertex);
            order.push(vertex);

            const neighbors = graph.adjacency.get(vertex);

            for (let i = neighbors.length - 1; i >= 0; i--) {
                if (!visited.has(neighbors[i])) {
                    stack.push(neighbors[i]);
                }
            }
        }

        return this.publish('DFS', order);
    }

    bipartite() {
        const graph = this.graph;
        graph.requireUndirected();

        const colors = new Map();

        for (const start of graph.vertices) {
            if (colors.has(start)) continue;

            colors.set(start, 0);
            const queue = [start];
            let head = 0;

            while (head < queue.length) {
                const vertex = queue[head++];

                for (const neighbor of graph.adjacency.get(vertex)) {
                    if (!colors.has(neighbor)) {
                        colors.set(neighbor, 1 - colors.get(vertex));
                        queue.push(neighbor);
                    } else if (colors.get(neighbor) === colors.get(vertex)) {
                        return this.publish('Bipartite', {
                            valid: false,
                            colors: null
                        });
                    }
                }
            }
        }

        return this.publish('Bipartite', {
            valid: true,
            colors: Object.fromEntries(colors)
        });
    }

    colorGraph(maxColors) {
        this.graph.requireUndirected();

        if (!Number.isSafeInteger(maxColors) || maxColors < 1) {
            throw new GraphError('Color count must be a positive integer.');
        }

        const graph = this.graph;
        const colors = new Map();

        for (const vertex of graph.vertices) {
            if (graph.adjacency.get(vertex).includes(vertex)) {
                return this.publish('GraphColoring', null);
            }
        }

        const selectVertex = () => {
            let selected = null;
            let bestSaturation = -1;
            let bestDegree = -1;

            for (const vertex of graph.vertices) {
                if (colors.has(vertex)) continue;

                const saturation = new Set(
                    graph.adjacency.get(vertex)
                        .filter(n => colors.has(n))
                        .map(n => colors.get(n))
                ).size;

                const degree = graph.degree(vertex);

                if (
                    saturation > bestSaturation ||
                    (saturation === bestSaturation && degree > bestDegree)
                ) {
                    selected = vertex;
                    bestSaturation = saturation;
                    bestDegree = degree;
                }
            }

            return selected;
        };

        const solve = () => {
            if (colors.size === graph.vertices.size) return true;

            const vertex = selectVertex();

            const forbidden = new Set(
                graph.adjacency.get(vertex)
                    .filter(n => colors.has(n))
                    .map(n => colors.get(n))
            );

            for (let color = 0; color < maxColors; color++) {
                if (forbidden.has(color)) continue;

                colors.set(vertex, color);

                if (solve()) return true;

                colors.delete(vertex);
            }

            return false;
        };

        return this.publish(
            'GraphColoring',
            solve() ? Object.fromEntries(colors) : null
        );
    }

    eulerianCircuit(start = null) {
        this.graph.requireUndirected();

        const graph = this.graph;
        const active = [...graph.vertices].filter(v => graph.degree(v) > 0);

        if (active.length === 0) {
            return this.publish(
                'EulerianCircuit',
                [start ?? Math.min(...graph.vertices)]
            );
        }

        if ([...graph.vertices].some(v => graph.degree(v) % 2 !== 0)) {
            return this.publish('EulerianCircuit', null);
        }

        if (start === null) start = active[0];

        if (!active.includes(start)) {
            return this.publish('EulerianCircuit', null);
        }

        const visited = new Set([start]);
        const queue = [start];
        let head = 0;

        while (head < queue.length) {
            const vertex = queue[head++];

            for (const neighbor of graph.adjacency.get(vertex)) {
                if (!visited.has(neighbor)) {
                    visited.add(neighbor);
                    queue.push(neighbor);
                }
            }
        }

        if (active.some(v => !visited.has(v))) {
            return this.publish('EulerianCircuit', null);
        }

        const adjacency = new Map(
            [...graph.adjacency].map(([v, neighbors]) => [
                v,
                [...neighbors]
            ])
        );

        const stack = [start];
        const circuit = [];

        while (stack.length) {
            const vertex = stack[stack.length - 1];
            const neighbors = adjacency.get(vertex);

            if (neighbors.length === 0) {
                circuit.push(stack.pop());
                continue;
            }

            const neighbor = neighbors.pop();
            const reverse = adjacency.get(neighbor);
            const index = reverse.indexOf(vertex);

            if (index === -1) {
                throw new GraphError('Graph adjacency is inconsistent.');
            }

            reverse.splice(index, 1);
            stack.push(neighbor);
        }

        circuit.reverse();

        if (circuit.length !== graph.edges.length + 1) {
            return this.publish('EulerianCircuit', null);
        }

        return this.publish('EulerianCircuit', circuit);
    }

    hamiltonianPath(start = null, maximumVertices = 22) {
        this.graph.requireUndirected();

        const graph = this.graph;
        const vertices = [...graph.vertices];

        if (vertices.length > maximumVertices) {
            throw new GraphError('Hamiltonian search exceeds configured limit.');
        }

        if (start !== null && !graph.vertices.has(start)) {
            throw new GraphError('Invalid starting vertex.');
        }

        if (vertices.length === 1) {
            return this.publish('HamiltonianPath', vertices);
        }

        const starts = start === null
            ? [...vertices].sort((a, b) => graph.degree(a) - graph.degree(b))
            : [start];

        const path = [];
        const visited = new Set();

        const search = vertex => {
            path.push(vertex);
            visited.add(vertex);

            if (path.length === vertices.length) return true;

            const candidates = graph.adjacency.get(vertex)
                .filter(n => !visited.has(n))
                .sort((a, b) => graph.degree(a) - graph.degree(b));

            for (const neighbor of candidates) {
                if (search(neighbor)) return true;
            }

            visited.delete(vertex);
            path.pop();
            return false;
        };

        for (const vertex of starts) {
            if (search(vertex)) {
                return this.publish('HamiltonianPath', [...path]);
            }
        }

        return this.publish('HamiltonianPath', null);
    }

    async analyzeAll(start) {
        // Yield between independent analyses so event consumers can
        // process progress without blocking the event loop indefinitely.
        const tasks = [
            ['BFS', () => this.bfs(start)],
            ['DFS', () => this.dfs(start)],
            ['Bipartite', () => this.bipartite()]
        ];

        const output = {};

        for (const [name, task] of tasks) {
            await new Promise(resolve => setImmediate(resolve));

            try {
                output[name] = task();
            } catch (error) {
                output[name] = { error: error.message };
                this.emit('analysisError', {
                    algorithm: name,
                    message: error.message
                });
            }
        }

        return output;
    }
}

async function runTests() {
    const graph = new Graph(
        [1, 2, 3, 4, 5, 6],
        [[1, 4], [1, 5], [2, 4], [2, 6], [3, 5]]
    );

    const analyzer = new GraphAnalyzer(graph);

    let events = 0;
    analyzer.on('analysis', () => events++);

    console.assert(analyzer.bfs(1).length > 0);
    console.assert(analyzer.dfs(1).length > 0);
    console.assert(analyzer.bipartite().valid === true);
    console.assert(analyzer.colorGraph(2) !== null);

    const triangle = new Graph(
        [1, 2, 3],
        [[1, 2], [2, 3], [3, 1]]
    );

    const triangleAnalyzer = new GraphAnalyzer(triangle);

    console.assert(triangleAnalyzer.bipartite().valid === false);
    console.assert(triangleAnalyzer.colorGraph(2) === null);
    console.assert(triangleAnalyzer.colorGraph(3) !== null);

    const square = new Graph(
        [1, 2, 3, 4],
        [[1, 2], [2, 3], [3, 4], [4, 1]]
    );

    const squareAnalyzer = new GraphAnalyzer(square);

    console.assert(squareAnalyzer.eulerianCircuit() !== null);
    console.assert(squareAnalyzer.hamiltonianPath(1) !== null);

    const trail = new Graph(
        [1, 2, 3, 4],
        [[1, 2], [2, 3], [3, 4]]
    );

    console.assert(
        new GraphAnalyzer(trail).eulerianCircuit() === null
    );

    const isolated = new Graph([1, 2], []);
    console.assert(new GraphAnalyzer(isolated).bipartite().valid);

    console.assert(events >= 4);

    await analyzer.analyzeAll(1);

    let invalidRejected = false;

    try {
        new Graph([1, 2], [[1, 3]]);
    } catch (error) {
        invalidRejected = error instanceof GraphError;
    }

    console.assert(invalidRejected);

    console.log('All JavaScript graph tests passed.');
}

async function main() {
    const graph = new Graph(
        [1, 2, 3, 4, 5, 6],
        [
            [1, 2], [1, 3], [2, 4],
            [3, 4], [4, 5], [5, 6]
        ]
    );

    const analyzer = new GraphAnalyzer(graph);

    analyzer.on('analysis', event => {
        console.log(`[EVENT] ${event.algorithm} completed`);
    });

    analyzer.on('analysisError', event => {
        console.error(`[ERROR] ${event.algorithm}: ${event.message}`);
    });

    console.log('BFS:', analyzer.bfs(1));
    console.log('DFS:', analyzer.dfs(1));
    console.log('Bipartite:', analyzer.bipartite());
    console.log('Three-color assignment:', analyzer.colorGraph(3));
    console.log('Hamiltonian path:', analyzer.hamiltonianPath(1));

    const euler = new Graph(
        [1, 2, 3, 4],
        [[1, 2], [2, 3], [3, 4], [4, 1]]
    );

    console.log(
        'Eulerian circuit:',
        new GraphAnalyzer(euler).eulerianCircuit()
    );

    await runTests();
}

main().catch(error => {
    console.error('Execution failed:', error.message);
    process.exitCode = 1;
});
