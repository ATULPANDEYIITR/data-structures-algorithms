# Segment Trees

## 1. Project overview
A segment tree stores aggregates for intervals of an array. This project implements range-sum queries and range-add updates with lazy propagation. The data structure avoids scanning every element for each operation.

## 2. Tree representation
Each node represents an inclusive interval [left,right]. Its stored sum is the sum of all values in that interval. A leaf represents one array element. An internal node stores the sum of its two children.

A recursive tree is commonly stored in arrays: node i has children 2*i and 2*i+1. Allocating roughly four times the input size is a standard safe bound for this representation.

## 3. Lazy propagation
If an update fully covers a node interval, the implementation updates that node's sum by delta multiplied by interval length and records delta in the node's lazy field. It does not immediately visit every descendant.

Before descending into a partially covered node, push its pending delta to both children. Each child adjusts its sum and accumulates its own lazy value. Clear the parent's pending value, recurse only into overlapping children, and recompute the parent's sum from the children.

This makes repeated full-range updates efficient while preserving correct future partial queries.

## 4. Operations
- Build: construct the tree from an input array.
- Range add: add delta to every element in an inclusive interval.
- Range sum: return the sum of an inclusive interval.
- Push: propagate a deferred update when a partial operation needs child information.

All ranges are zero-based and inclusive in the Python, JavaScript, C++, and Java implementations. PostgreSQL uses one-based array positions to match its array conventions.

## 5. Worked example
Start with [2,1,5,3,4,7]. The sum on indices 1 through 4 is 13. Add 10 to indices 1 through 3. The updated array is [2,11,15,13,4,7]. The sum on indices 1 through 4 becomes 43, and the whole-array sum becomes 52.

## 6. Execution
| Language | Command |
|---|---|
| Python | python day_117_segment_trees.py |
| JavaScript | node day_117_segment_trees.js |
| C++17 | g++ -std=c++17 -O2 -Wall -Wextra -pedantic day_117_segment_trees.cpp -o day117 && ./day117 |
| Java 17 | javac day_117_segment_trees.java && java Day117SegmentTrees |
| PostgreSQL | psql -d your_database -f day_117_segment_trees.sql |

## 7. Complexity
| Operation | Time | Extra space |
|---|---:|---:|
| Build | O(n) | O(n) |
| Range add | O(log n) for standard interval decomposition | O(log n) recursion stack |
| Range sum | O(log n) for standard interval decomposition | O(log n) recursion stack |
| Storage | — | O(n) |

The number of visited tree nodes for a range operation is proportional to the number of canonical interval pieces and their boundary paths.

## 8. SQL implementation
The PostgreSQL version stores node totals and lazy values in a temporary table. Three temporary-schema helper functions implement building, adding, and querying. The functions and table are isolated from the permanent application schema.

## 9. Validation and edge cases
The implementations reject empty source arrays and invalid ranges. Test a single-element array, a full-range update, a one-element update, repeated overlapping updates, negative deltas, and queries after several updates. Use a sufficiently wide sum type because range totals can exceed the input element type.

## 10. Learning outcomes
You should be able to explain interval decomposition, maintain parent aggregates, defer updates safely, push lazy values before partial descent, and choose a segment tree for dynamic range-query workloads.
