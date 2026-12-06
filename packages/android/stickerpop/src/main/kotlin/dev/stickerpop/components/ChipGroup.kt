package dev.stickerpop.components

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.Placeable
import androidx.compose.ui.layout.SubcomposeLayout
import androidx.compose.ui.semantics.selectableGroup
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Constraints
import dev.stickerpop.icons.PopIcons
import dev.stickerpop.tokens.PopColors
import dev.stickerpop.tokens.PopSpace
import kotlin.math.min

/** Which chips a folded [PopChipGroup] shows: indexes into the values, in order, and how many are hidden. */
data class PopChipFold(val shown: List<Int>, val hidden: Int)

/**
 * The folding rule every platform shares. Given each chip's width (in
 * order), the width of a "More (N)" chip for a given N, and the space
 * available, it shows as many chips as fit in [maxRows] rows together with
 * "More (N)", at most [maxClosed]. When every chip fits (and there are no more
 * than [maxClosed]), nothing is hidden and there is no "More". The picked chip
 * is always shown: if it isn't among the first ones, it takes the last shown
 * place. Rows wrap with [spacing] between chips.
 */
fun popFoldChips(
    widths: List<Int>,
    moreWidth: (hidden: Int) -> Int,
    maxWidth: Int,
    selectedIndex: Int? = null,
    spacing: Int,
    maxRows: Int = 2,
    maxClosed: Int = 8,
): PopChipFold {
    val n = widths.size
    fun fits(ws: List<Int>): Boolean {
        var rows = 0
        var x = 0
        for (raw in ws) {
            val w = min(raw, maxWidth)
            if (rows == 0 || x + spacing + w > maxWidth) { rows++; x = w } else x += spacing + w
        }
        return rows <= maxRows
    }
    if (n <= maxClosed && fits(widths)) return PopChipFold((0 until n).toList(), 0)
    for (c in min(maxClosed, n - 1) downTo 0) {
        val shown = (0 until c).toMutableList()
        if (selectedIndex != null && selectedIndex >= c && c > 0) shown[c - 1] = selectedIndex
        if (fits(shown.map { widths[it] } + moreWidth(n - c))) return PopChipFold(shown, n - c)
    }
    return PopChipFold(emptyList(), n)
}

/**
 * A group of choice chips that starts folded: as many chips as fit in two
 * rows (eight at most) and a "More (N)" chip saying how many are hidden.
 * "More" opens every chip, in the same order, then "Fewer" (and an optional
 * [trailing] action chip before it, like "New"). The picked chip is always
 * visible: closed, it takes the last place if it isn't among the first. The
 * order is the app's; picking a chip never reorders anything. Chips are
 * measured as laid out, so long labels and large text fold correctly.
 */
@Composable
fun <T> PopChipGroup(
    values: List<T>,
    selected: T?,
    onSelect: (T) -> Unit,
    label: (T) -> String,
    modifier: Modifier = Modifier,
    icon: ((T) -> ImageVector?)? = null,
    color: ((T) -> Color)? = null,
    trailing: (@Composable () -> Unit)? = null,
    maxRows: Int = 2,
    maxClosed: Int = 8,
    moreLabel: (hidden: Int) -> String = { "More ($it)" },
    fewerLabel: String = "Fewer",
) {
    var open by rememberSaveable { mutableStateOf(false) }

    SubcomposeLayout(modifier.semantics { selectableGroup() }) { constraints ->
        val maxW = constraints.maxWidth
        val gap = PopSpace.sm.roundToPx()
        val loose = Constraints(maxWidth = maxW)
        val chips: List<Placeable> = values.mapIndexed { i, v ->
            subcompose("chip-$i") {
                PopChip(label(v), v == selected, { onSelect(v) }, icon = icon?.invoke(v), fill = color?.invoke(v) ?: PopColors.yellow)
            }.first().measure(loose)
        }
        val mores = HashMap<Int, Placeable>()
        fun more(n: Int): Placeable = mores.getOrPut(n) {
            subcompose("more-$n") { PopChip(moreLabel(n), false, { open = true }, icon = PopIcons.ExpandMore) }.first().measure(loose)
        }
        val index = values.indexOf(selected).takeIf { it >= 0 }
        val fold = popFoldChips(chips.map { it.width }, { more(it).width }, maxW, index, gap, maxRows, maxClosed)
        val folding = fold.hidden > 0

        val row = mutableListOf<Placeable>()
        if (!folding || open) row += chips else row += fold.shown.map { chips[it] }
        if (folding && !open) row += more(fold.hidden)
        if (trailing != null && (open || !folding)) row += subcompose("trailing", trailing).map { it.measure(loose) }
        if (folding && open) {
            row += subcompose("fewer") { PopChip(fewerLabel, false, { open = false }, icon = PopIcons.ExpandLess) }.first().measure(loose)
        }

        // Wrap like FlowRow: 8 between chips and between rows.
        val positions = ArrayList<Pair<Int, Int>>(row.size)
        var x = 0
        var y = 0
        var lineHeight = 0
        var width = 0
        row.forEach { p ->
            if (x > 0 && x + p.width > maxW) { x = 0; y += lineHeight + gap; lineHeight = 0 }
            positions += x to y
            x += p.width + gap
            lineHeight = maxOf(lineHeight, p.height)
            width = maxOf(width, x - gap)
        }
        val height = if (row.isEmpty()) 0 else y + lineHeight
        layout(if (constraints.hasBoundedWidth) maxW else width, height) {
            row.forEachIndexed { i, p -> p.place(positions[i].first, positions[i].second) }
        }
    }
}
