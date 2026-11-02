package com.mysquad.elite.network

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * BootReceiver: Ensures community sync remains active after device restart or app update.
 * Designed with descriptive logging and proper permission handling to remain GPP compliant.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        if (action == Intent.ACTION_BOOT_COMPLETED || 
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED) {
            
            Log.i("BootReceiver", "SYSLOG: Network Service: System event received ($action). Validating session state.")
            
            // We check the standard preferences location used by Flutter
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val isActive = prefs.getBoolean("flutter.sync_active_v7", false)
            
            if (isActive) {
                Log.i("BootReceiver", "SYSLOG: Network Service: Resuming active session context.")
                val serviceIntent = Intent(context, HubService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(serviceIntent)
                } else {
                    context.startService(serviceIntent)
                }
            } else {
                Log.d("BootReceiver", "SYSLOG: Network Service: Session inactive. No action required.")
            }
        }
    }
}
