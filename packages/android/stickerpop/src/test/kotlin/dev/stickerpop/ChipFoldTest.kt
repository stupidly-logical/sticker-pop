package dev.stickerpop

import dev.stickerpop.components.popFoldChips
import org.junit.Assert.assertEquals
import org.junit.Test

/** The chip group's folding rule: the same cases as Flutter's test. */
class ChipFoldTest {
    @Test fun everythingThatFitsShowsWithoutMore() {
        val fold = popFoldChips(listOf(60, 60, 60), { 90 }, 320, spacing = 8)
        assertEquals(0, fold.hidden)
        assertEquals(listOf(0, 1, 2), fold.shown)
    }

    @Test fun thePickedChipTakesTheLastPlace() {
        // 320 wide: 4 chips of 70 per row; the second row holds 2 and More (100).
        val fold = popFoldChips(List(12) { 70 }, { 100 }, 320, selectedIndex = 10, spacing = 8)
        assertEquals(listOf(0, 1, 2, 3, 4, 10), fold.shown)
        assertEquals(6, fold.hidden)
    }

    @Test fun eightAtMost() {
        assertEquals(8, popFoldChips(List(20) { 20 }, { 40 }, 400, spacing = 8).shown.size)
    }
}
