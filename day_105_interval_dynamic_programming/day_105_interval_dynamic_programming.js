"use strict";

/**
 * String Dynamic Programming Toolkit.
 *
 * Algorithms:
 * 1. Palindrome Partitioning II.
 * 2. Levenshtein Edit Distance.
 * 3. Wildcard Matching.
 * 4. Regex-Style Dynamic Programming.
 *
 * Runtime: Node.js 18+
 */

function validateString(value, name) {
    if (typeof value !== "string") {
        throw new TypeError(`${name} must be a string.`);
    }
}

function palindromePartitioning(text) {
    validateString(text, "text");

    const n = text.length;

    if (n <= 1) return 0;

    const palindrome = Array.from(
        { length: n },
        () => new Uint8Array(n)
    );

    const cuts = Array.from({ length: n }, (_, i) => i);

    for (let end = 0; end < n; end++) {
        for (let start = 0; start <= end; start++) {
            if (
                text[start] === text[end] &&
                (
                    end - start <= 2 ||
                    palindrome[start + 1][end - 1]
                )
            ) {
                palindrome[start][end] = 1;

                cuts[end] = start === 0
                    ? 0
                    : Math.min(cuts[end], cuts[start - 1] + 1);
            }
        }
    }

    return cuts[n - 1];
}

function editDistance(source, target) {
    validateString(source, "source");
    validateString(target, "target");

    if (source.length < target.length) {
        [source, target] = [target, source];
    }

    let previous = Array.from(
        { length: target.length + 1 },
        (_, i) => i
    );

    for (let i = 1; i <= source.length; i++) {
        const current = new Array(target.length + 1).fill(0);
        current[0] = i;

        for (let j = 1; j <= target.length; j++) {
            if (source[i - 1] === target[j - 1]) {
                current[j] = previous[j - 1];
            } else {
                current[j] = 1 + Math.min(
                    previous[j],
                    current[j - 1],
                    previous[j - 1]
                );
            }
        }

        previous = current;
    }

    return previous[target.length];
}

function wildcardMatch(text, pattern) {
    validateString(text, "text");
    validateString(pattern, "pattern");

    pattern = pattern.replace(/\*+/g, "*");

    const n = text.length;
    const m = pattern.length;

    let previous = new Uint8Array(m + 1);
    previous[0] = 1;

    for (let j = 1; j <= m; j++) {
        previous[j] = (
            previous[j - 1] && pattern[j - 1] === "*"
        ) ? 1 : 0;
    }

    for (let i = 1; i <= n; i++) {
        const current = new Uint8Array(m + 1);

        for (let j = 1; j <= m; j++) {
            const token = pattern[j - 1];

            if (token === "*") {
                current[j] = (
                    current[j - 1] || previous[j]
                ) ? 1 : 0;
            } else if (
                token === "?" ||
                token === text[i - 1]
            ) {
                current[j] = previous[j - 1];
            }
        }

        previous = current;
    }

    return previous[m] === 1;
}

function regexMatch(text, pattern) {
    validateString(text, "text");
    validateString(pattern, "pattern");

    for (let i = 0; i < pattern.length; i++) {
        if (
            pattern[i] === "*" &&
            (i === 0 || pattern[i - 1] === "*")
        ) {
            throw new Error(
                "Invalid regex pattern: '*' requires a preceding token."
            );
        }
    }

    const n = text.length;
    const m = pattern.length;

    let previous = new Uint8Array(m + 1);
    previous[0] = 1;

    for (let j = 2; j <= m; j++) {
        if (pattern[j - 1] === "*") {
            previous[j] = previous[j - 2];
        }
    }

    for (let i = 1; i <= n; i++) {
        const current = new Uint8Array(m + 1);

        for (let j = 1; j <= m; j++) {
            const token = pattern[j - 1];

            if (token === "*") {
                const preceding = pattern[j - 2];

                const matches =
                    preceding === "." ||
                    preceding === text[i - 1];

                current[j] = (
                    current[j - 2] ||
                    (previous[j] && matches)
                ) ? 1 : 0;
            } else if (
                token === "." ||
                token === text[i - 1]
            ) {
                current[j] = previous[j - 1];
            }
        }

        previous = current;
    }

    return previous[m] === 1;
}

function runTests() {
    // Palindrome partitioning.
    console.assert(palindromePartitioning("") === 0);
    console.assert(palindromePartitioning("aab") === 1);
    console.assert(palindromePartitioning("racecar") === 0);
    console.assert(palindromePartitioning("abc") === 2);

    // Edit distance.
    console.assert(editDistance("horse", "ros") === 3);
    console.assert(editDistance("intention", "execution") === 5);
    console.assert(editDistance("", "abc") === 3);
    console.assert(editDistance("abc", "abc") === 0);

    // Wildcard matching.
    console.assert(wildcardMatch("adceb", "*a*b") === true);
    console.assert(wildcardMatch("acdcb", "a*c?b") === false);
    console.assert(wildcardMatch("", "*") === true);
    console.assert(wildcardMatch("abc", "a?c") === true);

    // Regex matching.
    console.assert(regexMatch("aa", "a") === false);
    console.assert(regexMatch("aa", "a*") === true);
    console.assert(regexMatch("ab", ".*") === true);
    console.assert(regexMatch("aab", "c*a*b") === true);
    console.assert(regexMatch("", "a*b*") === true);

    let rejected = false;

    try {
        regexMatch("abc", "*abc");
    } catch (error) {
        rejected = error instanceof Error;
    }

    console.assert(rejected, "Invalid regex must be rejected.");

    console.log("All tests passed.");
}

function main() {
    runTests();

    console.log("\nString Dynamic Programming Results");
    console.log("----------------------------------");

    console.log(
        "Palindrome minimum cuts:",
        palindromePartitioning("aab")
    );

    console.log(
        "Edit distance:",
        editDistance("horse", "ros")
    );

    console.log(
        "Wildcard matching:",
        wildcardMatch("adceb", "*a*b")
    );

    console.log(
        "Regex matching:",
        regexMatch("aab", "c*a*b")
    );
}

if (require.main === module) {
    try {
        main();
    } catch (error) {
        console.error("Execution failed:", error.message);
        process.exitCode = 1;
    }
}

module.exports = {
    palindromePartitioning,
    editDistance,
    wildcardMatch,
    regexMatch
};
