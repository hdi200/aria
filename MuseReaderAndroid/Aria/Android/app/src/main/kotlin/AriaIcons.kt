package aria.skip

import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.addPathNodes
import androidx.compose.ui.unit.dp

/** An SF Symbol's stand-in, as large as Skip draws it at the same point size. */
@Composable
internal fun Icon(image: ImageVector, size: Int, color: Color, modifier: Modifier = Modifier) {
    Image(image, null, modifier.size((size * 1.185f).dp), colorFilter = ColorFilter.tint(color))
}

/** The symbols the Kotlin views use: the paths of Module.xcassets, each scaled as Skip scales it. */
internal object AriaIcons {
    val up = icon("up", 1.7f, "M12,8l-6,6 1.41,1.41L12,10.83l4.59,4.58L18,14l-6,-6z")
    val down = icon("down", 1.7f, "M16.59,8.59L12,13.17 7.41,8.59 6,10l6,6 6,-6 -1.41,-1.41z")
    val left = icon("left", 1.65f, "M15.41,7.41L14,6l-6,6 6,6 1.41,-1.41L10.83,12l4.58,-4.59z")
    val right = icon("right", 1.65f, "M10,6L8.59,7.41 13.17,12l-4.58,4.59L10,18l6,-6 -6,-6z")
    val trash = icon("trash", 1.18f, "M16,9v10H8V9h8m-1.5,-6h-5l-1,1H5v2h14V4h-3.5l-1,-1zM18,7H6v12c0,1.1 0.9,2 2,2h8c1.1,0 2,-0.9 2,-2V7z")
    val undo = icon("undo", 1.0f, "M12.5,8c-2.65,0 -5.05,0.99 -6.9,2.6L2,7v9h9l-3.62,-3.62c1.39,-1.16 3.16,-1.88 5.12,-1.88 3.54,0 6.55,2.31 7.6,5.5l2.37,-0.78C21.08,11.03 17.15,8 12.5,8z")
    val redo = icon("redo", 1.0f, "M18.4,10.6C16.55,8.99 14.15,8 11.5,8c-4.65,0 -8.58,3.03 -9.96,7.22L3.9,16c1.05,-3.19 4.05,-5.5 7.6,-5.5 1.95,0 3.73,0.72 5.12,1.88L13,16h9V7l-3.6,3.6z")
    val note = icon("note", 1.0f, "M12,3l0.01,10.55c-0.59,-0.34 -1.27,-0.55 -2,-0.55C7.79,13 6,14.79 6,17s1.79,4 4.01,4S14,19.21 14,17L14,7h4L18,3h-6zM10.01,19c-1.1,0 -2,-0.9 -2,-2s0.9,-2 2,-2 2,0.9 2,2 -0.9,2 -2,2z")
    val cursor = icon("cursor", 1.1f, "M17.27,6.73l-4.24,10.13 -1.32,-3.42 -0.32,-0.83 -0.82,-0.32 -3.43,-1.33 10.13,-4.23M21,3L3,10.53v0.98l6.84,2.65L12.48,21h0.98L21,3z")
    val textSize = icon("textSize", 1.1f, "M2.5,4v3h5v12h3L10.5,7h5L15.5,4h-13zM21.5,9h-9v3h3v7h3v-7h3L21.5,9z")
    val repeat = icon("repeat", 1.0f, "M7,7h10v3l4,-4 -4,-4v3L5,5v6h2L7,7zM17,17L7,17v-3l-4,4 4,4v-3h12v-6h-2v4z")
    val grid = icon("grid", 1.12f, "M3,3v8h8V3H3zM9,9H5V5h4V9zM3,13v8h8v-8H3zM9,19H5v-4h4V19zM13,3v8h8V3H13zM19,9h-4V5h4V9zM13,13v8h8v-8H13zM19,19h-4v-4h4V19z")
    val dots = icon("dots", 1.24f, "M6,10c-1.1,0 -2,0.9 -2,2s0.9,2 2,2 2,-0.9 2,-2 -0.9,-2 -2,-2zM18,10c-1.1,0 -2,0.9 -2,2s0.9,2 2,2 2,-0.9 2,-2 -0.9,-2 -2,-2zM12,10c-1.1,0 -2,0.9 -2,2s0.9,2 2,2 2,-0.9 2,-2 -0.9,-2 -2,-2z")
    val plusCircle = icon("plusCircle", 1.0f, "M12,2C6.48,2 2,6.48 2,12s4.48,10 10,10 10,-4.48 10,-10S17.52,2 12,2zM17,13h-4v4h-2v-4L7,13v-2h4L11,7h2v4h4v2z")
    val check = icon("check", 1.0f, "M9,16.17L4.83,12l-1.42,1.41L9,19 21,7l-1.41,-1.41z")
    val plus = icon("plus", 1.0f, "M13,7h-2v4L7,11v2h4v4h2v-4h4v-2h-4L13,7zM12,2C6.48,2 2,6.48 2,12s4.48,10 10,10 10,-4.48 10,-10S17.52,2 12,2zM12,20c-4.41,0 -8,-3.59 -8,-8s3.59,-8 8,-8 8,3.59 8,8 -3.59,8 -8,8z")
    val grip = icon("grip", 1.0f, "M3,18h18v-2L3,16v2zM3,13h18v-2L3,11v2zM3,6v2h18L21,6L3,6z")
    val clear = icon("clear", 1.0f, "M12,2C6.47,2 2,6.47 2,12s4.47,10 10,10 10,-4.47 10,-10S17.53,2 12,2zM17,15.59L15.59,17 12,13.41 8.41,17 7,15.59 10.59,12 7,8.41 8.41,7 12,10.59 15.59,7 17,8.41 13.41,12 17,15.59z")
    val search = icon("search", 1.0f, "M15.5,14h-0.79l-0.28,-0.27C15.41,12.59 16,11.11 16,9.5 16,5.91 13.09,3 9.5,3S3,5.91 3,9.5 5.91,16 9.5,16c1.61,0 3.09,-0.59 4.23,-1.57l0.27,0.28v0.79l5,4.99L20.49,19l-4.99,-5zM9.5,14C7.01,14 5,11.99 5,9.5S7.01,5 9.5,5 14,7.01 14,9.5 11.99,14 9.5,14z")
    val tap = icon("tap", 1.0f, "M18.19,12.44l-3.24,-1.62c1.29,-1 2.12,-2.56 2.12,-4.32c0,-3.03 -2.47,-5.5 -5.5,-5.5s-5.5,2.47 -5.5,5.5c0,2.13 1.22,3.98 3,4.89v3.26c-2.15,-0.46 -2.02,-0.44 -2.26,-0.44c-0.53,0 -1.03,0.21 -1.41,0.59L4,16.22l5.09,5.09C9.52,21.75 10.12,22 10.74,22h6.3c0.98,0 1.81,-0.7 1.97,-1.67l0.8,-4.71C20.03,14.32 19.38,13.04 18.19,12.44zM17.84,15.29L17.04,20h-6.3c-0.09,0 -0.17,-0.04 -0.24,-0.1l-3.68,-3.68l4.25,0.89V6.5c0,-0.28 0.22,-0.5 0.5,-0.5c0.28,0 0.5,0.22 0.5,0.5v6h1.76l3.46,1.73C17.69,14.43 17.91,14.86 17.84,15.29zM8.07,6.5c0,-1.93 1.57,-3.5 3.5,-3.5s3.5,1.57 3.5,3.5c0,0.95 -0.38,1.81 -1,2.44V6.5c0,-1.38 -1.12,-2.5 -2.5,-2.5c-1.38,0 -2.5,1.12 -2.5,2.5v2.44C8.45,8.31 8.07,7.45 8.07,6.5z")
    val cross = icon("cross", 1.0f, "M19,6.41L17.59,5 12,10.59 6.41,5 5,6.41 10.59,12 5,17.59 6.41,19 12,13.41 17.59,19 19,17.59 13.41,12 19,6.41z")
    val musicList = fitted("musicList", 3f, 6f, 22f, 20f, "M22,6h-5v8.18C16.69,14.07 16.35,14 16,14c-1.66,0 -3,1.34 -3,3s1.34,3 3,3s3,-1.34 3,-3V8h3V6zM15,6H3v2h12V6zM15,10H3v2h12V10zM11,14H3v2h8V14z")
    val triangleUp = fitted("triangleUp", 7f, 9f, 17f, 14f, "M7,14l5,-5 5,5z")
    val triangleDown = fitted("triangleDown", 7f, 10f, 17f, 15f, "M7,10l5,5 5,-5z")
    val minus = icon("minus", 1.0f, "M7,11v2h10v-2L7,11zM12,2C6.48,2 2,6.48 2,12s4.48,10 10,10 10,-4.48 10,-10S17.52,2 12,2zM12,20c-4.41,0 -8,-3.59 -8,-8s3.59,-8 8,-8 8,3.59 8,8 -3.59,8 -8,8z")
    val star = fitted("star", 2f, 2f, 22f, 21f, "M22,9.24l-7.19,-0.62L12,2 9.19,8.63 2,9.24l5.46,4.73L5.82,21 12,17.27 18.18,21l-1.63,-7.03L22,9.24zM12,15.4l-3.76,2.27 1,-4.28 -3.32,-2.88 4.38,-0.38L12,6.1l1.71,4.04 4.38,0.38 -3.32,2.88 1,4.28L12,15.4z")

    private fun icon(name: String, scale: Float, path: String) = ImageVector.Builder(name, 24.dp, 24.dp, 24f, 24f)
        .addGroup(pivotX = 12f, pivotY = 12f, scaleX = scale, scaleY = scale)
        .addPath(addPathNodes(path), fill = SolidColor(Color.Black)).clearGroup().build()

    /** A path that doesn't fill its square: Skip centres it and makes its longer side the point size. */
    private fun fitted(name: String, left: Float, top: Float, right: Float, bottom: Float, path: String): ImageVector {
        val x = (left + right) / 2; val y = (top + bottom) / 2
        val scale = 24 / 1.185f / maxOf(right - left, bottom - top)
        return ImageVector.Builder(name, 24.dp, 24.dp, 24f, 24f)
            .addGroup(pivotX = x, pivotY = y, scaleX = scale, scaleY = scale, translationX = 12 - x, translationY = 12 - y)
            .addPath(addPathNodes(path), fill = SolidColor(Color.Black)).clearGroup().build()
    }
}
