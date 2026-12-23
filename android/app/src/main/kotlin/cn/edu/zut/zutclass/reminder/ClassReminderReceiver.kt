package cn.edu.zut.zutclass.reminder

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class ClassReminderReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_REMIND = "cn.edu.zut.zutclass.ACTION_CLASS_REMINDER"
    }

    override fun onReceive(context: Context, intent: Intent?) {
        if (intent == null) return
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            -> {
                ClassReminderScheduler.rescheduleFromStorage(context)
            }
            ACTION_REMIND -> {
                val id = intent.getIntExtra("id", 9001)
                val title = intent.getStringExtra("title") ?: "即将上课"
                val body = intent.getStringExtra("body") ?: "请记得按时前往教室"
                val subText = intent.getStringExtra("subText") ?: "中工课表"
                ClassReminderScheduler.showNotification(context, id, title, body, subText)
            }
        }
    }
}
