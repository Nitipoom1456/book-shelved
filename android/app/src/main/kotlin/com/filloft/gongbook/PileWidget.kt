package com.filloft.gongbook

import android.content.Context
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.widget.RemoteViews
import org.json.JSONObject

class PileWidget : PileCardWidget() {
    override fun content(
        context: Context,
        card: JSONObject,
        data: SharedPreferences,
    ): RemoteViews? {
        val pile = card.optJSONObject("pile") ?: return null
        return RemoteViews(context.packageName, R.layout.widget_pile).apply {
            setTextViewText(R.id.widget_height, pile.getString("height"))
            setTextViewText(R.id.widget_count, pile.getString("books"))
            data.getString("pile_picture", null)?.let {
                setImageViewBitmap(R.id.widget_picture, BitmapFactory.decodeFile(it))
            }
            opens(context, card.getString("pileLink"))
        }
    }
}
