from __future__ import annotations

from itertools import combinations

import pytest
from hypothesis import given, strategies as st

from leetcode_python.p0015_3_sum import Solution


@pytest.mark.parametrize(
    ('nums', 'expected'),
    [([-1, 0, 1, 2, -1, -4], [[-1, -1, 2], [-1, 0, 1]]), ([0, 1, 1], []), ([0, 0, 0], [[0, 0, 0]])],
)
def test_three_sum(nums: list[int], expected: list[list[int]]) -> None:
    assert Solution().threeSum(nums) == expected


def brute_force(nums: list[int]) -> list[list[int]]:
    triplets = {triplet for triplet in combinations(sorted(nums), 3) if sum(triplet) == 0}
    return [list(triplet) for triplet in sorted(triplets)]


# A narrow value range makes zero-sum triplets and duplicates frequent.
@given(st.lists(st.integers(min_value=-10, max_value=10), min_size=3, max_size=40))
def test_three_sum_properties(nums: list[int]) -> None:
    result = Solution().threeSum(nums)

    assert result == brute_force(nums)


@given(st.lists(st.integers(), max_size=2))
def test_three_sum_rejects_too_few_elements(nums: list[int]) -> None:
    with pytest.raises(ValueError, match='cannot be less than 3'):
        Solution().threeSum(nums)
