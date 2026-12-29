package com.example.mynewapp.widget

import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** What a stretch of time shows; the names are those lib/app/widget_sky.dart writes. */
enum class SkyKind { PRAYER, BEFORE, FAST, IFTAR, NIGHT, EID }

/** The sun or the moon, and how far along its arc it is. */
data class SkyArc(val sun: Boolean, val progress: Float)

/** One `sky` line: what the widget says between two moments. */
data class SkyPeriod(
    val fromMillis: Long,
    val toMillis: Long,
    val arcFromMillis: Long,
    val kind: SkyKind,
    val day: Int,
    val of: Int,
    val heading: String,
    /** Empty: count down to [toMillis]. */
    val main: String,
    /** Empty: the next prayer. */
    val footer: String,
    val caption: String,
) {
    val countsDown get() = main.isEmpty()

    /** How far along its arc the sun or the moon is, 0 to 1. */
    fun progress(nowMillis: Long): Float =
        ((nowMillis - arcFromMillis).toFloat() / max(1L, toMillis - arcFromMillis)).coerceIn(0f, 1f)
}

/**
 * The sky part of a snapshot: the prayer times that colour it and the periods. No Android
 * class here, so it is unit-tested on the JVM.
 */
class Sky(private val days: List<LongArray>, private val periods: List<SkyPeriod>) {
    /** What to show now: Ramadan and Eid before the ordinary prayer they lie over. */
    fun periodAt(nowMillis: Long): SkyPeriod? {
        val current = periods.filter { nowMillis >= it.fromMillis && nowMillis < it.toMillis }
        return current.firstOrNull { it.kind != SkyKind.PRAYER } ?: current.firstOrNull()
    }

    /** Where the sun is from Fajr to Maghrib, or the moon from Maghrib to Fajr, 0 to 1. */
    fun arc(nowMillis: Long): SkyArc {
        val today = days.lastOrNull { nowMillis >= it[FAJR] } ?: return SkyArc(false, 0.5f)
        val sun = nowMillis < today[MAGHRIB]
        val from = if (sun) today[FAJR] else today[MAGHRIB]
        val to = if (sun) today[MAGHRIB] else today[FAJR] + 24 * 60 * MINUTE
        return SkyArc(sun, ((nowMillis - from).toFloat() / (to - from)).coerceIn(0f, 1f))
    }

    /** The five prayers, without sunrise, of the day [prayerMillis] belongs to. */
    fun prayersOfDay(prayerMillis: Long): List<Long> {
        val day = days.firstOrNull { prayerMillis in it } ?: return emptyList()
        return day.filterIndexed { i, _ -> i != SUNRISE }
    }

    /** When the next period starts, for a widget that shows the ordinary view until then. */
    fun nextStart(nowMillis: Long): Long? =
        periods.map { it.fromMillis }.filter { it > nowMillis }.minOrNull()

    /** The four colours of the sky, from its top to the horizon. */
    fun colors(nowMillis: Long): IntArray {
        val frames = days.flatMap { frames(it) }.sortedBy { it.first }
        val after = frames.indexOfFirst { it.first > nowMillis }
        if (after <= 0) return NIGHT
        val (from, a) = frames[after - 1]
        val (to, b) = frames[after]
        val t = (nowMillis - from).toFloat() / (to - from)
        return IntArray(4) { mix(a[it], b[it], t) }
    }

    /** 0 by day, 1 when the stars are out. */
    fun night(nowMillis: Long): Float {
        val day = days.lastOrNull { nowMillis >= it[FAJR] - 25 * MINUTE } ?: return 1f
        val dawn = 1f - (nowMillis - (day[FAJR] - 25 * MINUTE)).toFloat() / (45 * MINUTE)
        val dusk = (nowMillis - day[MAGHRIB]).toFloat() / (45 * MINUTE)
        return max(dawn, dusk).coerceIn(0f, 1f)
    }

    /** The lanterns are lit from Maghrib until just after Fajr. */
    fun lanternsLit(nowMillis: Long): Boolean {
        val day = days.lastOrNull { nowMillis >= it[FAJR] } ?: return true
        return nowMillis >= day[MAGHRIB] || nowMillis < day[FAJR] + 15 * MINUTE
    }

    private fun frames(t: LongArray) = listOf(
        t[FAJR] - 25 * MINUTE to NIGHT,
        t[FAJR] + 35 * MINUTE to DAWN,
        t[SUNRISE] + 5 * MINUTE to SUNRISE_SKY,
        (t[SUNRISE] + t[DHUHR]) / 2 to MORNING,
        t[DHUHR] to NOON,
        t[ASR] to AFTERNOON,
        t[MAGHRIB] - 55 * MINUTE to GOLDEN,
        t[MAGHRIB] - 4 * MINUTE to SUNSET,
        t[MAGHRIB] + 32 * MINUTE to DUSK,
        t[ISHA] + 10 * MINUTE to NIGHT,
    )

    companion object {
        const val MINUTE = 60_000L
        private const val FAJR = 0
        private const val SUNRISE = 1
        private const val DHUHR = 2
        private const val ASR = 3
        private const val MAGHRIB = 4
        private const val ISHA = 5

        // The same skies as the app's Home (SkyPalette in home_sky.dart).
        private val NIGHT = sky(0x050A1A, 0x0A1430, 0x141E44, 0x2A2F55)
        private val DAWN = sky(0x0F1A42, 0x2A3568, 0x8A6A86, 0xD08C78)
        private val SUNRISE_SKY = sky(0x28497A, 0x5A6F98, 0xD3A99C, 0xF6C590)
        private val MORNING = sky(0x1E5486, 0x3F72A2, 0xA9C4D6, 0xF0DEC2)
        private val NOON = sky(0x144C85, 0x2C679E, 0x86B2D8, 0xD1E3EE)
        private val AFTERNOON = sky(0x20527F, 0x466F98, 0xA7B8C2, 0xEDD1A2)
        private val GOLDEN = sky(0x25446F, 0x56688F, 0xC79A86, 0xF4B678)
        private val SUNSET = sky(0x232B58, 0x58487A, 0xB35F74, 0xF1955A)
        private val DUSK = sky(0x0E1534, 0x22284F, 0x4B3D63, 0x8E5A5C)

        private fun sky(vararg rgb: Int) = IntArray(rgb.size) { rgb[it] or (0xFF shl 24) }

        fun mix(a: Int, b: Int, t: Float): Int {
            var out = 0
            for (shift in intArrayOf(24, 16, 8, 0)) {
                val from = a ushr shift and 0xFF
                val to = b ushr shift and 0xFF
                out = out or ((from + (to - from) * t).roundToInt().coerceIn(0, 255) shl shift)
            }
            return out
        }

        /** Null without `day` lines: the app sent an ordinary snapshot. Bad lines are skipped. */
        fun parse(lines: List<String>): Sky? {
            val days = mutableListOf<LongArray>()
            val periods = mutableListOf<SkyPeriod>()
            for (line in lines) {
                val parts = line.split('\t')
                if (parts[0] == "day" && parts.size == 7) {
                    val times = parts.drop(1).mapNotNull { it.toLongOrNull() }
                    if (times.size == 6) days += times.toLongArray()
                } else if (parts[0] == "sky" && parts.size == 11) {
                    period(parts)?.let { periods += it }
                }
            }
            if (days.isEmpty()) return null
            return Sky(days.sortedBy { it[FAJR] }, periods.sortedBy { it.fromMillis })
        }

        private fun period(p: List<String>): SkyPeriod? {
            val kind = SkyKind.entries.firstOrNull { it.name.equals(p[4], ignoreCase = true) }
            val from = p[1].toLongOrNull()
            val to = p[2].toLongOrNull()
            val arc = p[3].toLongOrNull()
            val day = p[5].toIntOrNull()
            val of = p[6].toIntOrNull()
            if (kind == null || from == null || to == null || arc == null || day == null || of == null) {
                return null
            }
            return SkyPeriod(from, to, arc, kind, day, of, p[7], p[8], p[9], p[10])
        }
    }
}

/** When to draw again, and whether that moment must not be missed. */
data class Redraw(val atMillis: Long, val onTheDot: Boolean)

object SkySchedule {
    /** The sun and the sky move this often. */
    const val STEP = 15 * Sky.MINUTE

    /** How late the system may run an alarm of an app without exact alarms. */
    const val WINDOW = 10 * Sky.MINUTE

    /**
     * Whether to show a running countdown. Without exact alarms the redraw at the end can be up to
     * [WINDOW] late, and a countdown would run below zero just at iftar; so for the last stretch
     * the widget shows the time itself, which is never wrong.
     */
    fun showsCountdown(period: SkyPeriod, nowMillis: Long, exact: Boolean): Boolean =
        period.countsDown && (exact || period.toMillis - nowMillis > 2 * WINDOW)

    fun next(period: SkyPeriod, nextPrayerMillis: Long?, nowMillis: Long, exact: Boolean): Redraw {
        val end = if (period.footer.isEmpty() && nextPrayerMillis != null) {
            min(period.toMillis, nextPrayerMillis)
        } else {
            period.toMillis
        }
        val step = nowMillis + STEP
        val candidates = mutableListOf(Redraw(end, true), Redraw(step, false))
        val stop = period.toMillis - 2 * WINDOW
        if (showsCountdown(period, nowMillis, exact) && !exact) candidates += Redraw(stop, false)
        return candidates.minBy { it.atMillis }
    }
}

/** The sky is written in Latin digits; the ordinary times follow the language of the app. */
fun latinDigits(text: String): String =
    text.map { if (it in '٠'..'٩') '0' + (it - '٠') else it }.joinToString("")

/** "5:23" of "5:23 PM": under the names of the prayers there is no room for more. */
fun clockOnly(time: String): String = time.filter { it in '0'..'9' || it == ':' }
