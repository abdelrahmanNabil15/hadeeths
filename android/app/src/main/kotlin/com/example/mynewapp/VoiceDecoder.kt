package com.example.mynewapp

import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import java.io.File
import java.io.IOException
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Turns a recording into WAV: one channel, 16 bits, at its own rate. */
object VoiceDecoder {
    private const val WAIT_US = 10_000L

    /** How many times in a row the decoder may have nothing to say before it is given up on (20 s). */
    private const val PATIENCE = 2_000

    fun decode(from: String, to: String) {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            extractor.setDataSource(from)
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true
            } ?: throw IOException("no sound in the file")
            val format = extractor.getTrackFormat(track)
            extractor.selectTrack(track)
            val decoder = MediaCodec.createDecoderByType(format.getString(MediaFormat.KEY_MIME)!!)
            codec = decoder
            decoder.configure(format, null, null, 0)
            decoder.start()
            RandomAccessFile(File(to), "rw").use { file ->
                file.setLength(0)
                file.write(ByteArray(Pcm.HEADER))
                val rate = drain(extractor, decoder, format, file)
                val samples = ((file.length() - Pcm.HEADER) / 2).toInt()
                if (samples == 0) throw IOException("the recording is empty")
                file.seek(0)
                file.write(Pcm.header(rate, samples))
            }
        } finally {
            codec?.let {
                runCatching { it.stop() }
                it.release()
            }
            extractor.release()
        }
    }

    private fun drain(extractor: MediaExtractor, codec: MediaCodec, format: MediaFormat, file: RandomAccessFile): Int {
        var rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        val info = MediaCodec.BufferInfo()
        var fed = false
        var idle = 0
        while (true) {
            if (!fed) {
                val index = codec.dequeueInputBuffer(WAIT_US)
                if (index >= 0) {
                    val size = extractor.readSampleData(codec.getInputBuffer(index)!!, 0)
                    if (size < 0) {
                        codec.queueInputBuffer(index, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                        fed = true
                    } else {
                        codec.queueInputBuffer(index, 0, size, extractor.sampleTime, 0)
                        extractor.advance()
                    }
                }
            }
            val index = codec.dequeueOutputBuffer(info, WAIT_US)
            if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                val now = codec.outputFormat
                rate = now.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                channels = now.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                if (now.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                    now.getInteger(MediaFormat.KEY_PCM_ENCODING) != AudioFormat.ENCODING_PCM_16BIT
                ) {
                    throw IOException("unexpected sound format")
                }
            }
            if (index < 0) {
                if (++idle > PATIENCE) throw IOException("the decoder does not answer")
                continue
            }
            idle = 0
            if (info.size > 0) {
                val out = codec.getOutputBuffer(index)!!
                out.position(info.offset)
                out.limit(info.offset + info.size)
                file.write(Pcm.oneChannel(out, channels))
            }
            codec.releaseOutputBuffer(index, false)
            if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return rate
        }
    }
}

/** Uncompressed sound, 16 bits a sample. Plain Kotlin, tested on the JVM. */
object Pcm {
    const val HEADER = 44

    /** [samples] of one channel at [rate], as a WAV file begins. */
    fun header(rate: Int, samples: Int): ByteArray =
        ByteBuffer.allocate(HEADER).order(ByteOrder.LITTLE_ENDIAN)
            .put("RIFF".toByteArray()).putInt(36 + samples * 2).put("WAVE".toByteArray())
            .put("fmt ".toByteArray()).putInt(16).putShort(1).putShort(1)
            .putInt(rate).putInt(rate * 2).putShort(2).putShort(16)
            .put("data".toByteArray()).putInt(samples * 2)
            .array()

    /** The average of the channels of [sound]. */
    fun oneChannel(sound: ByteBuffer, channels: Int): ByteArray {
        val input = sound.slice().order(ByteOrder.nativeOrder()).asShortBuffer()
        val frames = input.remaining() / channels
        val out = ByteBuffer.allocate(frames * 2).order(ByteOrder.LITTLE_ENDIAN)
        for (i in 0 until frames) {
            var sum = 0
            for (c in 0 until channels) sum += input.get(i * channels + c)
            out.putShort((sum / channels).toShort())
        }
        return out.array()
    }

    /** The rate a WAV file written by this app says it has. */
    fun rateOf(header: ByteArray): Int = ByteBuffer.wrap(header).order(ByteOrder.LITTLE_ENDIAN).getInt(24)
}
