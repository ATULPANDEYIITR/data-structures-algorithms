# Longest Common Subsequence and Sequence Comparison

## 1. Problem Domain

Sequence comparison determines how two ordered collections relate to each other. The collections may represent:

- Text documents.
- Source-code versions.
- Biological sequences.
- Application logs.
- Configuration files.
- Records containing ordered events.
- Character strings and token arrays.

The implementations examine four related problems:

1. Longest Common Subsequence (LCS).
2. Longest Common Substring.
3. Edit Distance.
4. Sequence Similarity.

These problems use related dynamic programming techniques but measure different properties.

## 2. Fundamental Terminology

### 2.1 Sequence

A sequence is an ordered collection of elements.

For example:

`ABCBDAB`

Its elements are `A`, `B`, `C`, `B`, `D`, `A`, and `B`.

Sequence order matters. Repeated elements are permitted.

### 2.2 Subsequence

A subsequence preserves the relative order of selected elements but does not require them to be adjacent.

For example, `BCA` is a subsequence of `ABCBDAB`.

Elements can be omitted without changing the order of the remaining elements.

### 2.3 Substring

A substring is a contiguous portion of a sequence.

For example, `ABC` is a substring of `ABCBDAB`, whereas `ACB` is not.

The distinction between subsequence and substring is fundamental to these algorithms.

### 2.4 Longest Common Subsequence

The Longest Common Subsequence is the longest sequence that occurs as a subsequence in both input sequences.

For sequences:

- First: `ABCBDAB`
- Second: `BDCABA`

One valid LCS is `BCBA`.

The LCS is not necessarily unique. Different valid subsequences may have the same maximum length.

### 2.5 Longest Common Substring

The Longest Common Substring identifies the longest contiguous sequence shared by both inputs.

Unlike LCS, elements cannot be skipped.

A mismatch resets the current matching length.

### 2.6 Edit Distance

Levenshtein edit distance measures the minimum number of operations required to transform one sequence into another.

The standard operations are:

| Operation | Meaning | Cost |
|---|---|---:|
| Insert | Add an element | 1 |
| Delete | Remove an element | 1 |
| Replace | Change an element | 1 |
| Match | Preserve an identical element | 0 |

For `kitten` and `sitting`, the edit distance is 3.

The result represents the minimum transformation cost, not the number of different positions.

### 2.7 Sequence Similarity

A normalized similarity score can be calculated using:

\[
Similarity(A,B)=1-\frac{D(A,B)}{\max(|A|,|B|)}
\]

Where:

- \(D(A,B)\) is edit distance.
- \(|A|\) is the length of the first sequence.
- \(|B|\) is the length of the second sequence.

The score ranges from 0 to 1.

A score of 1 indicates identical sequences. Two empty sequences also receive a score of 1.

This normalization is one possible similarity measure. It should not be interpreted as a universal semantic similarity score.

## 3. Dynamic Programming Fundamentals

Dynamic programming divides a larger problem into smaller overlapping subproblems.

The solutions to previously calculated subproblems are stored and reused.

This avoids repeatedly solving the same smaller problems.

### 3.1 LCS Recurrence

Let \(DP[i][j]\) represent the LCS length of the first \(i\) elements of sequence A and the first \(j\) elements of sequence B.

The recurrence is:

\[
DP[i][j]=
\begin{cases}
DP[i-1][j-1]+1 & A[i-1]=B[j-1]\\
\max(DP[i-1][j],DP[i][j-1]) & A[i-1]\ne B[j-1]
\end{cases}
\]

Initial conditions:

\[
DP[i][0]=0
\]

\[
DP[0][j]=0
\]

The final LCS length is:

\[
DP[m][n]
\]

Where \(m\) and \(n\) are the input lengths.

### 3.2 DP Table Reconstruction

Calculating the LCS length is not sufficient when the actual subsequence is required.

Backtracking starts at the bottom-right cell.

- Equal elements indicate a diagonal match.
- Otherwise, move toward the neighboring cell with the greater value.
- Continue until reaching a boundary.
- Reverse the collected elements.

When both neighboring values are equal, multiple valid LCS results may exist.

The implementations use deterministic tie-breaking to produce reproducible results.

### 3.3 Longest Common Substring Recurrence

Let \(S[i][j]\) represent the length of the common contiguous suffix ending at positions \(i\) and \(j\).

\[
S[i][j]=
\begin{cases}
S[i-1][j-1]+1 & A[i-1]=B[j-1]\\
0 & A[i-1]\ne B[j-1]
\end{cases}
\]

The answer is the maximum value anywhere in the table.

Unlike LCS, the mismatch case resets the value to zero.

### 3.4 Edit Distance Recurrence

Let \(D[i][j]\) represent the minimum transformation cost.

\[
D[i][j]=\min
\begin{cases}
D[i-1][j]+1\\
D[i][j-1]+1\\
D[i-1][j-1]+1
\end{cases}
\]

The three alternatives represent deletion, insertion, and replacement.

When the current elements are equal, the diagonal cost is used without an additional operation.

Initial conditions:

\[
D[i][0]=i
\]

\[
D[0][j]=j
\]

The final answer is \(D[m][n]\).

## 4. Algorithm Comparison

| Algorithm | Main objective | Time complexity | Auxiliary space |
|---|---|---:|---:|
| LCS | Longest ordered common subsequence | O(mn) | O(mn) |
| LCS length optimization | LCS length only | O(mn) | O(min(m,n)) |
| Longest common substring | Longest contiguous match | O(mn) | O(n) |
| Levenshtein distance | Minimum transformation cost | O(mn) | O(min(m,n)) |
| Edit reconstruction | Minimum edit sequence | O(mn) | O(mn) |
| Hirschberg LCS | Reconstruct an LCS with reduced DP storage | O(mn) | O(min(m,n)) DP storage plus recursion and output |

Here, \(m\) and \(n\) are the lengths of the two sequences.

The Hirschberg implementation reduces dynamic programming storage by dividing the first sequence into smaller portions and finding an appropriate split in the second sequence.

The output itself requires additional memory.

## 5. Python Implementation

The Python implementation provides a complete sequence-analysis workflow.

### Main components

| Component | Responsibility |
|---|---|
| `OperationType` | Defines edit operation categories |
| `EditOperation` | Represents an individual transformation |
| `ComparisonResult` | Stores comparison output |
| `lcs_table()` | Builds the complete LCS table |
| `longest_common_subsequence()` | Reconstructs an LCS |
| `lcs_length_optimized()` | Calculates LCS length with reduced storage |
| `hirschberg_lcs()` | Reconstructs an LCS using linear-space DP rows |
| `longest_common_substring()` | Finds the longest contiguous match |
| `edit_distance()` | Calculates weighted edit distance |
| `edit_operations()` | Reconstructs an optimal unit-cost edit script |
| `similarity_ratio()` | Calculates normalized similarity |
| `compare_sequences()` | Produces a consolidated comparison |
| `compare_many()` | Performs pairwise comparisons |
| `save_report()` | Writes a JSON report |

### Important design decisions

Python lists represent DP rows and tables. Dataclasses provide structured result objects, while enums prevent inconsistent operation names.

The implementation separates distance calculation from edit-script reconstruction.

This is important because calculating only the minimum distance requires two DP rows, whereas reconstructing the operations requires access to the complete DP table.

The JSON reporting function uses a temporary file followed by an atomic replacement operation where supported.

### Advanced concepts

The implementation includes:

- Weighted insertion, deletion, and replacement costs.
- Linear-space LCS reconstruction.
- Repeated-subsequence detection.
- Pairwise comparison of multiple named sequences.
- Input validation.
- Structured exception handling.
- Automated assertions.
- Execution-time measurement.

The edit-operation reconstruction uses unit costs. Weighted edit distance and unit-cost edit-script reconstruction are deliberately separate operations.

## 6. JavaScript Implementation

The JavaScript implementation uses an event-driven service model.

### Main components

| Component | Responsibility |
|---|---|
| `SequenceValidationError` | Input validation failures |
| `ComparisonError` | Comparison and persistence failures |
| `lcsTable()` | Full LCS dynamic programming |
| `lcsLengthOptimized()` | Reduced-memory LCS |
| `hirschbergLCS()` | Linear-space LCS reconstruction |
| `editDistance()` | Weighted edit distance |
| `editScript()` | Transformation reconstruction |
| `ComparisonService` | Coordinates comparison requests |
| `EventEmitter` | Publishes comparison events |
| `saveReport()` | Persists JSON output |

### Event-driven architecture

The service emits three operational events:

- `comparisonCompleted`
- `comparisonFailed`
- `cacheHit`

This separates computation from monitoring and application behavior.

A consumer can subscribe to these events without changing the algorithms.

### Asynchronous batch processing

`compareBatch()` accepts multiple comparison requests.

A bounded worker pool controls how many requests are processed concurrently.

Each request produces an individual result or an error object.

The result positions remain consistent with the original request order.

The operations are asynchronous at the service interface, but the dynamic programming calculations themselves are synchronous CPU operations. The worker pool does not create parallel CPU execution in a single Node.js event loop.

For substantial workloads, worker threads or separate processes would be more suitable.

### Cache management

The service maintains a bounded `Map` cache.

When the cache reaches its configured capacity, the oldest inserted entry is removed.

This provides a simple insertion-order eviction strategy.

Cache keys use serialized token sequences, preserving distinctions between different sequence inputs.

### Unicode handling

JavaScript strings are converted with `Array.from()`.

This allows iteration over Unicode code points instead of UTF-16 code units.

It does not perform grapheme-cluster segmentation or Unicode normalization.

## 7. C++17 Implementation

The C++ implementation focuses on algorithmic efficiency, explicit domain modeling, and resource control.

### Main components

| Component | Responsibility |
|---|---|
| `Sequence` | Represents ordered input elements |
| `EditType` | Defines transformation categories |
| `EditOperation` | Stores transformation details |
| `EditCosts` | Configures edit operation costs |
| `ComparisonResult` | Stores consolidated results |
| `SequenceEngine` | Provides comparison algorithms |
| `ComparisonRepository` | Stores named comparison results |
| `ValidationError` | Reports invalid inputs |

### Memory management

The full DP table is used when reconstruction is necessary.

The optimized LCS and edit-distance methods use two rows.

`std::vector` manages dynamic storage, and `std::optional` represents values that do not exist for particular operations.

For example:

- An insertion has no source value.
- A deletion has no target value.
- A replacement has both values.

### Domain separation

`SequenceEngine` contains the algorithms.

`ComparisonRepository` manages comparison records.

This separation prevents the storage mechanism from becoming coupled to the mathematical implementation.

### Error handling

The program handles:

- Excessive input length.
- Invalid edit costs.
- Duplicate comparison identifiers.
- Missing comparison records.
- Arithmetic overflow checks.
- File creation and write failures.

The demonstration accepts ASCII strings. The algorithm's token representation can support other element types, but production Unicode text processing requires an explicit Unicode decoding layer.

## 8. Java 17 Implementation

The Java implementation uses an enterprise service-oriented design.

### Domain model

The principal domain records are:

- `ComparisonRequest`
- `ComparisonResult`
- `EditOperation`
- `EditCosts`

Records provide immutable data carriers.

The `ComparisonPolicy` interface defines a validation boundary.

`LengthPolicy` implements the maximum sequence-length requirement.

### Service architecture

The `ComparisonService` performs comparison requests.

The `ComparisonRegistry` maintains request execution states.

`ComparisonState` controls permitted transitions.

The state machine is:

`PENDING → PROCESSING → COMPLETED`

A processing failure produces:

`PROCESSING → FAILED`

Terminal states cannot be changed through the implemented state machine.

### Concurrent execution

The application uses:

- `ExecutorService`
- `CompletableFuture`
- A bounded thread pool
- Immutable comparison results

Independent requests can be submitted concurrently.

A production implementation should also include request deadlines, cancellation propagation, queue limits, monitoring, and explicit handling of individual failed futures.

### Reporting

`ReportWriter` generates CSV output.

It escapes CSV values, uses UTF-8, writes to a temporary file, and attempts an atomic move.

If the filesystem does not support atomic moves, it uses a replacement move.

### Unicode processing

Java converts strings into Unicode code-point arrays.

This prevents supplementary characters, such as many emoji, from being treated as two separate UTF-16 elements.

Grapheme clusters and normalization remain separate concerns.

## 9. PostgreSQL Database Design

The PostgreSQL implementation provides persistent storage and reporting for sequence-comparison workloads.

It separates sequence data, comparison requests, algorithm execution, results, and edit operations.

### Relational structure

| Table | Purpose |
|---|---|
| `sequences` | Stores registered input sequences |
| `sequence_versions` | Preserves sequence versions |
| `comparison_policies` | Stores comparison constraints |
| `comparison_requests` | Tracks submitted requests |
| `algorithm_executions` | Records individual algorithm executions |
| `comparison_results` | Stores calculated comparison results |
| `edit_operations` | Stores individual transformation operations |
| `comparison_audit` | Tracks request-state changes |

### Data relationships

`sequences`  
→ `comparison_requests`  
→ `algorithm_executions`  
→ `comparison_results`  
→ `edit_operations`

`comparison_policies` determines the permitted input size and calculation requirements.

### Database integrity

The database uses:

- Primary keys.
- Foreign keys.
- Unique constraints.
- Check constraints.
- Partial indexes.
- JSONB metadata.
- Generated columns.
- Status enums.
- Validation triggers.
- Audit triggers.

The sequence hash is stored as supplied by the application. The SQL script uses SHA-256 to calculate hashes for its sample data.

A production ingestion service must calculate and verify hashes whenever sequence content changes.

### Transaction handling

`process_comparison_request()` locks a request row using `FOR UPDATE`.

This prevents multiple workers from simultaneously processing the same pending request.

The procedure checks eligibility and creates execution records within the calling transaction.

`complete_comparison()` checks that all registered executions have completed and that a result exists before finalizing a request.

The SQL implementation does not claim to calculate the dynamic programming algorithms inside PostgreSQL. The application layer calculates the algorithms and submits the results.

### Performance indexes

The partial queue index supports pending-request retrieval.

The result indexes support similarity and edit-distance filtering.

The execution indexes support algorithm-performance reports.

The audit index supports chronological request-history retrieval.

## 10. Practical Sequence Comparison Workflow

The complete processing workflow is:

1. Register the original sequence.
2. Register the target sequence.
3. Validate both inputs.
4. Select a comparison policy.
5. Submit a comparison request.
6. Check request eligibility.
7. Start the comparison.
8. Execute the selected algorithms.
9. Calculate the LCS.
10. Calculate the longest common substring.
11. Calculate edit distance.
12. Reconstruct edit operations when required.
13. Calculate normalized similarity.
14. Persist the results.
15. Validate the stored result.
16. Complete the request.
17. Produce comparison reports.

The mathematical algorithms remain independent of the database lifecycle.

## 11. Choosing the Appropriate Algorithm

| Requirement | Appropriate algorithm |
|---|---|
| Identify shared ordered elements | LCS |
| Compare contiguous matching sections | Longest common substring |
| Count minimum transformations | Levenshtein distance |
| Display exact changes | Edit-script reconstruction |
| Calculate only the LCS length | Space-optimized LCS |
| Reconstruct an LCS with reduced DP storage | Hirschberg |
| Compare multiple versions | Pairwise comparison |
| Rank approximate textual matches | Normalized edit-distance similarity |

### Source-code comparison

LCS can identify ordered common elements between two versions.

Longest common substring can identify unchanged contiguous regions.

Edit scripts can identify insertions, deletions, and replacements.

These techniques form useful foundations for comparison systems, but they are not complete replacements for production source-code diff algorithms. Real source-code comparison may require tokenization, syntax trees, move detection, and line-oriented heuristics.

### Biological sequence comparison

DNA sequences can be represented as ordered nucleotide symbols.

LCS provides an order-preserving comparison, while substring matching identifies exact contiguous regions.

For biological applications, the cost model may need to account for substitutions, gaps, scoring matrices, and biological alignment constraints. Standard Levenshtein distance does not model all such requirements.

### Document comparison

LCS can identify preserved words or tokens.

Longest common substring can identify unchanged passages.

Edit distance can estimate the amount of textual modification.

Tokenization is important because character-level and word-level comparisons measure different properties.

## 12. Edge Cases and Limitations

The implementations account for several important conditions.

| Condition | Expected behavior |
|---|---|
| Both sequences empty | LCS length 0; edit distance 0; similarity 1 |
| One sequence empty | LCS length 0; edit distance equals the other length under unit costs |
| Identical sequences | Full-length LCS; zero edit distance |
| No common elements | Empty LCS and substring |
| Repeated elements | Multiple valid LCS solutions may exist |
| Multiple optimal alignments | Deterministic tie-breaking selects one |
| Negative edit costs | Rejected |
| Excessive input length | Rejected |
| Missing database records | Foreign-key or validation failure |
| Invalid request transitions | Rejected |
| Persistence failure | Report-writing operation fails explicitly |

### Unicode limitations

The implementations use different character representations.

Python strings operate on Unicode code points for ordinary iteration.

JavaScript uses Unicode code points through `Array.from()`.

Java uses `String.codePoints()`.

The C++ demonstration uses ASCII characters.

None of these implementations automatically handles all grapheme-cluster, normalization, or locale-specific equivalence requirements.

For example, a visually identical accented character may have different underlying Unicode representations.

Production comparison systems should define normalization and tokenization rules before calculating similarity.

### Complexity limitations

Standard dynamic programming has quadratic time complexity.

For very large sequences, the number of DP cells can become the main resource constraint.

Practical improvements may include:

- Rolling-row storage when only a score is needed.
- Hirschberg reconstruction when an actual LCS is needed with reduced DP storage.
- Tokenization to reduce the input size.
- Bounded edit-distance algorithms when a maximum acceptable distance is known.
- Workload limits and request queues.
- Specialized algorithms for sparse matches.

### Result interpretation

A high LCS length does not necessarily imply a low edit distance under every cost model.

Likewise, a high normalized similarity score does not establish semantic equivalence.

Algorithm selection must reflect the actual comparison objective.

## 13. Testing and Correctness

The five source implementations include executable examples and validation tests.

The principal test cases cover:

- A standard LCS example.
- A contiguous common-substring example.
- The `kitten` to `sitting` edit-distance example.
- Empty sequences.
- Identical sequences.
- Unicode supplementary characters in Python, JavaScript, and Java.
- Hirschberg reconstruction.
- Invalid edit costs.
- Edit-operation counts.

Important correctness invariants include:

1. The LCS must be a subsequence of both inputs.
2. The LCS length cannot exceed the length of either input.
3. The longest common substring must be contiguous in both inputs.
4. The reconstructed unit-cost edit script must have a number of non-match operations equal to the unit-cost edit distance.
5. The similarity score must remain between zero and one.
6. Rolling-row LCS must return the same length as the full-table implementation.

The PostgreSQL implementation enforces stored-data consistency and request-state integrity. It does not independently prove that an application-supplied LCS or edit distance is mathematically optimal.

For production deployments, independent algorithm verification should be performed at the application or testing layer.

## 14. Security and Operational Considerations

Sequence comparison may process source code, confidential documents, biological data, or operational logs.

Relevant controls include:

- Maximum input lengths.
- Request authentication and authorization.
- Parameterized database statements.
- Restricted database roles.
- Input validation.
- Controlled report destinations.
- File-system permissions.
- Audit retention.
- Bounded execution concurrency.
- Resource monitoring.
- Explicit failure handling.

Database transactions protect request processing from partial state changes.

The SQL schema separates algorithm execution records from final comparison results, allowing individual calculations to be monitored and audited.

The implementations are educational reference systems. A production service would also require authenticated APIs, workload isolation, retention policies, observability, and deployment-specific resource limits.
