package com.filloft.gongbook

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import es.antonborri.home_widget.HomeWidgetScheduler
import java.time.LocalDate
import java.time.ZoneId
import org.json.JSONObject

abstract class PileCardWidget : HomeWidgetProvider() {
    abstract fun content(context: Context, card: JSONObject, data: SharedPreferences): RemoteViews?

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val views =
            runCatching { views(context, widgetData) }.getOrNull()
                ?: message(
                    context,
                    R.drawable.widget_books,
                    context.getString(R.string.widget_unopened),
                    link = null,
                )
        appWidgetManager.updateAppWidget(appWidgetIds, views)
        val midnight = LocalDate.now().plusDays(1).atStartOfDay(ZoneId.systemDefault())
        HomeWidgetScheduler.schedule(
            context,
            javaClass.name,
            listOf(midnight.toInstant().toEpochMilli()),
        )
    }

    private fun views(context: Context, data: SharedPreferences): RemoteViews? {
        val card = JSONObject(data.getString("pile_card", null) ?: return null)
        if (!card.getBoolean("unlocked")) {
            return message(
                context,
                R.drawable.widget_lock,
                card.getString("locked"),
                card.getString("lockedLink"),
            )
        }
        return content(context, card, data)
            ?: message(
                context,
                R.drawable.widget_books,
                card.getString("empty"),
                card.getString("pileLink"),
            )
    }

    private fun message(context: Context, symbol: Int, text: String, link: String?) =
        RemoteViews(context.packageName, R.layout.widget_message).apply {
            setImageViewResource(R.id.widget_symbol, symbol)
            setTextViewText(R.id.widget_text, text)
            opens(context, link)
        }

    protected fun RemoteViews.opens(context: Context, link: String?) =
        setOnClickPendingIntent(
            android.R.id.background,
            HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                link?.let(Uri::parse),
            ),
        )
}
