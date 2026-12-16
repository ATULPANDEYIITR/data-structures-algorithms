"use strict";

/*
 * Bit Manipulation Fundamentals
 * JavaScript implementation using BigInt.
 *
 * Demonstrates binary representation, bitwise operations,
 * shifts, masks, set-bit counting, and bitwise identities.
 */

const MAX_SAFE = (1n << 53n) - 1n;

function validateInputs(a, b, width, shift) {
    if (typeof a !== "bigint" || typeof b !== "bigint") {
        throw new TypeError("Operands must be BigInt values.");
    }

    if (a < 0n || b < 0n || a > MAX_SAFE || b > MAX_SAFE) {
        throw new RangeError("Operands must be non-negative safe integers.");
    }

    if (!Number.isInteger(width) || width < 1 || width > 53) {
        throw new RangeError("Width must be between 1 and 53.");
    }

    if (!Number.isInteger(shift) || shift < 0 || shift >= width) {
        throw new RangeError("Shift must be between 0 and width - 1.");
    }

    const limit = 1n << BigInt(width);

    if (a >= limit || b >= limit) {
        throw new RangeError("Operands must fit within the selected width.");
    }
}

function binary(value, width) {
    return value.toString(2).padStart(width, "0");
}

function countSetBits(value) {
    let count = 0;

    while (value > 0n) {
        value &= value - 1n;
        count++;
    }

    return count;
}

function isPowerOfTwo(value) {
    return value > 0n && (value & (value - 1n)) === 0n;
}

function analyzeBits(a, b, width, shift) {
    validateInputs(a, b, width, shift);

    const mask = (1n << BigInt(width)) - 1n;

    const results = {
        "AND": a & b,
        "OR": a | b,
        "XOR": a ^ b,
        "NOT A": (~a) & mask,
        "NOT B": (~b) & mask,
        "LEFT SHIFT A": (a << BigInt(shift)) & mask,
        "RIGHT SHIFT A": a >> BigInt(shift),
        "MASK": mask,
        "SET BITS A": BigInt(countSetBits(a)),
        "SET BITS B": BigInt(countSetBits(b)),
        "IS A POWER OF TWO": isPowerOfTwo(a),
        "IS B POWER OF TWO": isPowerOfTwo(b),
        "LOWEST SET BIT A": a & -a
    };

    const identities = {
        "a AND a = a": (a & a) === a,
        "a OR a = a": (a | a) === a,
        "a XOR a = 0": (a ^ a) === 0n,
        "a XOR 0 = a": (a ^ 0n) === a,
        "a AND 0 = 0": (a & 0n) === 0n,
        "a OR 0 = a": (a | 0n) === a,
        "a AND NOT a = 0": (a & ((~a) & mask)) === 0n,
        "a OR NOT a = mask": (a | ((~a) & mask)) === mask,
        "XOR is commutative": (a ^ b) === (b ^ a),
        "XOR is associative": ((a ^ b) ^ 1n) === (a ^ (b ^ 1n))
    };

    return { results, identities };
}

function display(a, b, width, shift) {
    const { results, identities } = analyzeBits(a, b, width, shift);

    console.log("\nBIT MANIPULATION FUNDAMENTALS");
    console.log("=".repeat(60));

    console.log(`Operand A: ${a}  ${binary(a, width)}`);
    console.log(`Operand B: ${b}  ${binary(b, width)}`);
    console.log(`Bit width: ${width}`);
    console.log(`Shift: ${shift}`);

    console.log("\nBITWISE OPERATIONS");
    console.log("-".repeat(60));

    for (const [operation, value] of Object.entries(results)) {
        if (typeof value === "boolean") {
            console.log(`${operation.padEnd(24)}: ${value}`);
        } else {
            console.log(
                `${operation.padEnd(24)}: ${value.toString().padStart(15)}  ` +
                binary(value, width)
            );
        }
    }

    console.log("\nBITWISE IDENTITIES");
    console.log("-".repeat(60));

    for (const [identity, passed] of Object.entries(identities)) {
        console.log(
            `${identity.padEnd(30)}: ${passed ? "PASS" : "FAIL"}`
        );
    }

    console.log(
        "\nALL IDENTITIES:",
        Object.values(identities).every(Boolean) ? "PASS" : "FAIL"
    );
}

function parseInteger(value, name) {
    if (!/^\d+$/.test(value)) {
        throw new Error(`${name} must be a non-negative integer.`);
    }

    return BigInt(value);
}

function main() {
    try {
        const args = process.argv.slice(2);

        if (args.length > 4) {
            throw new Error("Usage: node bitwise.js [a] [b] [width] [shift]");
        }

        const a = args.length > 0 ? parseInteger(args[0], "A") : 13n;
        const b = args.length > 1 ? parseInteger(args[1], "B") : 7n;

        const width = args.length > 2
            ? Number(args[2])
            : 8;

        const shift = args.length > 3
            ? Number(args[3])
            : 2;

        display(a, b, width, shift);
    } catch (error) {
        console.error(`Error: ${error.message}`);
        process.exitCode = 1;
    }
}

main();
