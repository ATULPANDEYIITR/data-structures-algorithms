"use strict";

/**
 * Longest Increasing Subsequence (LIS)
 *
 * Algorithm:
 * 1. Dynamic Programming using optimized tails.
 * 2. Binary Search using lower bound.
 * 3. Predecessor tracking for sequence reconstruction.
 *
 * Time Complexity: O(n log n)
 * Space Complexity: O(n)
 *
 * Input:
 *   First integer: n
 *   Next n integers: array elements
 */

const readline = require("node:readline");

const INT_MIN = -2147483648;
const INT_MAX = 2147483647;

function longestIncreasingSubsequence(nums) {
    const n = nums.length;

    if (n === 0) {
        return {
            length: 0,
            sequence: []
        };
    }

    const tails = [];
    const tailIndices = [];
    const previous = new Array(n).fill(-1);

    for (let i = 0; i < n; i++) {
        const value = nums[i];

        // Binary search for the first tail >= value.
        let left = 0;
        let right = tails.length;

        while (left < right) {
            const mid = left + Math.floor((right - left) / 2);

            if (tails[mid] < value) {
                left = mid + 1;
            } else {
                right = mid;
            }
        }

        const position = left;

        if (position > 0) {
            previous[i] = tailIndices[position - 1];
        }

        if (position === tails.length) {
            tails.push(value);
            tailIndices.push(i);
        } else {
            tails[position] = value;
            tailIndices[position] = i;
        }
    }

    // Reconstruct the LIS using predecessor indices.
    const sequence = [];
    let current = tailIndices[tailIndices.length - 1];

    while (current !== -1) {
        sequence.push(nums[current]);
        current = previous[current];
    }

    sequence.reverse();

    return {
        length: tails.length,
        sequence
    };
}

function parseInput(input) {
    const trimmed = input.trim();

    if (trimmed.length === 0) {
        throw new Error("Input cannot be empty.");
    }

    const tokens = trimmed.split(/\s+/);

    if (!tokens.every(token => /^[+-]?\d+$/.test(token))) {
        throw new Error("All inputs must be valid integers.");
    }

    const values = tokens.map(Number);

    if (!values.every(Number.isSafeInteger)) {
        throw new Error("Input contains an unsafe integer.");
    }

    const n = values[0];

    if (n < 0 || !Number.isSafeInteger(n)) {
        throw new Error("Array size must be a non-negative integer.");
    }

    if (values.length !== n + 1) {
        throw new Error(
            `Expected ${n} array elements, received ${values.length - 1}.`
        );
    }

    const nums = values.slice(1);

    for (const value of nums) {
        if (value < INT_MIN || value > INT_MAX) {
            throw new Error(
                "Array elements must be signed 32-bit integers."
            );
        }
    }

    return nums;
}

async function main() {
    const rl = readline.createInterface({
        input: process.stdin,
        crlfDelay: Infinity
    });

    const lines = [];

    for await (const line of rl) {
        lines.push(line);
    }

    try {
        const nums = parseInput(lines.join("\n"));

        const result = longestIncreasingSubsequence(nums);

        console.log("LIS Length:", result.length);
        console.log("LIS Sequence:", result.sequence.join(" "));

    } catch (error) {
        console.error("Error:", error.message);
        process.exitCode = 1;
    }
}

main();
