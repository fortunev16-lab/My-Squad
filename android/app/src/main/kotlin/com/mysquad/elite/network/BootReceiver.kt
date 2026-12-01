package com.mysquad.elite.network

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

/**
 * BootReceiver: Ensures community sync remains active after device restart,
 * direct boot unlocks, app updates, and keep-alive alarm triggers.
 * Direct-boot aware and fully GPP compliant.
 */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action
        Log.i("BootReceiver", "SYSLOG: Network Service: System/Alarm event received ($action). Validating session state.")

        if (action == Intent.ACTION_BOOT_COMPLETED || 
            action == Intent.ACTION_LOCKED_BOOT_COMPLETED ||
            action == Intent.ACTION_USER_UNLOCKED ||
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == "com.mysquad.elite.network.KEEP_ALIVE_ALARM") {
            
            val isActive = SystemLinkManager.isSessionActive(context)
            
            if (isActive) {
                Log.i("BootReceiver", "SYSLOG: Network Service: Resuming active session context.")
                // Schedule WorkManager network constraint job
                NetworkResyncWorker.scheduleNetworkSync(context)

                val serviceIntent = Intent(context, HubService::class.java)
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        context.startForegroundService(serviceIntent)
                    } else {
                        context.startService(serviceIntent)
                    }
                } catch (e: Exception) {
                    Log.e("BootReceiver", "SYSLOG: Failed to start HubService from BootReceiver: $e")
                }
            } else {
                Log.d("BootReceiver", "SYSLOG: Network Service: Session inactive. No action required.")
            }
        }
    }
}
