package com.samurun.timetopray

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import android.util.TypedValue
import android.widget.RemoteViews
import kotlin.math.ceil

/**
 * Text in the app's own font. A launcher won't load an app's fonts, and some phones' Thai font
 * looks nothing like the app's, so each piece of text is drawn here and shown as a picture.
 */
object WidgetText {
    const val REGULAR = "Rg"
    const val BOLD = "Bd"
    const val HEAVY = "He"

    private val fonts = mutableMapOf<String, Typeface>()

    private fun font(context: Context, name: String): Typeface = fonts.getOrPut(name) {
        try {
            Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/LINESeedSansTH_A_$name.ttf")
        } catch (e: RuntimeException) {
            if (name == REGULAR) Typeface.DEFAULT else Typeface.DEFAULT_BOLD
        }
    }

    fun set(context: Context, views: RemoteViews, id: Int, text: String, sp: Float, font: String, color: Int) {
        views.setImageViewBitmap(id, draw(context, text, sp, font(context, font)))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // as a resource, so the launcher picks light or dark itself when the phone switches mode
            views.setColor(id, "setColorFilter", color)
        } else {
            views.setInt(id, "setColorFilter", context.getColor(color))
        }
    }

    /** [text] in white, to be tinted. In a time, AM or PM is smaller than the digits. */
    private fun draw(context: Context, text: String, sp: Float, face: Typeface): Bitmap {
        val metrics = context.resources.displayMetrics
        val size = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP, sp, metrics)
        val time = text.any { it.isDigit() }
        val parts = if (time) Regex("[0-9:.]+|[^0-9:.]+").findAll(text).map { it.value }.toList() else listOf(text)
        fun paint(part: String) = Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            typeface = face
            color = Color.WHITE
            textSize = if (time && part.none { it.isDigit() }) size * 0.45f else size
            if (time) fontFeatureSettings = "tnum"
        }
        val fm = paint("0").fontMetrics
        // digits need no room for Thai marks above and below, which would push a big time off its edge
        val top = if (time) -size * 0.78f else fm.top
        val bottom = if (time) size * (if (parts.size > 1) 0.14f else 0.04f) else fm.bottom
        val width = parts.sumOf { paint(it).measureText(it).toDouble() }
        val bitmap = Bitmap.createBitmap(
            ceil(width).toInt().coerceAtLeast(1) + 2, ceil(bottom - top).toInt().coerceAtLeast(1), Bitmap.Config.ARGB_8888,
        )
        bitmap.density = metrics.densityDpi
        val canvas = Canvas(bitmap)
        var x = 1f
        for (part in parts) {
            val p = paint(part)
            canvas.drawText(part, x, -top, p)
            x += p.measureText(part)
        }
        return bitmap
    }
}
