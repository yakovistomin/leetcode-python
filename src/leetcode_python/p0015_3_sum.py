from __future__ import annotations

MIN_NUMS_LEN = 3


class Solution:
    def threeSum(self, nums: list[int]) -> list[list[int]]:
        nums = sorted(nums)

        if len(nums) < MIN_NUMS_LEN:
            raise ValueError(f'The number of elements in nums cannot be less than {MIN_NUMS_LEN}.')

        result = []

        for i1 in range(len(nums) - 2):
            num1 = nums[i1]

            if num1 > 0:
                break

            if i1 > 0 and nums[i1 - 1] == num1:
                continue

            i23_sum_target = -num1

            i2 = i1 + 1
            i3 = len(nums) - 1

            while i2 < i3:
                num2 = nums[i2]
                num3 = nums[i3]

                i23_sum = num2 + num3

                if i23_sum == i23_sum_target:
                    result.append([num1, num2, num3])
                    i2 = self._calc_next_i2(nums, num2, i2, i3)
                    i3 -= 1
                elif i23_sum < i23_sum_target:
                    i2 += 1
                else:
                    i3 -= 1

        return result

    @staticmethod
    def _calc_next_i2(nums: list[int], num2: int, i2: int, i3: int) -> int:
        while i2 < i3:
            i2 += 1
            if nums[i2] != num2:
                break
        return i2
