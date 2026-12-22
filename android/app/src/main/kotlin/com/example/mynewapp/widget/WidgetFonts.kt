package com.example.mynewapp.widget

import android.content.Context
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build

/** The app's own fonts, read from where Flutter keeps them. */
class WidgetFonts(context: Context) {
    val cairo = font(context, "Cairo.ttf")
    val amiri = font(context, "Amiri-Bold.ttf")

    /** Sets [paint] to Cairo, a variable font, at [weight]. */
    fun cairo(paint: Paint, weight: Int) {
        paint.typeface = cairo
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            paint.fontVariationSettings = "'wght' $weight"
        } else {
            paint.isFakeBoldText = true
        }
    }

    private fun font(context: Context, name: String): Typeface = try {
        Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/$name")
    } catch (_: RuntimeException) {
        Typeface.DEFAULT_BOLD
    }
}
