"use strict";

/*
 * Sequence Comparison Engine
 * Node.js 18+
 *
 * Algorithms:
 * - Longest Common Subsequence
 * - Longest Common Substring
 * - Levenshtein Edit Distance
 * - Edit Script Reconstruction
 * - Space-optimized LCS
 * - Hirschberg LCS
 * - Similarity analysis
 * - Pairwise sequence comparison
 *
 * Design:
 * - Unicode code-point aware
 * - Event-driven comparison service
 * - Asynchronous batch processing
 * - JSON reporting
 * - Input limits and validation
 */

const fs = require("node:fs/promises");
const path = require("node:path");
const { performance } = require("node:perf_hooks");
const { EventEmitter } = require("node:events");

const MAX_SEQUENCE_LENGTH = 10000;
const MAX_BATCH_SIZE = 1000;

class SequenceValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = "SequenceValidationError";
    }
}

class ComparisonError extends Error {
    constructor(message) {
        super(message);
        this.name = "ComparisonError";
    }
}

function toSequence(value, name = "sequence") {
    if (typeof value !== "string" && !Array.isArray(value)) {
        throw new SequenceValidationError(
            `${name} must be a string or an array.`
        );
    }

    const sequence = typeof value === "string"
        ? Array.from(value)
        : [...value];

    if (sequence.length > MAX_SEQUENCE_LENGTH) {
        throw new SequenceValidationError(
            `${name} exceeds ${MAX_SEQUENCE_LENGTH} elements.`
        );
    }

    if (sequence.some(item => item === null || item === undefined)) {
        throw new SequenceValidationError(
            `${name} contains null or undefined values.`
        );
    }

    return sequence;
}

function lcsTable(a, b) {
    const m = a.length;
    const n = b.length;

    const dp = Array.from(
        { length: m + 1 },
        () => new Uint32Array(n + 1)
    );

    for (let i = 1; i <= m; i++) {
        for (let j = 1; j <= n; j++) {
            dp[i][j] = Object.is(a[i - 1], b[j - 1])
                ? dp[i - 1][j - 1] + 1
                : Math.max(dp[i - 1][j], dp[i][j - 1]);
        }
    }

    return dp;
}

function longestCommonSubsequence(a, b) {
    const dp = lcsTable(a, b);

    let i = a.length;
    let j = b.length;

    const result = [];

    while (i > 0 && j > 0) {
        if (Object.is(a[i - 1], b[j - 1])) {
            result.push(a[i - 1]);
            i--;
            j--;
        } else if (dp[i - 1][j] >= dp[i][j - 1]) {
            i--;
        } else {
            j--;
        }
    }

    return result.reverse();
}

function lcsLengthOptimized(a, b) {
    if (a.length < b.length) {
        [a, b] = [b, a];
    }

    let previous = new Uint32Array(b.length + 1);

    for (const item of a) {
        const current = new Uint32Array(b.length + 1);

        for (let j = 1; j <= b.length; j++) {
            current[j] = Object.is(item, b[j - 1])
                ? previous[j - 1] + 1
                : Math.max(previous[j], current[j - 1]);
        }

        previous = current;
    }

    return previous[b.length];
}

function lastLcsRow(a, b) {
    let previous = new Uint32Array(b.length + 1);

    for (const item of a) {
        const current = new Uint32Array(b.length + 1);

        for (let j = 1; j <= b.length; j++) {
            current[j] = Object.is(item, b[j - 1])
                ? previous[j - 1] + 1
                : Math.max(previous[j], current[j - 1]);
        }

        previous = current;
    }

    return Array.from(previous);
}

function hirschbergLCS(a, b) {
    if (a.length === 0 || b.length === 0) {
        return [];
    }

    if (b.length > a.length) {
        return hirschbergLCS(b, a);
    }

    function solve(x, y) {
        if (!x.length || !y.length) {
            return [];
        }

        if (x.length === 1) {
            return y.some(item => Object.is(item, x[0]))
                ? [x[0]]
                : [];
        }

        const midpoint = Math.floor(x.length / 2);

        const left = lastLcsRow(x.slice(0, midpoint), y);

        const right = lastLcsRow(
            x.slice(midpoint).reverse(),
            [...y].reverse()
        );

        let split = 0;
        let best = -1;

        for (let j = 0; j <= y.length; j++) {
            const score = left[j] + right[y.length - j];

            if (score > best) {
                best = score;
                split = j;
            }
        }

        return [
            ...solve(x.slice(0, midpoint), y.slice(0, split)),
            ...solve(x.slice(midpoint), y.slice(split))
        ];
    }

    return solve(a, b);
}

function longestCommonSubstring(a, b) {
    let previous = new Uint32Array(b.length + 1);

    let bestLength = 0;
    let bestEnd = 0;

    for (let i = 1; i <= a.length; i++) {
        const current = new Uint32Array(b.length + 1);

        for (let j = 1; j <= b.length; j++) {
            if (Object.is(a[i - 1], b[j - 1])) {
                current[j] = previous[j - 1] + 1;

                if (current[j] > bestLength) {
                    bestLength = current[j];
                    bestEnd = i;
                }
            }
        }

        previous = current;
    }

    return a.slice(bestEnd - bestLength, bestEnd);
}

function validateCost(value, name) {
    if (!Number.isSafeInteger(value) || value < 0) {
        throw new SequenceValidationError(
            `${name} must be a non-negative safe integer.`
        );
    }
}

function editDistance(
    a,
    b,
    {
        insertionCost = 1,
        deletionCost = 1,
        replacementCost = 1
    } = {}
) {
    validateCost(insertionCost, "insertionCost");
    validateCost(deletionCost, "deletionCost");
    validateCost(replacementCost, "replacementCost");

    if (a.length < b.length) {
        [a, b] = [b, a];
        [insertionCost, deletionCost] = [
            deletionCost,
            insertionCost
        ];
    }

    let previous = Array.from(
        { length: b.length + 1 },
        (_, j) => j * insertionCost
    );

    for (let i = 1; i <= a.length; i++) {
        const current = new Array(b.length + 1);
        current[0] = i * deletionCost;

        for (let j = 1; j <= b.length; j++) {
            if (Object.is(a[i - 1], b[j - 1])) {
                current[j] = previous[j - 1];
            } else {
                current[j] = Math.min(
                    previous[j] + deletionCost,
                    current[j - 1] + insertionCost,
                    previous[j - 1] + replacementCost
                );
            }
        }

        previous = current;
    }

    return previous[b.length];
}

function editScript(a, b) {
    const m = a.length;
    const n = b.length;

    const dp = Array.from(
        { length: m + 1 },
        () => new Uint32Array(n + 1)
    );

    for (let i = 0; i <= m; i++) dp[i][0] = i;
    for (let j = 0; j <= n; j++) dp[0][j] = j;

    for (let i = 1; i <= m; i++) {
        for (let j = 1; j <= n; j++) {
            if (Object.is(a[i - 1], b[j - 1])) {
                dp[i][j] = dp[i - 1][j - 1];
            } else {
                dp[i][j] = 1 + Math.min(
                    dp[i - 1][j - 1],
                    dp[i - 1][j],
                    dp[i][j - 1]
                );
            }
        }
    }

    const operations = [];
    let i = m;
    let j = n;

    while (i > 0 || j > 0) {
        if (
            i > 0 && j > 0 &&
            Object.is(a[i - 1], b[j - 1]) &&
            dp[i][j] === dp[i - 1][j - 1]
        ) {
            operations.push({
                type: "MATCH",
                sourceIndex: i - 1,
                targetIndex: j - 1,
                value: a[i - 1]
            });
            i--;
            j--;
        } else if (
            i > 0 && j > 0 &&
            dp[i][j] === dp[i - 1][j - 1] + 1
        ) {
            operations.push({
                type: "REPLACE",
                sourceIndex: i - 1,
                targetIndex: j - 1,
                from: a[i - 1],
                to: b[j - 1]
            });
            i--;
            j--;
        } else if (
            i > 0 &&
            dp[i][j] === dp[i - 1][j] + 1
        ) {
            operations.push({
                type: "DELETE",
                sourceIndex: i - 1,
                targetIndex: j,
                value: a[i - 1]
            });
            i--;
        } else {
            operations.push({
                type: "INSERT",
                sourceIndex: i,
                targetIndex: j - 1,
                value: b[j - 1]
            });
            j--;
        }
    }

    return operations.reverse();
}

function similarityRatio(a, b) {
    const denominator = Math.max(a.length, b.length);

    if (denominator === 0) return 1;

    return 1 - editDistance(a, b) / denominator;
}

function compareSequences(source, target) {
    const a = toSequence(source, "source");
    const b = toSequence(target, "target");

    const started = performance.now();

    const subsequence = longestCommonSubsequence(a, b);
    const substring = longestCommonSubstring(a, b);
    const distance = editDistance(a, b);

    return {
        source,
        target,
        lcs: subsequence.join(""),
        lcsLength: subsequence.length,
        longestCommonSubstring: substring.join(""),
        substringLength: substring.length,
        editDistance: distance,
        similarity: similarityRatio(a, b),
        operations: editScript(a, b),
        elapsedMilliseconds: Number(
            (performance.now() - started).toFixed(4)
        )
    };
}

class ComparisonService extends EventEmitter {
    #cache = new Map();
    #maxCacheEntries;

    constructor(maxCacheEntries = 500) {
        super();

        if (!Number.isInteger(maxCacheEntries) || maxCacheEntries < 0) {
            throw new RangeError("Invalid cache size.");
        }

        this.#maxCacheEntries = maxCacheEntries;
    }

    compare(source, target) {
        const a = toSequence(source, "source");
        const b = toSequence(target, "target");

        const cacheKey = JSON.stringify([a, b]);

        if (this.#cache.has(cacheKey)) {
            this.emit("cacheHit", { source, target });
            return this.#cache.get(cacheKey);
        }

        const result = compareSequences(source, target);

        if (this.#maxCacheEntries > 0) {
            if (this.#cache.size >= this.#maxCacheEntries) {
                const oldestKey = this.#cache.keys().next().value;
                this.#cache.delete(oldestKey);
            }

            this.#cache.set(cacheKey, result);
        }

        this.emit("comparisonCompleted", result);

        return result;
    }

    async compareBatch(pairs, concurrency = 4) {
        if (!Array.isArray(pairs) || pairs.length > MAX_BATCH_SIZE) {
            throw new SequenceValidationError("Invalid comparison batch.");
        }

        if (!Number.isInteger(concurrency) || concurrency < 1 || concurrency > 32) {
            throw new RangeError("Concurrency must be between 1 and 32.");
        }

        const results = new Array(pairs.length);
        let nextIndex = 0;

        const worker = async () => {
            while (true) {
                const index = nextIndex++;

                if (index >= pairs.length) return;

                try {
                    const pair = pairs[index];

                    results[index] = this.compare(
                        pair.source,
                        pair.target
                    );
                } catch (error) {
                    results[index] = {
                        error: error.message,
                        index
                    };

                    this.emit("comparisonFailed", {
                        index,
                        error
                    });
                }

                await Promise.resolve();
            }
        };

        await Promise.all(
            Array.from(
                { length: Math.min(concurrency, pairs.length) },
                () => worker()
            )
        );

        return results;
    }

    clearCache() {
        this.#cache.clear();
        this.emit("cacheCleared");
    }
}

async function saveReport(report, filename) {
    const destination = path.resolve(filename);
    const directory = path.dirname(destination);

    const temporary = path.join(
        directory,
        `.${path.basename(destination)}.${process.pid}.tmp`
    );

    try {
        await fs.writeFile(
            temporary,
            JSON.stringify(report, null, 2),
            {
                encoding: "utf8",
                flag: "wx"
            }
        );

        await fs.rename(temporary, destination);
    } catch (error) {
        await fs.rm(temporary, { force: true }).catch(() => {});
        throw new ComparisonError(
            `Could not save report: ${error.message}`
        );
    }
}

function runTests() {
    const a = Array.from("ABCBDAB");
    const b = Array.from("BDCABA");

    console.assert(
        lcsLengthOptimized(a, b) === 4,
        "LCS length test failed"
    );

    console.assert(
        longestCommonSubstring(
            Array.from("ABABC"),
            Array.from("BABCA")
        ).join("") === "BABC",
        "Substring test failed"
    );

    console.assert(
        editDistance(
            Array.from("kitten"),
            Array.from("sitting")
        ) === 3,
        "Edit distance test failed"
    );

    console.assert(
        hirschbergLCS(a, b).length === 4,
        "Hirschberg test failed"
    );

    console.assert(
        editDistance([], []) === 0,
        "Empty sequence test failed"
    );

    console.assert(
        similarityRatio([], []) === 1,
        "Similarity test failed"
    );

    console.assert(
        longestCommonSubsequence(
            Array.from("😀AB"),
            Array.from("😀AC")
        ).join("") === "😀A",
        "Unicode test failed"
    );

    try {
        editDistance([], [], { insertionCost: -1 });
        throw new Error("Negative cost accepted.");
    } catch (error) {
        if (!(error instanceof SequenceValidationError)) {
            throw error;
        }
    }
}

async function main() {
    runTests();

    const service = new ComparisonService(100);

    service.on("comparisonCompleted", result => {
        console.log(
            `Compared sequences: distance=${result.editDistance}`
        );
    });

    service.on("comparisonFailed", event => {
        console.error(
            `Comparison ${event.index} failed: ${event.error.message}`
        );
    });

    const pairs = [
        { source: "ABCBDAB", target: "BDCABA" },
        { source: "kitten", target: "sitting" },
        { source: "PROGRAMMING", target: "ALGORITHM" },
        { source: "SEQUENCE", target: "CONSEQUENCE" }
    ];

    const results = await service.compareBatch(pairs, 2);

    const report = {
        generatedAt: new Date().toISOString(),
        algorithm: "Dynamic Programming",
        comparisons: results
    };

    await saveReport(report, "sequence_comparison_js.json");

    console.log(JSON.stringify(report, null, 2));

    service.clearCache();
}

if (require.main === module) {
    main().catch(error => {
        console.error(error.message);
        process.exitCode = 1;
    });
}

module.exports = {
    longestCommonSubsequence,
    longestCommonSubstring,
    lcsLengthOptimized,
    hirschbergLCS,
    editDistance,
    editScript,
    similarityRatio,
    compareSequences,
    ComparisonService
};
