package com.example.mynewapp.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class KhatmaSnapshotTest {
    private val snapshot = KhatmaSnapshot.parse(
        listOf(KhatmaSnapshot.HEADER, "1000,476,0", "200\t0\t0\tMine\t0 of 21", "100\t381\t8\tMine\t8 of 21", "bad").joinToString("\n"),
    )!!

    @Test
    fun showsTheDayThatHasBegun() {
        assertEquals("8", snapshot.dayAt(150).middle)
        assertEquals(0.381f, snapshot.dayAt(150).share)
        assertEquals(200L, snapshot.nextChange(150))
        assertEquals("0 of 21", snapshot.dayAt(200).line)
        assertNull(snapshot.nextChange(200))
        assertEquals("a clock set back", "8", snapshot.dayAt(1).middle)
        assertEquals(listOf(1f, 0.476f, 0f), snapshot.juz)
    }

    @Test
    fun refusesAnythingElse() {
        assertNull(KhatmaSnapshot.parse(null))
        assertNull(KhatmaSnapshot.parse("${WidgetSnapshot.HEADER}\n\n1\t0\t\ta\tb"))
        assertNull(KhatmaSnapshot.parse("${KhatmaSnapshot.HEADER}\n\nx"))
        assertNull(KhatmaSnapshot.parse("${KhatmaSnapshot.HEADER}\n\n1\t-1\t\ta\tb")!!.dayAt(1).share)
    }

    @Test
    fun aStartedPetalShowsAndOnlyAFinishedOneIsFull() {
        assertEquals(0f, KhatmaSnapshot.fill(0f), 0f)
        assertEquals(1f, KhatmaSnapshot.fill(1f), 0f)
        assertEquals(0.6f, KhatmaSnapshot.fill(0.5f), 0.001f)
    }
}
