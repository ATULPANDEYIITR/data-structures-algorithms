import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Scanner;

/**
 * Longest Increasing Subsequence (LIS)
 *
 * Algorithm:
 *   Dynamic Programming + Binary Search + Sequence Reconstruction
 *
 * Time Complexity: O(n log n)
 * Space Complexity: O(n)
 *
 * Input:
 *   First integer: n
 *   Next n integers: array elements
 */
public class Main {

    static class LISResult {
        final int length;
        final List<Integer> sequence;

        LISResult(int length, List<Integer> sequence) {
            this.length = length;
            this.sequence = sequence;
        }
    }

    /**
     * Computes the longest strictly increasing subsequence.
     */
    public static LISResult longestIncreasingSubsequence(int[] nums) {

        int n = nums.length;

        if (n == 0) {
            return new LISResult(0, new ArrayList<>());
        }

        // Minimum possible tail for each subsequence length.
        List<Integer> tails = new ArrayList<>();

        // Original indices of the tail elements.
        List<Integer> tailIndices = new ArrayList<>();

        // Predecessor indices for reconstructing the LIS.
        int[] previous = new int[n];

        java.util.Arrays.fill(previous, -1);

        for (int i = 0; i < n; i++) {

            int value = nums[i];

            // Find first element >= value.
            int left = 0;
            int right = tails.size();

            while (left < right) {

                int mid = left + (right - left) / 2;

                if (tails.get(mid) < value) {
                    left = mid + 1;
                } else {
                    right = mid;
                }
            }

            int position = left;

            if (position > 0) {
                previous[i] = tailIndices.get(position - 1);
            }

            if (position == tails.size()) {
                tails.add(value);
                tailIndices.add(i);
            } else {
                tails.set(position, value);
                tailIndices.set(position, i);
            }
        }

        // Reconstruct the actual subsequence.
        List<Integer> sequence = new ArrayList<>();

        int current = tailIndices.get(tailIndices.size() - 1);

        while (current != -1) {
            sequence.add(nums[current]);
            current = previous[current];
        }

        Collections.reverse(sequence);

        return new LISResult(tails.size(), sequence);
    }

    /**
     * Reads and validates input.
     */
    private static int[] readInput(Scanner scanner) {

        if (!scanner.hasNext()) {
            throw new IllegalArgumentException(
                "Input cannot be empty."
            );
        }

        if (!scanner.hasNextInt()) {
            throw new IllegalArgumentException(
                "Array size must be a valid integer."
            );
        }

        int n = scanner.nextInt();

        if (n < 0) {
            throw new IllegalArgumentException(
                "Array size cannot be negative."
            );
        }

        int[] nums = new int[n];

        for (int i = 0; i < n; i++) {

            if (!scanner.hasNext()) {
                throw new IllegalArgumentException(
                    "Insufficient array elements."
                );
            }

            if (!scanner.hasNextInt()) {
                throw new IllegalArgumentException(
                    "Array elements must be signed 32-bit integers."
                );
            }

            nums[i] = scanner.nextInt();
        }

        if (scanner.hasNext()) {
            throw new IllegalArgumentException(
                "Unexpected extra input after array elements."
            );
        }

        return nums;
    }

    public static void main(String[] args) {

        try (Scanner scanner = new Scanner(System.in)) {

            int[] nums = readInput(scanner);

            LISResult result = longestIncreasingSubsequence(nums);

            System.out.println("LIS Length: " + result.length);

            System.out.print("LIS Sequence:");

            for (int value : result.sequence) {
                System.out.print(" " + value);
            }

            System.out.println();

        } catch (IllegalArgumentException error) {

            System.err.println("Error: " + error.getMessage());
            System.exit(1);

        }
    }
}
