package com.example.mynewapp.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.text.TextPaint
import android.text.TextUtils
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

/** Paints the khatma as on the app's Home: its flower of thirty petals in the ring of today's wird. */
class KhatmaPainter(context: Context) {
    private val density = context.resources.displayMetrics.density
    private val fonts = WidgetFonts(context)

    /** Colours of the app in light and dark (ClothColors and the colour scheme). */
    private class Look(
        val card: Int, val ink: Int, val quiet: Int, val ring: Int, val track: Int,
        val petal: Int, val gold: Int, val cloth: IntArray,
    )

    fun paint(khatma: KhatmaSnapshot, day: KhatmaDay, dark: Boolean, w: Float, h: Float): Bitmap {
        val look = if (dark) DARK else LIGHT
        val scale = min(density, sqrt(MAX_PIXELS / (w * h)))
        val bitmap = Bitmap.createBitmap(
            max(1, (w * scale).toInt()), max(1, (h * scale).toInt()), Bitmap.Config.ARGB_8888,
        )
        val c = Canvas(bitmap)
        c.scale(scale, scale)
        val p = Paint(Paint.ANTI_ALIAS_FLAG)
        p.color = look.card
        c.drawRoundRect(0f, 0f, w, h, 26f, 26f, p)
        // Drawn on a square 170 wide, in the middle.
        val u = min(w, h) / 170
        c.translate(w / 2, h / 2)
        c.scale(u, u)
        c.translate(0f, -19f)
        ring(c, p, look, day.share)
        rose(c, p, look, khatma.juz)
        val number = day.middle
        if (number.isNotEmpty()) text(c, number, 0f, 25f, look.ink, 800, 40f)
        val room = w / u - 24
        text(c, day.title, 72f, 14.5f, look.ink, 700, room)
        text(c, day.line, 90f, 11.5f, look.quiet, 600, room)
        return bitmap
    }

    private fun ring(c: Canvas, p: Paint, look: Look, share: Float?) {
        if (share == null) return
        p.style = Paint.Style.STROKE
        p.strokeWidth = 5f
        p.strokeCap = Paint.Cap.ROUND
        p.color = look.track
        c.drawCircle(0f, 0f, 53f, p)
        p.color = look.ring
        if (share > 0) c.drawArc(RectF(-53f, -53f, 53f, 53f), -90f, 360 * share, false, p)
        p.style = Paint.Style.FILL
    }

    private fun rose(c: Canvas, p: Paint, look: Look, juz: List<Float>) {
        val r = 47f
        val foot = r * 0.56f
        val tip = r * 0.97f
        val petal = leaf(foot, tip, r * 0.087f)
        val heart = leaf(r * 0.68f, r * 0.87f, r * 0.03f)
        for (i in 0 until PETALS) {
            val share = juz.getOrElse(i) { 0f }
            val color = look.cloth[i % look.cloth.size]
            c.save()
            c.rotate(-90 + (i + 0.5f) * 360 / PETALS)
            p.color = look.petal
            p.alpha = 140
            c.drawPath(petal, p)
            if (share > 0) {
                p.color = color
                if (share < 1) p.alpha = 77
                c.drawPath(petal, p)
                p.color = color
                if (share < 1) {
                    c.save()
                    c.clipPath(petal)
                    c.drawCircle(0f, 0f, foot + (tip - foot) * KhatmaSnapshot.fill(share), p)
                    c.restore()
                } else {
                    p.color = look.gold
                    c.drawPath(heart, p)
                }
            }
            p.style = Paint.Style.STROKE
            p.strokeWidth = 0.7f
            p.color = if (share > 0) look.gold else look.petal
            c.drawPath(petal, p)
            p.style = Paint.Style.FILL
            c.restore()
        }
        p.style = Paint.Style.STROKE
        p.strokeWidth = 0.9f
        p.color = look.gold
        c.drawCircle(0f, 0f, r * 0.5f, p)
        p.style = Paint.Style.FILL
    }

    /** A petal pointing right, from [foot] to [tip]. */
    private fun leaf(foot: Float, tip: Float, half: Float): Path {
        val length = tip - foot
        return Path().apply {
            moveTo(foot, 0f)
            cubicTo(foot + length * 0.15f, half, foot + length * 0.55f, half * 1.5f, tip, 0f)
            cubicTo(foot + length * 0.55f, -half * 1.5f, foot + length * 0.15f, -half, foot, 0f)
            close()
        }
    }

    private fun text(c: Canvas, text: String, y: Float, size: Float, color: Int, weight: Int, room: Float) {
        val p = TextPaint(Paint.ANTI_ALIAS_FLAG)
        fonts.cairo(p, weight)
        p.color = color
        p.textSize = size
        // A little smaller first, then cut: the name is the user's own.
        val width = p.measureText(text)
        if (width > room) p.textSize = max(size * 0.8f, size * room / width)
        p.textAlign = Paint.Align.CENTER
        val fits = TextUtils.ellipsize(text, p, room, TextUtils.TruncateAt.END).toString()
        c.drawText(fits, 0f, y - (p.fontMetrics.ascent + p.fontMetrics.descent) / 2, p)
    }

    private companion object {
        const val PETALS = 30
        const val MAX_PIXELS = 500_000f
        val LIGHT = Look(
            0xFFFFFEFA.toInt(), 0xFF1D211E.toInt(), 0xFF5C5F56.toInt(), 0xFF0B4A3A.toInt(), 0xFFE9E0CB.toInt(),
            0xFFD9CFB6.toInt(), 0xFFD9A648.toInt(),
            intArrayOf(0xFFA5352A.toInt(), 0xFF23405F.toInt(), 0xFF2F7257.toInt()),
        )
        val DARK = Look(
            0xFF171F1C.toInt(), 0xFFF3EEE2.toInt(), 0xFFA9AEA5.toInt(), 0xFF7FD3B0.toInt(), 0xFF2D3833.toInt(),
            0xFF3A463F.toInt(), 0xFFC4963F.toInt(),
            intArrayOf(0xFFB5463B.toInt(), 0xFF3B6592.toInt(), 0xFF3A8A69.toInt()),
        )
    }
}
