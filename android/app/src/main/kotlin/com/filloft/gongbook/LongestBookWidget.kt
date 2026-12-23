package com.filloft.gongbook

import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import java.time.LocalDate
import java.time.temporal.ChronoUnit
import org.json.JSONObject

class LongestBookWidget : PileCardWidget() {
    override fun content(
        context: Context,
        card: JSONObject,
        data: SharedPreferences,
    ): RemoteViews? {
        val book = card.optJSONObject("book") ?: return null
        val ink = book.getLong("ink").toInt()
        return RemoteViews(context.packageName, R.layout.widget_book).apply {
            setInt(R.id.widget_cover, "setColorFilter", book.getLong("color").toInt())
            setTextViewText(R.id.widget_title, book.getString("title"))
            setTextColor(R.id.widget_title, ink)
            setTextViewText(R.id.widget_days, waited(card, LocalDate.parse(book.getString("since"))))
            setTextColor(R.id.widget_days, ink)
            opens(context, book.getString("link"))
        }
    }

    private fun waited(card: JSONObject, since: LocalDate) =
        when (val days = ChronoUnit.DAYS.between(since, LocalDate.now()).coerceAtLeast(0)) {
            0L -> card.getString("dayZero")
            1L -> card.getString("dayOne")
            else -> card.getString("dayOther").replace("#", "$days")
        }
}
