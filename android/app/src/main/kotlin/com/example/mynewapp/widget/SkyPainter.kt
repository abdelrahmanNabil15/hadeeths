package com.example.mynewapp.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

/** The words painted on the sky. [main] is null when a live countdown lies over the middle. */
data class SkyWords(val heading: String, val main: String?, val footer: String, val caption: String)

/** One of the five under the ordinary sky. */
data class SkyPrayer(val name: String, val time: String, val past: Boolean, val next: Boolean)

/**
 * Paints the sky: the sun on its arc from Fajr to Maghrib (the moon until Fajr), the skyline and
 * the five prayers; in Ramadan lanterns that light at Maghrib and a bead for each fast. Sizes are in dp; the middle of the
 * picture is kept for the countdown, which is a live view over it.
 */
class SkyPainter(context: Context) {
    private val density = context.resources.displayMetrics.density
    private val fontScale = context.resources.configuration.fontScale.coerceIn(1f, 1.2f)
    private val fonts = WidgetFonts(context)
    private val cairo = fonts.cairo
    private val amiri = fonts.amiri
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)

    fun paint(
        sky: Sky, period: SkyPeriod, words: SkyWords, prayers: List<SkyPrayer>, now: Long, w: Float, h: Float,
    ): Bitmap {
        // Never more than the system's limit for a widget's pictures.
        val scale = min(density, sqrt(MAX_PIXELS / (w * h)))
        val bitmap = Bitmap.createBitmap(
            (w * scale).toInt().coerceAtLeast(1),
            (h * scale).toInt().coerceAtLeast(1),
            Bitmap.Config.ARGB_8888,
        )
        val canvas = Canvas(bitmap)
        canvas.scale(scale, scale)
        canvas.clipPath(Path().apply { addRoundRect(0f, 0f, w, h, 26f, 26f, Path.Direction.CW) })
        Scene(canvas, sky, period, words, prayers, now, w, h).draw()
        return bitmap
    }

    private inner class Scene(
        val c: Canvas,
        val sky: Sky,
        val period: SkyPeriod,
        val words: SkyWords,
        val prayers: List<SkyPrayer>,
        val now: Long,
        val w: Float,
        val h: Float,
    ) {
        val wide = w >= 250
        val compact = h < 110
        val u = unit(w, h)
        val dark = sky.night(now)
        val lit = if (sky.lanternsLit(now)) 1f else 0f
        val mid = h / 2
        val ordinary = period.kind == SkyKind.PRAYER

        /** On a lower widget their names would be too small to read: the one after next is named instead. */
        val five = ordinary && wide && h >= 140
        val ground = if (compact) h - 9 else h - (if (five) 36 else 24) * u

        fun draw() {
            background()
            if (dark > 0.02f) stars()
            glow(w / 2, mid, w * 0.45f, 0xFF0A1430.toInt(), 0.40f)
            if (period.kind == SkyKind.EID) glow(w / 2, ground, 96 * u, FLAME, 0.75f)
            skyline()
            if (period.kind != SkyKind.EID && period.kind != SkyKind.BEFORE && !compact) arc()
            when (period.kind) {
                SkyKind.EID -> bunting()
                SkyKind.BEFORE -> countdownLanterns()
                SkyKind.PRAYER -> Unit
                else -> cornerLanterns()
            }
            if (!compact) foot()
            text()
        }

        private fun background() {
            paint.shader = LinearGradient(
                0f, 0f, 0f, h, sky.colors(now), floatArrayOf(0f, 0.5f, 0.82f, 1f), Shader.TileMode.CLAMP,
            )
            c.drawRect(0f, 0f, w, h, paint)
            paint.shader = null
        }

        private fun stars() {
            for (i in 0 until 46) {
                val x = (i * 97.3f) % w
                val y = (i * i * 13.7f + i * 31) % (h * 0.72f)
                fill(Color.WHITE, dark * (0.35f + (i * 3 % 7) * 0.09f))
                c.drawCircle(x, y, 0.5f + (i * 7 % 5) * 0.17f, paint)
            }
        }

        private fun skyline() {
            val s = if (compact) 0.6f else u
            val path = Path()
            var x = 0f
            var i = 0
            val windows = mutableListOf<Pair<Float, Float>>()
            while (x < w) {
                val width = (9 + i * 7 % 11) * s
                val height = (4 + i * 13 % 11) * s
                path.addRect(x, ground - height, x + width, h, Path.Direction.CW)
                if (i % 2 == 1) windows += x + width / 2 to ground - height + 3 * s
                x += width
                i++
            }
            dome(path, w / 2, 8.5f * s)
            dome(path, w / 2 - 16 * s, 5 * s)
            dome(path, w / 2 + 16 * s, 5 * s)
            val aside = (if (wide) 80 else 52) * s
            val tall = (if (wide) 34 else 27) * s
            minaret(path, w / 2 - aside, tall, s)
            minaret(path, w / 2 + aside, tall, s)
            if (wide) {
                dome(path, w * 0.13f, 6.5f * s)
                dome(path, w * 0.87f, 6.5f * s)
            }
            path.addRect(0f, ground - 0.5f, w, h, Path.Direction.CW)
            fill(Sky.mix(0xFF1B3D5C.toInt(), 0xFF050914.toInt(), dark))
            c.drawPath(path, paint)
            fill(FLAME, dark * 0.9f)
            for ((wx, wy) in windows) c.drawRect(wx, wy, wx + 1.6f * s, wy + 2.2f * s, paint)
        }

        private fun dome(p: Path, x: Float, r: Float) {
            p.moveTo(x - r, ground)
            p.lineTo(x - r, ground - r * 0.7f)
            p.quadTo(x - r * 1.05f, ground - r * 1.35f, x, ground - r * 2.1f)
            p.quadTo(x + r * 1.05f, ground - r * 1.35f, x + r, ground - r * 0.7f)
            p.lineTo(x + r, ground)
            p.close()
        }

        private fun minaret(p: Path, x: Float, tall: Float, s: Float) {
            fun block(half: Float, from: Float, to: Float) =
                p.addRect(x - half * s, ground - tall * to, x + half * s, ground - tall * from, Path.Direction.CW)
            block(2.4f, 0f, 0.62f)
            block(3.8f, 0.62f, 0.66f)
            block(2f, 0.66f, 0.86f)
            block(3f, 0.86f, 0.90f)
            p.moveTo(x - 3 * s, ground - tall * 0.9f)
            p.lineTo(x, ground - tall)
            p.lineTo(x + 3 * s, ground - tall * 0.9f)
            p.close()
        }

        private fun arc() {
            val rx = w / 2 - (if (wide) 28 else 19) * u
            val base = ground - (if (wide) 16 else 34) * u
            val ry = base - (if (wide) 24 else 26) * u
            val box = RectF(w / 2 - rx, base - ry, w / 2 + rx, base + ry)
            val today = if (ordinary) sky.arc(now) else null
            val done = today?.progress ?: if (period.kind == SkyKind.IFTAR) 1f else period.progress(now)
            val sun = today?.sun ?: (period.kind != SkyKind.NIGHT)
            // From the right horizon to the left one: angles run backwards from 0.
            paint.style = Paint.Style.STROKE
            paint.strokeCap = Paint.Cap.ROUND
            fill(Color.WHITE, 0.55f)
            var dot = done + 0.02f
            while (dot < 1f) {
                val a = PI * dot
                paint.style = Paint.Style.FILL
                c.drawCircle(w / 2 + rx * cos(a).toFloat(), base - ry * sin(a).toFloat(), 1.2f * u, paint)
                dot += 6f * u / (PI.toFloat() * (rx + ry) / 2)
            }
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 3.4f * u
            fill(if (sun) FLAME else 0xFFE9E2FF.toInt())
            c.drawArc(box, 0f, -180f * done, false, paint)
            paint.style = Paint.Style.FILL
            if (period.kind == SkyKind.IFTAR) return
            val x = w / 2 + rx * cos(PI * done).toFloat()
            val y = base - ry * sin(PI * done).toFloat()
            val r = (if (wide) 8.5f else 7f) * u
            if (sun) {
                glow(x, y, r * 3.2f, FLAME, 0.85f)
                fill(Color.WHITE)
                c.drawCircle(x, y, r + 0.8f, paint)
                fill(0xFFFFE9B0.toInt())
                c.drawCircle(x, y, r - 0.6f, paint)
            } else {
                moon(x, y, r)
            }
        }

        /** The moon as it looks that night: its lit half, less or more the ellipse of its edge. */
        private fun moon(x: Float, y: Float, r: Float) {
            glow(x, y, r * 3, MOON, 0.42f)
            fill(0xFF46507A.toInt(), 0.75f)
            c.drawCircle(x, y, r, paint)
            val age = (period.day / 29.53f).coerceIn(0f, 1f)
            val edge = cos(2 * PI * age).toFloat() * r
            val waxing = age < 0.5f
            val circle = RectF(x - r, y - r, x + r, y + r)
            val half = Path().apply { addArc(circle, if (waxing) -90f else 90f, 180f); close() }
            val ellipse = Path().apply {
                addOval(RectF(x - abs(edge), y - r, x + abs(edge), y + r), Path.Direction.CW)
            }
            half.op(ellipse, if (edge > 0) Path.Op.DIFFERENCE else Path.Op.UNION)
            fill(MOON)
            c.drawPath(half, paint)
        }

        private fun cornerLanterns() {
            if (compact) {
                lantern(18f, 5f, 15f, lit, 0)
                lantern(w - 18f, 5f, 15f, lit, 2)
                return
            }
            if (!wide) {
                lantern(20 * u, 8 * u, 16 * u, lit, 0)
                lantern(w - 20 * u, 8 * u, 16 * u, lit, 2)
                return
            }
            lantern(34 * u, 30 * u, 24 * u, lit, 0)
            lantern(62 * u, 10 * u, 19 * u, lit, 1)
            lantern(w - 34 * u, 30 * u, 24 * u, lit, 2)
            lantern(w - 62 * u, 10 * u, 19 * u, lit, 0)
        }

        /** One lantern for each of the last days; those that have passed are lit. */
        private fun countdownLanterns() {
            if (compact) return cornerLanterns()
            val n = if (wide) period.of else period.of / 2
            val litCount = (period.of - period.day) * n / period.of
            val side = 24 * u
            val s = (if (wide) 17 else 14) * u
            for (i in 0 until n) {
                val t = i / (n - 1f)
                val sag = (8 + 14 * sin(PI * t).toFloat()) * u
                lantern(w - side - t * (w - 2 * side), sag, s, if (i < litCount) 1f else 0f, i % 3)
            }
        }

        private fun lantern(x: Float, y: Float, s: Float, light: Float, hue: Int) {
            if (light > 0) glow(x, y + s * 0.62f, s * 2.1f, FLAME, 0.85f * light)
            line(x, 0f, x, y, GOLD, 1f, 0.75f)
            fill(GOLD)
            c.drawPath(
                Path().apply {
                    moveTo(x - s * 0.34f, y + s * 0.36f)
                    quadTo(x - s * 0.26f, y + s * 0.12f, x, y + s * 0.02f)
                    quadTo(x + s * 0.26f, y + s * 0.12f, x + s * 0.34f, y + s * 0.36f)
                    close()
                },
                paint,
            )
            fun shape(vararg p: Float) = Path().apply {
                moveTo(x + p[0] * s, y + p[1] * s)
                for (i in 2 until p.size step 2) lineTo(x + p[i] * s, y + p[i + 1] * s)
                close()
            }
            val body = shape(-.36f, .4f, .36f, .4f, .46f, .68f, .28f, 1.06f, -.28f, 1.06f, -.46f, .68f)
            fill(Sky.mix(CLOTH[hue], 0xFFFFD27A.toInt(), light * 0.8f))
            c.drawPath(body, paint)
            fill(Sky.mix(CREAM, 0xFFFFF6CF.toInt(), light), 0.45f + 0.55f * light)
            c.drawPath(shape(-.12f, .4f, .12f, .4f, .17f, .7f, .09f, 1.06f, -.09f, 1.06f, -.17f, .7f), paint)
            fill(0xFFE7BC62.toInt())
            paint.style = Paint.Style.STROKE
            paint.strokeWidth = 1.1f
            c.drawPath(body, paint)
            paint.style = Paint.Style.FILL
            fill(GOLD)
            c.drawRect(x - s * .32f, y + s * 1.07f, x + s * .32f, y + s * 1.2f, paint)
            c.drawCircle(x, y + s * 1.29f, s * 0.07f, paint)
        }

        private fun bunting() {
            val n = if (wide) 19 else 9
            val step = w / n
            val drop = if (compact) 0.6f else u
            fun y(x: Float) = (6 + 12 * sin(PI * x / w).toFloat()) * drop
            for (i in 0 until n) {
                val x = i * step
                val tip = x + step / 2
                fill(FLAGS[i % FLAGS.size])
                c.drawPath(
                    Path().apply {
                        moveTo(x + 1, y(x))
                        lineTo(x + step - 1, y(x + step))
                        lineTo(tip, y(tip) + 21 * drop)
                        close()
                    },
                    paint,
                )
                fill(FLAGS[(i + 1) % FLAGS.size])
                c.drawCircle(tip, y(tip) + 8 * drop, 2.1f * drop, paint)
                line(x, y(x), x + step, y(x + step), GOLD, 1f, 1f)
            }
        }

        /** Under the skyline: the five prayers, a bead for each fast, or a line of text. */
        private fun foot() {
            val y = (ground + h) / 2 + 1
            if (period.kind == SkyKind.BEFORE || period.kind == SkyKind.EID) {
                write(words.footer, y, 12 * min(u, 1.2f), Color.WHITE, cairo, 600)
                return
            }
            if (five) return fivePrayers()
            if (!wide || ordinary) {
                write(words.caption, y, 11.5f * u, 0xFFFFE3A0.toInt(), cairo, 700)
                return
            }
            val pad = 20f
            val step = (w - 2 * pad) / (period.of - 1)
            line(pad - 6, y, w - pad + 6, y, Color.WHITE, 0.8f, 0.2f)
            for (i in 1..period.of) {
                val x = w - pad - (i - 1) * step
                val today = i == period.day
                val r = (if (today) 4.6f else 3f) * min(u, 1.3f)
                if (today) glow(x, y, 13f, FLAME, 0.9f)
                val bead = Path().apply {
                    moveTo(x, y - r * 1.35f)
                    lineTo(x + r, y)
                    lineTo(x, y + r * 1.35f)
                    lineTo(x - r, y)
                    close()
                }
                if (i <= period.day) {
                    fill(if (today) 0xFFFFE3A0.toInt() else 0xFFE3B04F.toInt())
                } else {
                    fill(Color.WHITE, 0.5f)
                    paint.style = Paint.Style.STROKE
                    paint.strokeWidth = 0.9f
                }
                c.drawPath(bead, paint)
                paint.style = Paint.Style.FILL
            }
        }

        /** From the right in Arabic, from the left otherwise; the coming one in gold. */
        private fun fivePrayers() {
            val rtl = prayers.any { p -> p.name.any { it in '\u0600'..'\u06FF' } }
            val column = (w - 24) / 5
            prayers.forEachIndexed { i, p ->
                val x = 12 + column * ((if (rtl) 4 - i else i) + 0.5f)
                val color = if (p.next) 0xFFFFE3A0.toInt() else Color.WHITE
                val alpha = if (p.past) 0.65f else 1f
                val size = 10.5f * min(u, 1.3f) * fontScale
                val gap = 7f * min(u, 1.3f) * fontScale
                val y = (ground + h) / 2 - 1
                write(p.name, y - gap, size, color, cairo, if (p.next) 700 else 600, column - 4, x, alpha)
                write(p.time, y + gap, size, color, cairo, if (p.next) 700 else 600, column - 4, x, alpha)
            }
        }

        private fun text() {
            val main = words.main
            if (compact) {
                val gap = countSize(w, h) * 0.5f + 7
                write(words.heading, mid - gap, 11.5f, Color.WHITE, cairo, 600)
                if (main != null) write(main, mid, 22f, WARM, amiri, 700)
                return
            }
            val k = (if (wide) 14f else 12f) * u * fontScale
            val size = countSize(w, h)
            if (main == null) {
                write(words.heading, mid - size * 0.5f - k * 0.62f, k, Color.WHITE, cairo, 600)
                write(words.footer, mid + size * 0.5f + k * 0.42f, k * 0.9f, Color.WHITE, cairo, 600)
                return
            }
            // The time itself, for the last stretch before it.
            val clock = period.countsDown
            val room = if (wide) w - 150 * u else w - 46 * u
            val mainSize = (if (wide) 38f else 25f) * u * (if (clock) 0.7f else 1f)
            val head = if (period.kind == SkyKind.BEFORE) 0.86f else 0.74f
            write(words.heading, mid - mainSize * head - k * 0.3f, k, Color.WHITE, cairo, 600)
            write(main, mid + 2, mainSize, WARM, if (clock) cairo else amiri, 700, room)
        }

        /** [text] centred on [y], smaller when it would not fit. */
        private fun write(
            text: String, y: Float, size: Float, color: Int, face: Typeface, weight: Int, room: Float = w - 60,
            x: Float = w / 2, alpha: Float = 1f,
        ) {
            if (text.isEmpty()) return
            val p = Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG)
            p.textSize = size
            if (face === cairo) fonts.cairo(p, weight) else p.typeface = face
            val width = p.measureText(text)
            if (width > room) p.textSize = size * room / width
            p.textAlign = Paint.Align.CENTER
            p.color = color
            p.alpha = (255 * alpha).toInt()
            p.setShadowLayer(3f, 0f, 1f, 0x66000000)
            val metrics = p.fontMetrics
            c.drawText(text, x, y - (metrics.ascent + metrics.descent) / 2, p)
        }

        private fun line(x1: Float, y1: Float, x2: Float, y2: Float, color: Int, width: Float, alpha: Float) {
            fill(color, alpha)
            paint.strokeWidth = width
            c.drawLine(x1, y1, x2, y2, paint)
        }

        private fun glow(x: Float, y: Float, r: Float, color: Int, alpha: Float) {
            fun at(a: Float) = Color.argb((255 * a).toInt(), Color.red(color), Color.green(color), Color.blue(color))
            fill(Color.BLACK)
            paint.shader = RadialGradient(
                x, y, r, intArrayOf(at(alpha), at(alpha * 0.4f), at(0f)), floatArrayOf(0f, 0.4f, 1f), Shader.TileMode.CLAMP,
            )
            c.drawCircle(x, y, r, paint)
            paint.shader = null
        }

        private fun fill(color: Int, alpha: Float = 1f) {
            paint.color = color
            paint.alpha = (255 * alpha.coerceIn(0f, 1f)).toInt()
        }
    }

    companion object {
        private const val MAX_PIXELS = 900_000f
        private const val FLAME = 0xFFFFC95F.toInt()
        private const val GOLD = 0xFFD9A648.toInt()
        private const val CREAM = 0xFFF7ECD3.toInt()
        private const val MOON = 0xFFFFF3D0.toInt()
        private const val WARM = 0xFFFFE9B8.toInt()

        /** Khayameya cloth: madder, leaf, indigo (ClothColors in the app). */
        private val CLOTH = intArrayOf(0xFFA5352A.toInt(), 0xFF2F7257.toInt(), 0xFF23405F.toInt())
        private val FLAGS = intArrayOf(CLOTH[0], GOLD, CLOTH[1], CREAM, CLOTH[2])

        /** How much larger than the design (170 dp high) the scene is drawn. */
        fun unit(w: Float, h: Float) =
            min(h / 170, w / (if (w >= 250) 340 else 170)).coerceIn(0.6f, 1.6f)

        /** The size of the countdown laid over the middle, in dp. */
        fun countSize(w: Float, h: Float): Float = when {
            h < 110 -> 22f
            w >= 250 -> 38 * unit(w, h)
            else -> 27 * unit(w, h)
        }
    }
}
