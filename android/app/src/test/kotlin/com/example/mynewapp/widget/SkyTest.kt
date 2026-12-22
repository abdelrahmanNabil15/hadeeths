package com.example.mynewapp.widget

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class SkyTest {
    private val m = Sky.MINUTE

    // Minutes of the day: Fajr 315, sunrise 400, Dhuhr 729, Asr 912, Maghrib 1055, Isha 1132.
    private fun day(n: Long) =
        "day\t" + listOf(315, 400, 729, 912, 1055, 1132).joinToString("\t") { "${(n * 1440 + it) * m}" }

    private val fast = "sky\t${315 * m}\t${1055 * m}\t${315 * m}\tfast\t12\t30\tIftar in\t\tMaghrib 5:35 PM\t12 Ramadan"
    private val iftar = "sky\t${1055 * m}\t${1080 * m}\t${1055 * m}\tiftar\t12\t30\tMaghrib 5:35 PM\tTime for iftar\t\t12 Ramadan"
    private val eid = "sky\t${1440 * m}\t${2880 * m}\t${1440 * m}\teid\t1\t3\t\tEid Mubarak\t\t"

    private fun snapshot(vararg extra: String) = WidgetSnapshot.parse(
        (listOf(WidgetSnapshot.HEADER, "h", "t", "${729 * m}\tDhuhr\t12:09") + extra).joinToString("\n"),
    )!!

    private val sky = snapshot(day(0), day(1), fast, iftar, eid).sky!!

    @Test
    fun anOrdinarySnapshotHasNoSky() {
        assertNull(snapshot().sky)
        assertEquals(1, snapshot(day(0), fast).times.size)
    }

    @Test
    fun findsThePeriodOfTheMoment() {
        assertNull(sky.periodAt(314 * m))
        assertEquals(SkyKind.FAST, sky.periodAt(315 * m)!!.kind)
        assertEquals(SkyKind.FAST, sky.periodAt(1055 * m - 1)!!.kind)
        assertEquals("at Maghrib itself it is iftar", SkyKind.IFTAR, sky.periodAt(1055 * m)!!.kind)
        assertNull(sky.periodAt(1080 * m))
        assertEquals(1440 * m, sky.nextStart(1080 * m))
        assertNull(sky.nextStart(3000 * m))
    }

    @Test
    fun skipsDamagedAndUnknownPeriods() {
        val odd = snapshot(day(0), "sky\t1\t2", "sky\tx\t2\t1\tfast\t1\t30\t\t\t\t", "sky\t1\t2\t1\tparty\t1\t30\t\t\t\t").sky
        assertNotNull(odd)
        assertNull(odd!!.periodAt(1))
        assertNull(snapshot("day\t1\t2").sky)
    }

    @Test
    fun theSunCrossesFromFajrToMaghrib() {
        val p = sky.periodAt(400 * m)!!
        assertTrue(p.countsDown)
        assertEquals(0f, p.progress(315 * m), 0.001f)
        assertEquals(0.5f, p.progress(685 * m), 0.001f)
        assertEquals(1f, p.progress(1055 * m), 0.001f)
    }

    @Test
    fun theSkyFollowsTheDay() {
        assertEquals(0xFF144C85.toInt(), sky.colors(729 * m)[0])
        assertEquals("night after Isha", 0xFF050A1A.toInt(), sky.colors(1300 * m)[0])
        assertArrayEquals("outside the days it knows", sky.colors(1300 * m), sky.colors(9999 * m))
        assertEquals(0f, sky.night(729 * m), 0f)
        assertEquals(1f, sky.night(1300 * m), 0f)
        assertEquals(1f, sky.night(100 * m), 0f)
    }

    @Test
    fun lanternsLightAtMaghrib() {
        assertFalse(sky.lanternsLit(1055 * m - 1))
        assertTrue(sky.lanternsLit(1055 * m))
        assertTrue(sky.lanternsLit(1500 * m))
        assertFalse(sky.lanternsLit(729 * m))
    }

    @Test
    fun withoutExactAlarmsTheCountdownStopsBeforeItCouldPassZero() {
        val p = sky.periodAt(400 * m)!!
        assertTrue(SkySchedule.showsCountdown(p, 1054 * m, exact = true))
        assertTrue(SkySchedule.showsCountdown(p, 1034 * m, exact = false))
        assertFalse(SkySchedule.showsCountdown(p, 1035 * m, exact = false))
        // Every redraw on the way there, each as late as the system may make it.
        var now = 900 * m
        while (true) {
            val next = SkySchedule.next(p, null, now, exact = false)
            assertTrue(next.atMillis > now)
            if (next.atMillis >= p.toMillis) break
            val counting = SkySchedule.showsCountdown(p, now, exact = false)
            now = next.atMillis + SkySchedule.WINDOW
            if (counting) assertTrue("still above zero", now <= p.toMillis)
            if (now >= p.toMillis) break
        }
    }

    @Test
    fun redrawsAtTheEndOnTheDotAndMeanwhileNowAndThen() {
        val p = sky.periodAt(400 * m)!!
        assertEquals(Redraw(415 * m, false), SkySchedule.next(p, 729 * m, 400 * m, exact = true))
        assertEquals(Redraw(1055 * m, true), SkySchedule.next(p, null, 1050 * m, exact = true))
        val eid = sky.periodAt(1500 * m)!!
        assertEquals("its footer names the next prayer", Redraw(1505 * m, true), SkySchedule.next(eid, 1505 * m, 1500 * m, true))
    }

    @Test
    fun writesTheNextPrayerInLatinDigits() {
        assertEquals("3:13 م", latinDigits("٣:١٣ م"))
        assertEquals("5:46 PM", latinDigits("5:46 PM"))
    }

    @Test
    fun anOrdinaryPrayerGivesWayToRamadanAndEid() {
        val isha = "sky\t${1132 * m}\t${1755 * m}\t${1132 * m}\tprayer\t3\t0\tFajr in\t\t5:15 AM\tFajr 5:15 AM"
        val s = snapshot(day(0), day(1), isha, eid).sky!!
        assertEquals(SkyKind.PRAYER, s.periodAt(1439 * m)!!.kind)
        assertEquals("Eid begins before the prayer", SkyKind.EID, s.periodAt(1440 * m)!!.kind)
        assertEquals(1440 * m, s.nextStart(1300 * m))
    }

    @Test
    fun theSunThenTheMoonCrossAnOrdinaryDay() {
        assertEquals(SkyArc(true, 0.5f), sky.arc(685 * m))
        assertEquals(SkyArc(false, 0f), sky.arc(1055 * m))
        assertEquals("after midnight the same night goes on", 0.55f, sky.arc(1440 * m).progress, 0.001f)
    }

    @Test
    fun namesTheFivePrayersOfTheDay() {
        assertEquals(listOf(315, 729, 912, 1055, 1132).map { it * m }, sky.prayersOfDay(400 * m))
        assertEquals("after Isha those of tomorrow", 1755 * m, sky.prayersOfDay(1755 * m).first())
        assertEquals("5:23", clockOnly("5:23 ص"))
    }
}
