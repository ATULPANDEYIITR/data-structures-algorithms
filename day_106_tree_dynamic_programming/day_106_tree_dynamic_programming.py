#!/usr/bin/env python3
"""
Tree Dynamic Programming
Features:
1. Subtree sum for every node.
2. Maximum-weight independent set.
3. Tree diameter.
4. Sum of distances from every node to all other nodes.
5. Iterative traversal to avoid recursion-depth limitations.

Input:
n
w1 w2 ... wn
u1 v1
...
u(n-1) v(n-1)

Nodes are numbered from 1 to n.
"""

import sys
from collections import deque
from typing import List, Tuple


def solve() -> None:
    def read_input() -> Tuple[int, List[int], List[List[int]]]:
        tokens = list(map(int, sys.stdin.buffer.read().split()))

        if not tokens:
            raise ValueError("Input is empty.")

        n = tokens[0]

        if n < 1:
            raise ValueError("The tree must contain at least one node.")

        expected = 1 + n + 2 * (n - 1)
        if len(tokens) != expected:
            raise ValueError("Invalid input size.")

        weights = tokens[1:n + 1]
        adjacency = [[] for _ in range(n)]

        pos = n + 1
        for _ in range(n - 1):
            u, v = tokens[pos] - 1, tokens[pos + 1] - 1
            pos += 2

            if not (0 <= u < n and 0 <= v < n):
                raise ValueError("Edge contains an invalid node.")

            if u == v:
                raise ValueError("Self-loops are not allowed.")

            adjacency[u].append(v)
            adjacency[v].append(u)

        return n, weights, adjacency

    def build_order(adjacency: List[List[int]]):
        n = len(adjacency)
        parent = [-1] * n
        depth = [0] * n
        order = []
        parent[0] = 0

        stack = [0]

        while stack:
            u = stack.pop()
            order.append(u)

            for v in adjacency[u]:
                if v == parent[u]:
                    continue

                if parent[v] != -1:
                    raise ValueError("Input contains a cycle.")

                parent[v] = u
                depth[v] = depth[u] + 1
                stack.append(v)

        if len(order) != n:
            raise ValueError("Input tree is disconnected.")

        return parent, depth, order

    def bfs_farthest(start: int, adjacency: List[List[int]]):
        n = len(adjacency)
        distances = [-1] * n
        distances[start] = 0
        queue = deque([start])

        farthest = start

        while queue:
            u = queue.popleft()

            if distances[u] > distances[farthest]:
                farthest = u

            for v in adjacency[u]:
                if distances[v] == -1:
                    distances[v] = distances[u] + 1
                    queue.append(v)

        return farthest, distances[farthest]

    n, weights, adjacency = read_input()
    parent, depth, order = build_order(adjacency)

    # 1. Subtree sums and maximum-weight independent set.
    subtree_sum = weights[:]
    subtree_size = [1] * n

    dp_take = weights[:]
    dp_skip = [0] * n

    for u in reversed(order):
        for v in adjacency[u]:
            if v == parent[u] or v == u:
                continue

            subtree_sum[u] += subtree_sum[v]
            subtree_size[u] += subtree_size[v]

            dp_take[u] += dp_skip[v]
            dp_skip[u] += max(dp_take[v], dp_skip[v])

    max_independent_set = max(dp_take[0], dp_skip[0])

    # 2. Rerooting DP: sum of distances from each node.
    distance_sum = [0] * n
    distance_sum[0] = sum(depth)

    for u in order:
        for v in adjacency[u]:
            if parent[v] == u:
                distance_sum[v] = (
                    distance_sum[u] + n - 2 * subtree_size[v]
                )

    # 3. Tree diameter using two BFS traversals.
    endpoint, _ = bfs_farthest(0, adjacency)
    _, diameter = bfs_farthest(endpoint, adjacency)

    print("Subtree sums:")
    print(*subtree_sum)

    print("Maximum weight independent set:")
    print(max_independent_set)

    print("Tree diameter:")
    print(diameter)

    print("Sum of distances:")
    print(*distance_sum)


if __name__ == "__main__":
    try:
        solve()
    except (ValueError, IndexError) as exc:
        print(f"Input error: {exc}", file=sys.stderr)
        sys.exit(1)
