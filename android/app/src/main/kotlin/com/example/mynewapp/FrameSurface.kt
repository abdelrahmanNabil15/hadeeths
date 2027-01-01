package com.example.mynewapp

import android.opengl.EGL14
import android.opengl.EGLConfig
import android.opengl.EGLContext
import android.opengl.EGLDisplay
import android.opengl.EGLExt
import android.opengl.EGLSurface
import android.opengl.GLES20
import android.view.Surface
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder

/** Draws RGBA frames onto a video encoder's surface with OpenGL. Bound to the thread that makes it. */
class FrameSurface(private val surface: Surface, private val width: Int, private val height: Int) {
    private val display: EGLDisplay = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
    private var context: EGLContext = EGL14.EGL_NO_CONTEXT
    private var window: EGLSurface = EGL14.EGL_NO_SURFACE
    private val pixels: ByteBuffer = ByteBuffer.allocateDirect(width * height * 4).order(ByteOrder.nativeOrder())

    init {
        try {
            val version = IntArray(2)
            check(EGL14.eglInitialize(display, version, 0, version, 1), "initialize")
            val configs = arrayOfNulls<EGLConfig>(1)
            val count = IntArray(1)
            val wanted = intArrayOf(
                EGL14.EGL_RED_SIZE, 8, EGL14.EGL_GREEN_SIZE, 8, EGL14.EGL_BLUE_SIZE, 8, EGL14.EGL_ALPHA_SIZE, 8,
                EGL14.EGL_RENDERABLE_TYPE, EGL14.EGL_OPENGL_ES2_BIT, EGL_RECORDABLE_ANDROID, 1, EGL14.EGL_NONE,
            )
            check(EGL14.eglChooseConfig(display, wanted, 0, configs, 0, 1, count, 0) && count[0] > 0, "config")
            context = EGL14.eglCreateContext(
                display, configs[0], EGL14.EGL_NO_CONTEXT,
                intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 2, EGL14.EGL_NONE), 0,
            )
            check(context != EGL14.EGL_NO_CONTEXT, "context")
            window = EGL14.eglCreateWindowSurface(display, configs[0], surface, intArrayOf(EGL14.EGL_NONE), 0)
            check(window != EGL14.EGL_NO_SURFACE, "surface")
            check(EGL14.eglMakeCurrent(display, window, window, context), "current")
            prepare()
        } catch (e: Exception) {
            release()
            throw e
        }
    }

    private fun check(done: Boolean, what: String) {
        if (!done) throw IOException("EGL $what failed: ${EGL14.eglGetError()}")
    }

    private fun prepare() {
        val program = GLES20.glCreateProgram()
        for ((type, source) in listOf(GLES20.GL_VERTEX_SHADER to VERTEX, GLES20.GL_FRAGMENT_SHADER to FRAGMENT)) {
            val shader = GLES20.glCreateShader(type)
            GLES20.glShaderSource(shader, source)
            GLES20.glCompileShader(shader)
            GLES20.glAttachShader(program, shader)
        }
        GLES20.glLinkProgram(program)
        val linked = IntArray(1)
        GLES20.glGetProgramiv(program, GLES20.GL_LINK_STATUS, linked, 0)
        if (linked[0] == 0) throw IOException("shader: ${GLES20.glGetProgramInfoLog(program)}")
        GLES20.glUseProgram(program)
        // One triangle over the whole frame.
        val corners = ByteBuffer.allocateDirect(24).order(ByteOrder.nativeOrder()).asFloatBuffer()
        corners.put(floatArrayOf(-1f, -1f, 3f, -1f, -1f, 3f)).position(0)
        // Kept by OpenGL itself. Given a buffer of ours it would hold only its address, and read whatever
        // is there once the garbage collector had taken the buffer: the film then lost its picture.
        val kept = IntArray(1)
        GLES20.glGenBuffers(1, kept, 0)
        GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER, kept[0])
        GLES20.glBufferData(GLES20.GL_ARRAY_BUFFER, 24, corners, GLES20.GL_STATIC_DRAW)
        val at = GLES20.glGetAttribLocation(program, "at")
        GLES20.glEnableVertexAttribArray(at)
        GLES20.glVertexAttribPointer(at, 2, GLES20.GL_FLOAT, false, 0, 0)
        val texture = IntArray(1)
        GLES20.glGenTextures(1, texture, 0)
        GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, texture[0])
        for (side in intArrayOf(GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_TEXTURE_WRAP_T)) {
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, side, GLES20.GL_CLAMP_TO_EDGE)
        }
        for (filter in intArrayOf(GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_TEXTURE_MAG_FILTER)) {
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, filter, GLES20.GL_LINEAR)
        }
        GLES20.glTexImage2D(
            GLES20.GL_TEXTURE_2D, 0, GLES20.GL_RGBA, width, height, 0,
            GLES20.GL_RGBA, GLES20.GL_UNSIGNED_BYTE, null,
        )
        GLES20.glViewport(0, 0, width, height)
    }

    fun draw(rgba: ByteArray, timeNs: Long) {
        if (rgba.size != pixels.capacity()) throw IOException("a frame of the wrong size")
        pixels.clear()
        pixels.put(rgba)
        pixels.position(0)
        GLES20.glTexSubImage2D(
            GLES20.GL_TEXTURE_2D, 0, 0, 0, width, height,
            GLES20.GL_RGBA, GLES20.GL_UNSIGNED_BYTE, pixels,
        )
        GLES20.glDrawArrays(GLES20.GL_TRIANGLES, 0, 3)
        EGLExt.eglPresentationTimeANDROID(display, window, timeNs)
        check(EGL14.eglSwapBuffers(display, window), "swap")
    }

    fun release() {
        EGL14.eglMakeCurrent(display, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT)
        if (window != EGL14.EGL_NO_SURFACE) EGL14.eglDestroySurface(display, window)
        if (context != EGL14.EGL_NO_CONTEXT) EGL14.eglDestroyContext(display, context)
        window = EGL14.EGL_NO_SURFACE
        context = EGL14.EGL_NO_CONTEXT
        // The display is shared with Flutter's own drawing: only this thread lets go of it.
        EGL14.eglReleaseThread()
        surface.release()
    }

    private companion object {
        const val EGL_RECORDABLE_ANDROID = 0x3142
        const val VERTEX = """
            attribute vec2 at;
            varying vec2 seen;
            void main() {
              seen = vec2(at.x * 0.5 + 0.5, 0.5 - at.y * 0.5);
              gl_Position = vec4(at, 0.0, 1.0);
            }
        """
        const val FRAGMENT = """
            precision mediump float;
            varying highp vec2 seen;
            uniform sampler2D frame;
            void main() { gl_FragColor = vec4(texture2D(frame, seen).rgb, 1.0); }
        """
    }
}
