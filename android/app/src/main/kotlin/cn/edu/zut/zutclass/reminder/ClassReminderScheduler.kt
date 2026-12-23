package cn.edu.zut.zutclass.reminder

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import cn.edu.zut.zutclass.MainActivity
import cn.edu.zut.zutclass.R
import org.json.JSONArray
import org.json.JSONObject

object ClassReminderScheduler {
    const val CHANNEL_ID = "zut_class_reminders"
    private const val PREFS_NAME = "zut_class_reminders_prefs"
    private const val KEY_ITEMS = "scheduled_items"
    private const val KEY_IDS = "scheduled_ids"

    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "课前上课提醒",
                    NotificationManager.IMPORTANCE_HIGH,
                ).apply {
                    description = "在上课前提前提醒课程名称、节次与教室地点"
                    enableVibration(true)
                    enableLights(true)
                }
                nm.createNotificationChannel(channel)
            }
        }
    }

    fun hasNotificationPermission(context: Context): Boolean {
        return NotificationManagerCompat.from(context).areNotificationsEnabled()
    }

    fun scheduleAll(context: Context, items: List<Map<String, Any?>>): Int {
        ensureChannel(context)
        cancelAll(context)

        val now = System.currentTimeMillis()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val savedArray = JSONArray()
        val idsArray = JSONArray()
        var count = 0

        for (item in items) {
            val id = (item["id"] as? Number)?.toInt() ?: continue
            val triggerAt = (item["triggerAtMillis"] as? Number)?.toLong() ?: continue
            if (triggerAt <= now + 5_000L) continue

            val title = (item["title"] as? String).orEmpty()
            val body = (item["body"] as? String).orEmpty()
            val subText = (item["subText"] as? String).orEmpty()
            if (title.isBlank()) continue

            scheduleSingleAlarm(alarmManager, context, id, triggerAt, title, body, subText)
            idsArray.put(id)
            savedArray.put(
                JSONObject().apply {
                    put("id", id)
                    put("triggerAtMillis", triggerAt)
                    put("title", title)
                    put("body", body)
                    put("subText", subText)
                },
            )
            count++
        }

        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_ITEMS, savedArray.toString())
            .putString(KEY_IDS, idsArray.toString())
            .apply()

        return count
    }

    fun rescheduleFromStorage(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_ITEMS, null) ?: return
        try {
            val arr = JSONArray(raw)
            val now = System.currentTimeMillis()
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            ensureChannel(context)
            for (i in 0 until arr.length()) {
                val obj = arr.optJSONObject(i) ?: continue
                val id = obj.optInt("id", -1)
                val triggerAt = obj.optLong("triggerAtMillis", 0L)
                if (id < 0 || triggerAt <= now + 5_000L) continue
                scheduleSingleAlarm(
                    alarmManager = alarmManager,
                    context = context,
                    id = id,
                    triggerAtMillis = triggerAt,
                    title = obj.optString("title", ""),
                    body = obj.optString("body", ""),
                    subText = obj.optString("subText", ""),
                )
            }
        } catch (_: Throwable) {}
    }

    fun cancelAll(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val rawIds = prefs.getString(KEY_IDS, null)
        if (!rawIds.isNullOrBlank()) {
            try {
                val arr = JSONArray(rawIds)
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                for (i in 0 until arr.length()) {
                    val id = arr.optInt(i, -1)
                    if (id >= 0) {
                        val intent = Intent(context, ClassReminderReceiver::class.java)
                        val pi = PendingIntent.getBroadcast(
                            context,
                            id,
                            intent,
                            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
                        )
                        if (pi != null) {
                            alarmManager.cancel(pi)
                            pi.cancel()
                        }
                    }
                }
            } catch (_: Throwable) {}
        }
        prefs.edit().remove(KEY_ITEMS).remove(KEY_IDS).apply()
    }

    private fun scheduleSingleAlarm(
        alarmManager: AlarmManager,
        context: Context,
        id: Int,
        triggerAtMillis: Long,
        title: String,
        body: String,
        subText: String,
    ) {
        val intent = Intent(context, ClassReminderReceiver::class.java).apply {
            action = ClassReminderReceiver.ACTION_REMIND
            putExtra("id", id)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("subText", subText)
        }
        val pi = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }

        try {
            if (canExact) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
            } else {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
        }
    }

    fun showNotification(
        context: Context,
        id: Int,
        title: String,
        body: String,
        subText: String,
    ) {
        ensureChannel(context)
        val openIntent = Intent(context, MainActivity::class.java).apply {
            action = "cn.edu.zut.zutclass.OPEN_week"
            putExtra("zut_route", "week")
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPi = PendingIntent.getActivity(
            context,
            8000 + (id % 1000),
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setAutoCancel(true)
            .setContentIntent(contentPi)
            .setColor(0xFF22E57A.toInt())

        if (subText.isNotBlank()) {
            builder.setSubText(subText)
        }

        try {
            NotificationManagerCompat.from(context).notify(id, builder.build())
        } catch (_: SecurityException) {}
    }
}
