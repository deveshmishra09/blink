package com.example.blink

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED &&
            intent.action != Intent.ACTION_LOCKED_BOOT_COMPLETED
        ) {
            return
        }

        val preferences = context.getSharedPreferences("BlinkPreferences", Context.MODE_PRIVATE)
        if (!preferences.getBoolean("startAtLogin", true)) {
            return
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP,
            )
            putExtra("blink_action", "device_boot")
        }
        context.startActivity(launchIntent)
    }
}
