'use strict';

/**
 * Two-dimensional dynamic programming workbench.
 *
 * Node.js 18+.
 *
 * Implements:
 * - Unique paths
 * - Obstacle-aware path counting
 * - Minimum path sum
 * - Minimum path with reconstruction
 * - Maximal square
 * - Event-driven execution and result notifications
 */

const { EventEmitter } = require('node:events');

class GridValidationError extends Error {
    constructor(message) {
        super(message);
        this.name = 'GridValidationError';
    }
}

class GridDPService extends EventEmitter {
    constructor() {
        super();
        this.completedJobs = 0;
        this.failedJobs = 0;
        this.cache = new Map();
        this.maxCacheEntries = 100;
    }

    validateDimensions(rows, cols) {
        if (!Number.isSafeInteger(rows) ||
            !Number.isSafeInteger(cols) ||
            rows <= 0 ||
            cols <= 0) {
            throw new GridValidationError(
                'Grid dimensions must be positive safe integers.'
            );
        }

        if (rows * cols > 10_000_000) {
            throw new GridValidationError(
                'Grid exceeds the configured cell limit.'
            );
        }
    }

    validateGrid(grid, binary = false) {
        if (!Array.isArray(grid) || grid.length === 0) {
            throw new GridValidationError('Grid cannot be empty.');
        }

        if (!Array.isArray(grid[0]) || grid[0].length === 0) {
            throw new GridValidationError('Grid rows cannot be empty.');
        }

        const cols = grid[0].length;

        for (const row of grid) {
            if (!Array.isArray(row) || row.length !== cols) {
                throw new GridValidationError(
                    'Grid must be rectangular.'
                );
            }

            for (const value of row) {
                if (!Number.isSafeInteger(value)) {
                    throw new GridValidationError(
                        'Every cell must contain a safe integer.'
                    );
                }

                if (binary && value !== 0 && value !== 1) {
                    throw new GridValidationError(
                        'Binary grids must contain zero or one.'
                    );
                }
            }
        }

        this.validateDimensions(grid.length, cols);

        return {
            rows: grid.length,
            cols
        };
    }

    validateObstacles(grid) {
        return this.validateGrid(grid, true);
    }

    uniquePaths(rows, cols) {
        this.validateDimensions(rows, cols);

        const dp = new Array(cols).fill(1);

        for (let i = 1; i < rows; i++) {
            for (let j = 1; j < cols; j++) {
                dp[j] += dp[j - 1];
            }
        }

        return dp[cols - 1];
    }

    uniquePathsWithObstacles(obstacles) {
        const { rows, cols } = this.validateObstacles(obstacles);

        const dp = new Array(cols).fill(0);

        if (obstacles[0][0] === 1) {
            return 0;
        }

        dp[0] = 1;

        for (let i = 0; i < rows; i++) {
            for (let j = 0; j < cols; j++) {
                if (obstacles[i][j] === 1) {
                    dp[j] = 0;
                } else if (j > 0) {
                    dp[j] += dp[j - 1];
                }
            }
        }

        return dp[cols - 1];
    }

    minimumPathSum(grid) {
        const { rows, cols } = this.validateGrid(grid);

        const dp = new Array(cols).fill(0);

        dp[0] = grid[0][0];

        for (let j = 1; j < cols; j++) {
            dp[j] = dp[j - 1] + grid[0][j];
        }

        for (let i = 1; i < rows; i++) {
            dp[0] += grid[i][0];

            for (let j = 1; j < cols; j++) {
                dp[j] = grid[i][j] +
                    Math.min(dp[j], dp[j - 1]);
            }
        }

        return dp[cols - 1];
    }

    minimumPathWithObstacles(grid, obstacles) {
        const dimensions = this.validateGrid(grid);
        const obstacleDimensions = this.validateObstacles(obstacles);

        if (dimensions.rows !== obstacleDimensions.rows ||
            dimensions.cols !== obstacleDimensions.cols) {
            throw new GridValidationError(
                'Cost grid and obstacle grid dimensions must match.'
            );
        }

        const { rows, cols } = dimensions;

        if (obstacles[0][0] || obstacles[rows - 1][cols - 1]) {
            return null;
        }

        const dp = Array.from(
            { length: rows },
            () => new Array(cols).fill(null)
        );

        const parent = Array.from(
            { length: rows },
            () => new Array(cols).fill(null)
        );

        dp[0][0] = grid[0][0];

        for (let i = 0; i < rows; i++) {
            for (let j = 0; j < cols; j++) {
                if (obstacles[i][j] || (i === 0 && j === 0)) {
                    continue;
                }

                let best = null;
                let previous = null;

                if (i > 0 && dp[i - 1][j] !== null) {
                    best = dp[i - 1][j];
                    previous = [i - 1, j];
                }

                if (j > 0 && dp[i][j - 1] !== null) {
                    if (best === null || dp[i][j - 1] < best) {
                        best = dp[i][j - 1];
                        previous = [i, j - 1];
                    }
                }

                if (best !== null) {
                    dp[i][j] = best + grid[i][j];
                    parent[i][j] = previous;
                }
            }
        }

        const cost = dp[rows - 1][cols - 1];

        if (cost === null) {
            return null;
        }

        const path = [];
        let current = [rows - 1, cols - 1];

        while (current !== null) {
            path.push(current);

            const [i, j] = current;
            current = parent[i][j];
        }

        path.reverse();

        return Object.freeze({
            cost,
            path: Object.freeze(path.map(
                cell => Object.freeze([...cell])
            ))
        });
    }

    maximalSquare(matrix) {
        const { rows, cols } = this.validateGrid(matrix, true);

        const dp = new Array(cols + 1).fill(0);
        let maximumSide = 0;

        for (let i = 1; i <= rows; i++) {
            let diagonal = 0;

            for (let j = 1; j <= cols; j++) {
                const previousTop = dp[j];

                if (matrix[i - 1][j - 1] === 1) {
                    dp[j] = 1 + Math.min(
                        dp[j],
                        dp[j - 1],
                        diagonal
                    );

                    maximumSide = Math.max(maximumSide, dp[j]);
                } else {
                    dp[j] = 0;
                }

                diagonal = previousTop;
            }
        }

        return maximumSide * maximumSide;
    }

    /**
     * Event-driven job execution.
     * Each operation reports success or failure independently.
     */
    async executeJob(jobName, operation) {
        if (typeof jobName !== 'string' ||
            jobName.length === 0 ||
            typeof operation !== 'function') {
            throw new GridValidationError('Invalid job definition.');
        }

        this.emit('jobStarted', { jobName });

        try {
            // Yield to the event loop before performing computation.
            await new Promise(resolve => setImmediate(resolve));

            const result = operation();

            this.completedJobs++;

            const event = Object.freeze({
                jobName,
                result,
                completedJobs: this.completedJobs
            });

            this.emit('jobCompleted', event);

            return result;
        } catch (error) {
            this.failedJobs++;

            this.emit('jobFailed', {
                jobName,
                message: error.message,
                failedJobs: this.failedJobs
            });

            throw error;
        }
    }

    getMetrics() {
        return Object.freeze({
            completedJobs: this.completedJobs,
            failedJobs: this.failedJobs,
            cachedEntries: this.cache.size
        });
    }
}

async function main() {
    const service = new GridDPService();

    service.on('jobStarted', ({ jobName }) => {
        console.log(`Started: ${jobName}`);
    });

    service.on('jobCompleted', ({ jobName, result }) => {
        console.log(`Completed: ${jobName}`, result);
    });

    service.on('jobFailed', ({ jobName, message }) => {
        console.error(`Failed: ${jobName}: ${message}`);
    });

    const obstacleGrid = [
        [0, 0, 0],
        [0, 1, 0],
        [0, 0, 0]
    ];

    const costGrid = [
        [1, 3, 1],
        [1, 5, 1],
        [4, 2, 1]
    ];

    const binaryMatrix = [
        [1, 0, 1, 0, 0],
        [1, 0, 1, 1, 1],
        [1, 1, 1, 1, 1],
        [1, 0, 0, 1, 0]
    ];

    const jobs = [
        [
            'Unique Paths',
            () => service.uniquePaths(3, 7),
            28
        ],
        [
            'Obstacle Paths',
            () => service.uniquePathsWithObstacles(obstacleGrid),
            2
        ],
        [
            'Minimum Path Sum',
            () => service.minimumPathSum(costGrid),
            7
        ],
        [
            'Maximal Square',
            () => service.maximalSquare(binaryMatrix),
            4
        ]
    ];

    // Independent jobs can be scheduled concurrently.
    const results = await Promise.all(
        jobs.map(async ([name, operation, expected]) => {
            const result = await service.executeJob(name, operation);

            if (result !== expected) {
                throw new Error(`Unexpected result for ${name}.`);
            }

            return result;
        })
    );

    console.log('\nJob results:', results);

    const reconstructed = service.minimumPathWithObstacles(
        costGrid,
        obstacleGrid
    );

    console.log('\nMinimum path reconstruction:', reconstructed);

    // A blocked destination is an unreachable state.
    const unreachable = service.minimumPathWithObstacles(
        [[1, 2], [3, 4]],
        [[0, 1], [1, 0]]
    );

    console.log('Unreachable destination:', unreachable);

    // Negative cell costs remain valid for right/down movement.
    console.log(
        'Negative-cost example:',
        service.minimumPathWithObstacles(
            [[-2, 3], [1, -5]],
            [[0, 0], [0, 0]]
        )
    );

    // Validation failure must not affect successful job results.
    try {
        service.uniquePaths(0, 3);
    } catch (error) {
        console.log('Validation correctly rejected input:', error.message);
    }

    console.log('\nService metrics:', service.getMetrics());
}

main().catch(error => {
    console.error('Application failure:', error.message);
    process.exitCode = 1;
});
