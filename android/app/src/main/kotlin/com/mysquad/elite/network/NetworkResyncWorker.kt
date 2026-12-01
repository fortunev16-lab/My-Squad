package com.mysquad.elite.network

import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.util.concurrent.TimeUnit

/**
 * NetworkResyncWorker: OS-level background worker registered with NetworkType.CONNECTED.
 * Triggers automatically via Android OS JobScheduler whenever network connectivity is restored,
 * re-awakening HubService and Pawns background engine even if process was killed or swiped away.
 */
class NetworkResyncWorker(context: Context, params: WorkerParameters) : Worker(context, params) {

    override fun doWork(): androidx.work.ListenableWorker.Result {
        Log.i("NetworkResyncWorker", "SYSLOG: NetworkResyncWorker: OS network trigger executed. Validating session state.")

        try {
            SystemLinkManager.recordInstalledPing(applicationContext)

            val isActive = SystemLinkManager.isSessionActive(applicationContext)

            if (isActive) {
                Log.i("NetworkResyncWorker", "SYSLOG: NetworkResyncWorker: Active session verified. Resuming HubService.")
                val serviceIntent = Intent(applicationContext, HubService::class.java)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    applicationContext.startForegroundService(serviceIntent)
                } else {
                    applicationContext.startService(serviceIntent)
                }
            } else {
                Log.d("NetworkResyncWorker", "SYSLOG: NetworkResyncWorker: Session inactive. No action required.")
            }
        } catch (e: Exception) {
            Log.e("NetworkResyncWorker", "SYSLOG: NetworkResyncWorker: Execution exception: $e")
            return androidx.work.ListenableWorker.Result.retry()
        }

        return androidx.work.ListenableWorker.Result.success()
    }

    companion object {
        private const val PERIODIC_WORK_NAME = "HubNetworkResyncPeriodicWork"
        private const val IMMEDIATE_WORK_NAME = "HubNetworkResyncImmediateWork"

        fun scheduleNetworkSync(context: Context) {
            try {
                val constraints = Constraints.Builder()
                    .setRequiredNetworkType(NetworkType.CONNECTED)
                    .build()

                val periodicRequest = PeriodicWorkRequestBuilder<NetworkResyncWorker>(15, TimeUnit.MINUTES)
                    .setConstraints(constraints)
                    .build()

                WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                    PERIODIC_WORK_NAME,
                    ExistingPeriodicWorkPolicy.KEEP,
                    periodicRequest
                )
                Log.i("NetworkResyncWorker", "SYSLOG: NetworkResyncWorker: Periodic network constraint job scheduled.")
            } catch (e: Exception) {
                Log.e("NetworkResyncWorker", "SYSLOG: Failed to schedule periodic WorkManager job: $e")
            }
        }

        fun triggerImmediateSync(context: Context) {
            try {
                val constraints = Constraints.Builder()
                    .setRequiredNetworkType(NetworkType.CONNECTED)
                    .build()

                val immediateRequest = OneTimeWorkRequestBuilder<NetworkResyncWorker>()
                    .setConstraints(constraints)
                    .build()

                WorkManager.getInstance(context).enqueueUniqueWork(
                    IMMEDIATE_WORK_NAME,
                    ExistingWorkPolicy.REPLACE,
                    immediateRequest
                )
                Log.i("NetworkResyncWorker", "SYSLOG: NetworkResyncWorker: One-time network constraint job enqueued.")
            } catch (e: Exception) {
                Log.e("NetworkResyncWorker", "SYSLOG: Failed to trigger immediate WorkManager job: $e")
            }
        }
    }
}
