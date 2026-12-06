package dev.stickerpop.components

import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selectableGroup
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import dev.stickerpop.icons.PopIcons
import dev.stickerpop.sticker
import dev.stickerpop.tokens.PopBorder
import dev.stickerpop.tokens.PopColors
import dev.stickerpop.tokens.PopMotion
import dev.stickerpop.tokens.PopRadius
import dev.stickerpop.tokens.PopShadow
import dev.stickerpop.tokens.PopSize
import dev.stickerpop.tokens.PopSpace

/** The shape of a choice tile: rounded squares for icons, circles for colours. */
enum class PopTileShape { Square, Round }

/**
 * A grid of small tiles for picking one value, like an icon or a colour.
 *
 * Each tile is 48 × 48 (the minimum tap target), white, with a 2 outline at
 * rest; the picked tile gets a 2.5 outline and the chip's hard shadow. Tiles
 * wrap 6 apart both ways and are never tilted. Every tile is one button with a
 * spoken label ([label]) and a selected state; what it draws is hidden from
 * screen readers.
 *
 * For the usual cases use [PopIconPicker] and [PopColorPicker].
 */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun <T> PopChoiceTiles(
    values: List<T>,
    selected: T?,
    onChange: (T) -> Unit,
    label: (T) -> String,
    modifier: Modifier = Modifier,
    shape: PopTileShape = PopTileShape.Square,
    fill: (value: T, selected: Boolean) -> Color = { _, _ -> PopColors.white },
    content: @Composable (value: T, selected: Boolean) -> Unit,
) {
    FlowRow(
        modifier.semantics { selectableGroup() },
        horizontalArrangement = Arrangement.spacedBy(PopSpace.choiceGap),
        verticalArrangement = Arrangement.spacedBy(PopSpace.choiceGap),
    ) {
        values.forEach { value ->
            val picked = value == selected
            val tileShape = if (shape == PopTileShape.Round) CircleShape else RoundedCornerShape(PopRadius.choiceTile)
            val bg by animateColorAsState(fill(value, picked), tween(PopMotion.toggleMillis), label = "tile")
            val spoken = label(value)
            Box(
                Modifier
                    .size(PopSize.choiceTile)
                    .sticker(
                        fill = bg,
                        shape = tileShape,
                        radius = if (shape == PopTileShape.Round) PopSize.choiceTile / 2 else PopRadius.choiceTile,
                        border = if (picked) PopBorder.regular else PopBorder.thin,
                        shadow = if (picked) PopShadow.chip else 0.dp,
                    )
                    .clip(tileShape)
                    .selectable(picked, role = Role.Button) { onChange(value) }
                    .clearAndSetSemantics {
                        contentDescription = spoken
                        role = Role.Button
                        this.selected = picked
                    },
                contentAlignment = Alignment.Center,
            ) { content(value, picked) }
        }
    }
}

/**
 * An icon picker: [PopChoiceTiles] showing icons from the picker set
 * ([PopIcons.pickerSet]) or any list of [PopIcons] names. The picked tile
 * fills with [color] (pass the colour chosen alongside, so the preview
 * matches); the others stay white. Values are icon names, like `paw`.
 */
@Composable
fun PopIconPicker(
    selected: String?,
    onChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    icons: List<String> = PopIcons.pickerSet,
    color: Color = PopColors.yellow,
    label: String = "Icon",
) {
    PopChoiceTiles(
        values = icons,
        selected = selected,
        onChange = onChange,
        label = { PopIcons.labelOf(it) ?: it.replace('_', ' ') },
        modifier = modifier.semantics { contentDescription = label },
        fill = { _, picked -> if (picked) color else PopColors.white },
    ) { name, _ ->
        PopIcons.byName(name)?.let { PopIcon(it, PopSize.iconChoice) }
    }
}

/** One colour a [PopColorPicker] offers: a stable [name] to store, the words a screen reader says, and the colour. */
data class PopColorChoice(val name: String, val label: String, val color: Color) {
    companion object {
        /** The six brights, in the spec's order. */
        val brights: List<PopColorChoice> = listOf(
            PopColorChoice("yellow", "Yellow", PopColors.yellow),
            PopColorChoice("pink", "Pink", PopColors.pink),
            PopColorChoice("blue", "Blue", PopColors.blue),
            PopColorChoice("mint", "Mint", PopColors.mint),
            PopColorChoice("lilac", "Lilac", PopColors.lilac),
            PopColorChoice("orange", "Orange", PopColors.orange),
        )
    }
}

/**
 * A colour picker: round [PopChoiceTiles] filled with each colour. The picked
 * one shows an ink tick, so the choice never rests on colour alone. Values are
 * the colours' names (`mint`).
 */
@Composable
fun PopColorPicker(
    selected: String?,
    onChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    colors: List<PopColorChoice> = PopColorChoice.brights,
    label: String = "Colour",
) {
    val byName = colors.associateBy { it.name }
    PopChoiceTiles(
        values = colors.map { it.name },
        selected = selected,
        onChange = onChange,
        label = { byName.getValue(it).label },
        modifier = modifier.semantics { contentDescription = label },
        shape = PopTileShape.Round,
        fill = { name, _ -> byName.getValue(name).color },
    ) { _, picked ->
        if (picked) PopIcon(PopIcons.Check, PopSize.iconChoice)
    }
}
