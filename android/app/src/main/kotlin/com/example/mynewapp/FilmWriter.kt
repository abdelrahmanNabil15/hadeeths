package com.example.mynewapp

import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import java.io.File
import java.io.FileInputStream
import java.io.IOException
import java.nio.ByteBuffer

/**
 * Writes one MP4: H.264 from RGBA frames, which the graphics chip turns into the encoder's own colours,
 * and AAC from a WAV file. Must be made and used on one thread.
 */
class FilmWriter(
    private val path: String,
    width: Int,
    height: Int,
    private val fps: Int,
    voice: String?,
) {
    private val video: MediaCodec
    private var surface: FrameSurface? = null
    private val muxer: MediaMuxer
    private val info = MediaCodec.BufferInfo()
    private var track = -1
    private var frames = 0L

    /** The sound, encoded before the first frame: it is small, and the file needs its format at once. */
    private val sound: EncodedVoice?

    private var written = 0

    init {
        File(path).delete()
        val format = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, width, height).apply {
            setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatSurface)
            // 8 Mbit/s for 1080p, and less for less.
            setInteger(MediaFormat.KEY_BIT_RATE, (width.toLong() * height * 8_000_000 / (1080 * 1920)).toInt())
            setInteger(MediaFormat.KEY_FRAME_RATE, fps)
            setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 2)
        }
        sound = voice?.let { VoiceEncoder.encode(it) }
        muxer = MediaMuxer(path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        video = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
        try {
            video.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            surface = FrameSurface(video.createInputSurface(), width, height)
            video.start()
        } catch (e: Exception) {
            abandon()
            throw e
        }
    }

    fun add(rgba: ByteArray) {
        surface!!.draw(rgba, frames * 1_000_000_000L / fps)
        frames++
        drain(false)
    }

    private fun drain(end: Boolean) {
        var idle = 0
        while (true) {
            val index = video.dequeueOutputBuffer(info, if (end) 10_000L else 0L)
            if (index == MediaCodec.INFO_TRY_AGAIN_LATER) {
                if (!end) return
                if (++idle > 1_000) throw IOException("the encoder does not answer")
                continue
            }
            idle = 0
            if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                track = muxer.addTrack(video.outputFormat)
                val voiceTrack = sound?.let { muxer.addTrack(it.format) }
                muxer.start()
                if (voiceTrack != null) sound!!.writeTo(muxer, voiceTrack)
                continue
            }
            if (index < 0) continue
            val config = info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG != 0
            if (info.size > 0 && !config) {
                val out = video.getOutputBuffer(index)!!
                out.position(info.offset)
                out.limit(info.offset + info.size)
                muxer.writeSampleData(track, out, info)
                written++
            }
            video.releaseOutputBuffer(index, false)
            if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
        }
    }

    fun finish() {
        video.signalEndOfInputStream()
        drain(true)
        if (written == 0) throw IOException("the film is empty")
        muxer.stop()
        release()
    }

    fun abandon() {
        release()
        File(path).delete()
    }

    private fun release() {
        runCatching { video.stop() }
        runCatching { video.release() }
        surface?.release()
        surface = null
        runCatching { muxer.release() }
    }
}

/** A recording as AAC, whole. */
class EncodedVoice(val format: MediaFormat, private val parts: List<Pair<ByteArray, Long>>) {
    fun writeTo(muxer: MediaMuxer, track: Int) {
        val info = MediaCodec.BufferInfo()
        for ((bytes, time) in parts) {
            info.set(0, bytes.size, time, MediaCodec.BUFFER_FLAG_KEY_FRAME)
            muxer.writeSampleData(track, ByteBuffer.wrap(bytes), info)
        }
    }
}

object VoiceEncoder {
    private const val WAIT_US = 10_000L

    /** Encodes the WAV file at [path], of one channel. */
    fun encode(path: String): EncodedVoice {
        val parts = ArrayList<Pair<ByteArray, Long>>()
        var format: MediaFormat? = null
        FileInputStream(path).use { file ->
            val header = ByteArray(Pcm.HEADER)
            if (file.read(header) != Pcm.HEADER) throw IOException("no sound in the file")
            val rate = Pcm.rateOf(header)
            val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
            try {
                codec.configure(
                    MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, rate, 1).apply {
                        setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
                        setInteger(MediaFormat.KEY_BIT_RATE, 96_000)
                    },
                    null,
                    null,
                    MediaCodec.CONFIGURE_FLAG_ENCODE,
                )
                codec.start()
                val info = MediaCodec.BufferInfo()
                var sent = 0L
                var fed = false
                var idle = 0
                while (true) {
                    if (!fed) {
                        val index = codec.dequeueInputBuffer(WAIT_US)
                        if (index >= 0) {
                            val input = codec.getInputBuffer(index)!!
                            // Whole samples only.
                            val chunk = ByteArray(input.remaining() / 2 * 2)
                            val size = file.read(chunk)
                            val time = sent * 1_000_000 / (rate * 2)
                            if (size <= 0) {
                                codec.queueInputBuffer(index, 0, 0, time, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                                fed = true
                            } else {
                                input.put(chunk, 0, size)
                                codec.queueInputBuffer(index, 0, size, time, 0)
                                sent += size
                            }
                        }
                    }
                    val index = codec.dequeueOutputBuffer(info, WAIT_US)
                    if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) format = codec.outputFormat
                    if (index < 0) {
                        if (++idle > 2_000) throw IOException("the encoder does not answer")
                        continue
                    }
                    idle = 0
                    if (info.size > 0 && info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0) {
                        val out = codec.getOutputBuffer(index)!!
                        out.position(info.offset)
                        out.limit(info.offset + info.size)
                        parts.add(ByteArray(info.size).also { out.get(it) } to info.presentationTimeUs)
                    }
                    codec.releaseOutputBuffer(index, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                }
            } finally {
                runCatching { codec.stop() }
                codec.release()
            }
        }
        return EncodedVoice(format ?: throw IOException("the sound was not encoded"), parts)
    }
}
