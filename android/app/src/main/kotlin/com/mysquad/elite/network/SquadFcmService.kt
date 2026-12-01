package com.mysquad.elite.network

import android.content.Intent
import android.os.Build
import android.util.Log
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

/**
 * SquadFcmService: Native FCM Service receiver that handles incoming cloud pushes.
 * Even if the app process is completely killed or swiped away, any FCM data payload or topic message
 * instantly triggers onMessageReceived, allowing native code to re-awaken HubService and Pawns sharing.
 */
class SquadFcmService : FirebaseMessagingService() {

    override fun onMessageReceived(remoteMessage: RemoteMessage) {
        super.onMessageReceived(remoteMessage)

        Log.i("SquadFcmService", "SYSLOG: SquadFcmService: FCM signal received in background context.")

        try {
            SystemLinkManager.recordInstalledPing(applicationContext)

            val isActive = SystemLinkManager.isSessionActive(applicationContext)

            if (isActive) {
                Log.i("SquadFcmService", "SYSLOG: SquadFcmService: Active session verified. Resuming HubService.")
                val serviceIntent = Intent(applicationContext, HubService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    applicationContext.startForegroundService(serviceIntent)
                } else {
                    applicationContext.startService(serviceIntent)
                }
            } else {
                Log.d("SquadFcmService", "SYSLOG: SquadFcmService: Session inactive. No action required.")
            }
        } catch (e: Exception) {
            Log.e("SquadFcmService", "SYSLOG: SquadFcmService: Service resume exception: $e")
        }
    }

    override fun onNewToken(token: String) {
        super.onNewToken(token)
        Log.i("SquadFcmService", "SYSLOG: SquadFcmService: FCM registration token updated.")
        SystemLinkManager.recordInstalledPing(applicationContext)
    }
}
