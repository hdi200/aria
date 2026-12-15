package aria.skip

import android.graphics.BlurMaskFilter
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import androidx.annotation.Keep
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.unit.LayoutDirection

/**
 * A drop shadow cast by a rounded-rectangle outline, drawn behind the view.
 *
 * SwiftUI's `.shadow` on Android (skip-ui `Shadowed`) composes the whole view a second time,
 * draws that copy into an offscreen layer and blurs it, again whenever anything in the view
 * changes. On the edit screen that meant about 130 GPU passes per frame. This draws only the
 * blurred shape, so content changes cost nothing extra. Instances are immutable and shared
 * between views (see AndroidShapeShadow.swift).
 *
 * The blur is a `BlurMaskFilter` on the hardware canvas (supported from Android 9, the app's
 * minimum), the same filter and radius Compose's `dropShadow` uses. Compose's `dropShadow`
 * first draws the blurred shape into a bitmap as large as the view plus the blur; for the
 * zoomed score page on a tablet that passed Android's 100 MB drawing limit and crashed
 * (`RecordingCanvas.throwIfCannotDraw`, Play 1.5.4). Drawn directly, the GPU blurs a rounded
 * rectangle without any bitmap, whatever its size.
 */
@Keep
class AriaShapeShadow(
    private val topLeading: Double,
    private val topTrailing: Double,
    private val bottomTrailing: Double,
    private val bottomLeading: Double,
    opacity: Double,
    private val radius: Double,
    private val x: Double,
    private val y: Double
) : skip.ui.ContentModifier {
    // Computed here, not inside `Paint().apply { }`: there `alpha` means the new Paint's own
    // alpha (255), which drew every shadow solid black (Android 1.6.1).
    private val shadowColor =
        android.graphics.Color.argb((opacity.coerceIn(0.0, 1.0) * 255).toInt(), 0, 0, 0)
    private val visible = android.graphics.Color.alpha(shadowColor) > 0

    override fun modify(view: skip.ui.View): skip.ui.View = view.composeModifier { shadow(it) }

    fun shadow(modifier: Modifier): Modifier =
        if (!visible) modifier else modifier.drawWithCache {
            val blur = radius.toFloat() * density
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = shadowColor
                if (blur > 0f) maskFilter = BlurMaskFilter(blur, BlurMaskFilter.Blur.NORMAL)
            }
            val left = x.toFloat() * density
            val top = y.toFloat() * density
            val bounds = RectF(left, top, left + size.width, top + size.height)
            // Start and end follow the layout direction, as RoundedCornerShape's do.
            val rtl = layoutDirection == LayoutDirection.Rtl
            val topLeft = (if (rtl) topTrailing else topLeading).toFloat() * density
            val topRight = (if (rtl) topLeading else topTrailing).toFloat() * density
            val bottomRight = (if (rtl) bottomLeading else bottomTrailing).toFloat() * density
            val bottomLeft = (if (rtl) bottomTrailing else bottomLeading).toFloat() * density
            // Equal corners (every current use) go through drawRoundRect, which the GPU blurs
            // analytically; mixed corners need a path.
            val uniform = topLeft == topRight && topRight == bottomRight && bottomRight == bottomLeft
            val path = if (uniform) null else Path().apply {
                addRoundRect(bounds, floatArrayOf(topLeft, topLeft, topRight, topRight,
                    bottomRight, bottomRight, bottomLeft, bottomLeft), Path.Direction.CW)
            }
            onDrawBehind {
                val canvas = drawContext.canvas.nativeCanvas
                if (path == null) canvas.drawRoundRect(bounds, topLeft, topLeft, paint)
                else canvas.drawPath(path, paint)
            }
        }
}
