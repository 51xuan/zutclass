package cn.edu.zut.zutclass.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import cn.edu.zut.zutclass.MainActivity
import cn.edu.zut.zutclass.R
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONObject

private data class ZutWidgetSnapshot(
    val weekLabel: String,
    val campus: String,
    val headline: String,
    val detail: String,
    val items: List<String>,
    val kwh: String,
    val elecSub: String,
    val elecLow: Boolean,
    val catMessage: String,
    val catPets: Int,
    val countdown: String,
)

private fun readSnapshot(context: Context): ZutWidgetSnapshot {
    val prefs = HomeWidgetPlugin.getData(context)
    val raw = prefs.getString("zut_snapshot", null)
    if (raw.isNullOrBlank()) {
        return ZutWidgetSnapshot(
            weekLabel = "中工课表",
            campus = "龙湖校区",
            headline = "打开中工课表同步课程",
            detail = "支持中工融合门户一键导入",
            items = listOf("点击打开应用查看今日课程"),
            kwh = "--",
            elecSub = "点击刷新宿舍电量",
            elecLow = false,
            catMessage = "早八不迟到，龙湖的风为你让路！",
            catPets = 0,
            countdown = "中原工学院 2026-2027",
        )
    }
    return try {
        val json = JSONObject(raw)
        val arr = json.optJSONArray("items")
        val items = mutableListOf<String>()
        if (arr != null) {
            for (i in 0 until arr.length()) {
                val text = arr.optString(i, "")
                if (text.isNotEmpty()) items.add(text)
            }
        }
        ZutWidgetSnapshot(
            weekLabel = json.optString("weekLabel", "中工课表"),
            campus = json.optString("campus", "龙湖校区"),
            headline = json.optString("headline", "今日暂无课程"),
            detail = json.optString("detail", ""),
            items = items,
            kwh = json.optString("kwh", "--"),
            elecSub = json.optString("elecSub", ""),
            elecLow = json.optBoolean("elecLow", false),
            catMessage = json.optString("catMessage", "今天也要加油呀~"),
            catPets = json.optInt("catPets", 0),
            countdown = json.optString("countdown", ""),
        )
    } catch (_: Throwable) {
        ZutWidgetSnapshot(
            weekLabel = "中工课表",
            campus = "龙湖校区",
            headline = "点击刷新课表",
            detail = "",
            items = emptyList(),
            kwh = "--",
            elecSub = "",
            elecLow = false,
            catMessage = "点击打开应用",
            catPets = 0,
            countdown = "",
        )
    }
}

private fun openAppIntent(
    context: Context,
    requestCode: Int,
    route: String,
): PendingIntent {
    val intent = Intent(context, MainActivity::class.java).apply {
        action = "cn.edu.zut.zutclass.OPEN_$route"
        putExtra("zut_route", route)
        flags = Intent.FLAG_ACTIVITY_NEW_TASK or
            Intent.FLAG_ACTIVITY_SINGLE_TOP or
            Intent.FLAG_ACTIVITY_CLEAR_TOP
    }
    return PendingIntent.getActivity(
        context,
        requestCode,
        intent,
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )
}

class TodayScheduleWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val snap = readSnapshot(context)
        val lines = if (snap.items.isEmpty()) {
            "今天没有安排课程，好好休息或去图书馆自习吧~"
        } else {
            snap.items.joinToString("\n")
        }
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_today)
            views.setTextViewText(R.id.tv_week, "${snap.weekLabel} · ${snap.campus}")
            views.setTextViewText(R.id.tv_headline, snap.headline)
            views.setTextViewText(R.id.tv_list, lines)
            views.setOnClickPendingIntent(R.id.widget_root, openAppIntent(context, 101, "week"))
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

class NextClassWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val snap = readSnapshot(context)
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_next)
            views.setTextViewText(R.id.tv_week, snap.weekLabel)
            views.setTextViewText(R.id.tv_headline, snap.headline)
            views.setTextViewText(R.id.tv_detail, snap.detail)
            views.setOnClickPendingIntent(R.id.widget_root, openAppIntent(context, 102, "week"))
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

class ElectricityWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val snap = readSnapshot(context)
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_electricity)
            views.setTextViewText(R.id.tv_kwh, snap.kwh)
            if (snap.elecLow) {
                views.setTextColor(
                    R.id.tv_kwh,
                    ContextCompat.getColor(context, R.color.widget_warn),
                )
            }
            views.setTextViewText(R.id.tv_elec_sub, snap.elecSub)
            views.setOnClickPendingIntent(R.id.widget_root, openAppIntent(context, 103, "electricity"))
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

class CombinedWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val snap = readSnapshot(context)
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_combined)
            views.setTextViewText(R.id.tv_week, snap.weekLabel)
            views.setTextViewText(R.id.tv_headline, snap.headline)
            views.setTextViewText(R.id.tv_detail, snap.detail)
            views.setTextViewText(R.id.tv_kwh, snap.kwh)
            if (snap.elecLow) {
                views.setTextColor(
                    R.id.tv_kwh,
                    ContextCompat.getColor(context, R.color.widget_warn),
                )
            }
            views.setTextViewText(R.id.tv_elec_sub, snap.elecSub)
            views.setOnClickPendingIntent(R.id.widget_root, openAppIntent(context, 104, "week"))
            views.setOnClickPendingIntent(R.id.widget_left_schedule, openAppIntent(context, 106, "week"))
            views.setOnClickPendingIntent(R.id.widget_right_elec, openAppIntent(context, 107, "electricity"))
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

class CampusCatWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        val snap = readSnapshot(context)
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_cat)
            views.setTextViewText(R.id.tv_countdown, snap.countdown)
            views.setTextViewText(R.id.tv_cat_msg, snap.catMessage)
            views.setTextViewText(R.id.tv_cat_pets, "🐱 龙湖小橘猫 · 摸摸 ${snap.catPets} 次")
            views.setOnClickPendingIntent(R.id.widget_root, openAppIntent(context, 105, "today"))
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
