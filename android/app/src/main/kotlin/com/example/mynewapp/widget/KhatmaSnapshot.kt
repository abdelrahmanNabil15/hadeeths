package com.example.mynewapp.widget

/** The khatma on one day (see lib/app/khatma_widget_snapshot.dart). */
data class KhatmaDay(
    val fromMillis: Long,
    /** How much of the wird is read, 0 to 1; null when there is none that day. */
    val share: Float?,
    val middle: String,
    val title: String,
    val line: String,
)

/** What the app wrote for the khatma widget; no Android class, so it is unit-tested on the JVM. */
class KhatmaSnapshot(val juz: List<Float>, private val days: List<KhatmaDay>) {
    /** The last day that has begun; a clock set back shows the first one. */
    fun dayAt(nowMillis: Long): KhatmaDay = days.lastOrNull { it.fromMillis <= nowMillis } ?: days.first()

    fun nextChange(nowMillis: Long): Long? = days.firstOrNull { it.fromMillis > nowMillis }?.fromMillis

    companion object {
        const val HEADER = "hadeeths-khatma 1"

        /** Null for anything that is not a snapshot of this version. Bad lines are skipped. */
        fun parse(text: String?): KhatmaSnapshot? {
            val lines = text?.split('\n') ?: return null
            if (lines.size < 3 || lines[0] != HEADER) return null
            val juz = lines[1].split(',').mapNotNull { it.toIntOrNull() }.map { (it / 1000f).coerceIn(0f, 1f) }
            val days = lines.drop(2).mapNotNull { line ->
                val p = line.split('\t')
                val from = p[0].toLongOrNull()
                val share = p.getOrNull(1)?.toIntOrNull()
                if (p.size != 5 || from == null || share == null) return@mapNotNull null
                KhatmaDay(from, if (share < 0) null else (share / 1000f).coerceAtMost(1f), p[2], p[3], p[4])
            }.sortedBy { it.fromMillis }
            return if (days.isEmpty()) null else KhatmaSnapshot(juz, days)
        }

        /** How far up a petal its cloth stands: the same as KhatmaRose.fill in the app. */
        fun fill(share: Float): Float = when {
            share <= 0f -> 0f
            share >= 1f -> 1f
            else -> 0.3f + 0.6f * share
        }
    }
}
