package com.example.mynewapp

import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.nio.ByteBuffer
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors

/**
 * The `hadeeths/video` channel: makes a verse film out of the frames Flutter draws, with the phone's own
 * codecs. All of it runs on one thread of its own, which also owns the OpenGL context.
 */
class VideoChannel(private val messenger: BinaryMessenger, private val gallery: FilmGallery) :
    MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, NAME).apply { setMethodCallHandler(this@VideoChannel) }
    private val thread = HandlerThread("hadeeths.video").apply { start() }
    private val worker = Handler(thread.looper)
    private val main = Handler(Looper.getMainLooper())

    /** Recordings are decoded beside each other: each is mostly waiting for its codec. */
    private val decoders = Executors.newFixedThreadPool(3)

    /** The film under way; touched on [thread] only. */
    private var film: FilmWriter? = null

    init {
        // The frames come beside the method channel, as they are: its codec copies eight megabytes several
        // times over, and on the main thread, which took longer than writing the frame.
        messenger.setMessageHandler(
            FRAMES,
            { frame, reply -> reply.reply(answer(add(frame))) },
            messenger.makeBackgroundTaskQueue(),
        )
    }

    /** Writes [frame] and answers what went wrong, if anything. The buffer is ours only until this returns. */
    private fun add(frame: ByteBuffer?): String? {
        var problem: String? = null
        val done = CountDownLatch(1)
        val taken = worker.post {
            try {
                film!!.add(frame!!)
            } catch (e: Exception) {
                drop()
                problem = e.toString()
            } catch (e: OutOfMemoryError) {
                drop()
                problem = "out of memory"
            }
            done.countDown()
        }
        if (!taken) return "closed"
        done.await()
        return problem
    }

    /** One zero byte, or the [problem]. A reply is read up to its position. */
    private fun answer(problem: String?): ByteBuffer {
        val bytes = problem?.toByteArray() ?: byteArrayOf(0)
        return ByteBuffer.allocateDirect(bytes.size).put(bytes)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        // These touch no film under way: failing, they leave it alone.
        when (call.method) {
            "canSave" -> return result.success(gallery.supported)
            "save" -> {
                worker.post {
                    val error = runCatching { gallery.save(call.argument<String>("path")!!) }.exceptionOrNull()
                    main.post {
                        if (error == null) result.success(null) else result.error("save", error.toString(), null)
                    }
                }
                return
            }
            "decode" -> {
                decoders.execute {
                    val error = runCatching {
                        VoiceDecoder.decode(call.argument<String>("from")!!, call.argument<String>("to")!!)
                    }.exceptionOrNull()
                    main.post {
                        if (error == null) result.success(null) else result.error("video", error.toString(), null)
                    }
                }
                return
            }
        }
        worker.post {
            try {
                when (call.method) {
                    "start" -> {
                        drop()
                        film = FilmWriter(
                            path = call.argument<String>("path")!!,
                            width = call.argument<Int>("width")!!,
                            height = call.argument<Int>("height")!!,
                            fps = call.argument<Int>("fps")!!,
                            voice = call.argument<String>("audio"),
                        )
                    }
                    "finish" -> {
                        film!!.finish()
                        film = null
                    }
                    "cancel" -> drop()
                    else -> {
                        main.post { result.notImplemented() }
                        return@post
                    }
                }
                main.post { result.success(null) }
            } catch (e: Exception) {
                drop()
                main.post { result.error("video", e.toString(), null) }
            } catch (e: OutOfMemoryError) {
                drop()
                main.post { result.error("video", "out of memory", null) }
            }
        }
    }

    /** Gives up on the film under way and removes its file. */
    private fun drop() {
        val under = film ?: return
        film = null
        under.abandon()
    }

    fun close() {
        channel.setMethodCallHandler(null)
        messenger.setMessageHandler(FRAMES, null)
        worker.post { drop() }
        thread.quitSafely()
        decoders.shutdown()
    }

    private companion object {
        const val NAME = "hadeeths/video"
        const val FRAMES = "hadeeths/video/frames"
    }
}
