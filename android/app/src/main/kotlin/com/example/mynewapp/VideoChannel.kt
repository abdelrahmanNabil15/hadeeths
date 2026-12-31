package com.example.mynewapp

import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The `hadeeths/video` channel: makes a verse film out of the frames Flutter draws, with the phone's own
 * codecs. All of it runs on one thread of its own, which also owns the OpenGL context.
 */
class VideoChannel(messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, NAME).apply { setMethodCallHandler(this@VideoChannel) }
    private val thread = HandlerThread("hadeeths.video").apply { start() }
    private val worker = Handler(thread.looper)
    private val main = Handler(Looper.getMainLooper())

    /** The film under way; touched on [thread] only. */
    private var film: FilmWriter? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        worker.post {
            try {
                when (call.method) {
                    "decode" -> VoiceDecoder.decode(call.argument<String>("from")!!, call.argument<String>("to")!!)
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
                    "add" -> film!!.add(call.arguments as ByteArray)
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
        worker.post { drop() }
        thread.quitSafely()
    }

    private companion object {
        const val NAME = "hadeeths/video"
    }
}
