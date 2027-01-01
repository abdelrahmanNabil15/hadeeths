package com.example.mynewapp

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder

class PcmTest {
    @Test
    fun `two channels become their average`() {
        val sound = ByteBuffer.allocate(8).order(ByteOrder.nativeOrder())
        shortArrayOf(100, 300, -50, 50).forEach { sound.putShort(it) }
        sound.flip()
        val out = ByteBuffer.wrap(Pcm.oneChannel(sound, 2)).order(ByteOrder.LITTLE_ENDIAN).asShortBuffer()
        assertArrayEquals(shortArrayOf(200, 0), ShortArray(2) { out.get(it) })
    }

    @Test
    fun `the header says the rate and the length`() {
        val header = Pcm.header(22_050, 10)
        assertEquals(Pcm.HEADER, header.size)
        assertEquals(22_050, Pcm.rateOf(header))
        assertEquals(20, ByteBuffer.wrap(header).order(ByteOrder.LITTLE_ENDIAN).getInt(40))
        assertEquals("RIFF", String(header, 0, 4))
    }
}
