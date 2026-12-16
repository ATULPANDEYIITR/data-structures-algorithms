#include <cstdint>
#include <cstdlib>
#include <exception>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string>
#include <utility>
#include <vector>

using namespace std;

using U64 = uint64_t;

constexpr U64 MAX_SAFE = (1ULL << 53) - 1;

struct Analysis {
    vector<pair<string, U64>> results;
    vector<pair<string, bool>> identities;
};

U64 parseUnsigned(const string& input, const string& name) {
    if (input.empty() || input.front() == '-') {
        throw invalid_argument(name + " must be non-negative.");
    }

    size_t position = 0;
    unsigned long long value;

    try {
        value = stoull(input, &position);
    } catch (const exception&) {
        throw invalid_argument("Invalid integer for " + name);
    }

    if (position != input.size() || value > MAX_SAFE) {
        throw invalid_argument(name + " exceeds the supported range.");
    }

    return static_cast<U64>(value);
}

void validate(U64 a, U64 b, unsigned width, unsigned shift) {
    if (width < 1 || width > 53) {
        throw invalid_argument("Width must be between 1 and 53.");
    }

    if (shift >= width) {
        throw invalid_argument("Shift must be between 0 and width - 1.");
    }

    U64 limit = 1ULL << width;

    if (a >= limit || b >= limit) {
        throw invalid_argument("Operands must fit within the selected width.");
    }
}

string binary(U64 value, unsigned width) {
    string result(width, '0');

    for (unsigned i = 0; i < width; ++i) {
        if ((value >> i) & 1ULL) {
            result[width - 1 - i] = '1';
        }
    }

    return result;
}

unsigned countSetBits(U64 value) {
    return static_cast<unsigned>(__builtin_popcountll(value));
}

bool isPowerOfTwo(U64 value) {
    return value != 0 && (value & (value - 1)) == 0;
}

Analysis analyzeBits(U64 a, U64 b, unsigned width, unsigned shift) {
    validate(a, b, width, shift);

    const U64 mask = (1ULL << width) - 1;

    Analysis analysis;

    analysis.results = {
        {"AND", a & b},
        {"OR", a | b},
        {"XOR", a ^ b},
        {"NOT A", (~a) & mask},
        {"NOT B", (~b) & mask},
        {"LEFT SHIFT A", (a << shift) & mask},
        {"RIGHT SHIFT A", a >> shift},
        {"MASK", mask},
        {"SET BITS A", countSetBits(a)},
        {"SET BITS B", countSetBits(b)},
        {"IS A POWER OF TWO", isPowerOfTwo(a)},
        {"IS B POWER OF TWO", isPowerOfTwo(b)},
        {"LOWEST SET BIT A", a & (~a + 1)}
    };

    analysis.identities = {
        {"a AND a = a", (a & a) == a},
        {"a OR a = a", (a | a) == a},
        {"a XOR a = 0", (a ^ a) == 0},
        {"a XOR 0 = a", (a ^ 0) == a},
        {"a AND 0 = 0", (a & 0) == 0},
        {"a OR 0 = a", (a | 0) == a},
        {"a AND NOT a = 0", (a & ((~a) & mask)) == 0},
        {"a OR NOT a = mask", (a | ((~a) & mask)) == mask},
        {"XOR is commutative", (a ^ b) == (b ^ a)},
        {"XOR is associative", ((a ^ b) ^ 1ULL) == (a ^ (b ^ 1ULL))}
    };

    return analysis;
}

void display(U64 a, U64 b, unsigned width, unsigned shift) {
    Analysis analysis = analyzeBits(a, b, width, shift);

    cout << "\nBIT MANIPULATION FUNDAMENTALS\n";
    cout << string(60, '=') << '\n';

    cout << "Operand A: " << a << "  " << binary(a, width) << '\n';
    cout << "Operand B: " << b << "  " << binary(b, width) << '\n';
    cout << "Bit width: " << width << '\n';
    cout << "Shift: " << shift << '\n';

    cout << "\nBITWISE OPERATIONS\n";
    cout << string(60, '-') << '\n';

    for (const auto& [name, value] : analysis.results) {
        cout << name << ": " << value;

        if (name.find("POWER OF TWO") == string::npos) {
            cout << "  " << binary(value, width);
        }

        cout << '\n';
    }

    cout << "\nBITWISE IDENTITIES\n";
    cout << string(60, '-') << '\n';

    bool allPassed = true;

    for (const auto& [name, passed] : analysis.identities) {
        cout << name << ": " << (passed ? "PASS" : "FAIL") << '\n';
        allPassed = allPassed && passed;
    }

    cout << "\nALL IDENTITIES: "
         << (allPassed ? "PASS" : "FAIL") << '\n';
}

int main(int argc, char* argv[]) {
    try {
        if (argc > 5) {
            throw invalid_argument(
                "Usage: ./bitwise [a] [b] [width] [shift]"
            );
        }

        U64 a = argc > 1 ? parseUnsigned(argv[1], "A") : 13;
        U64 b = argc > 2 ? parseUnsigned(argv[2], "B") : 7;

        unsigned width = argc > 3
            ? static_cast<unsigned>(parseUnsigned(argv[3], "Width"))
            : 8;

        unsigned shift = argc > 4
            ? static_cast<unsigned>(parseUnsigned(argv[4], "Shift"))
            : 2;

        display(a, b, width, shift);
    } catch (const exception& error) {
        cerr << "Error: " << error.what() << '\n';
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}
