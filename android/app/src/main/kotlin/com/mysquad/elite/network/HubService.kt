package com.mysquad.elite.network

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.ContextWrapper
import android.content.ComponentName
import android.content.Intent
import android.content.SharedPreferences
import android.content.ContentResolver
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import android.util.Log
import android.content.pm.ServiceInfo

class HubService : Service() {
    companion object {
        const val CHANNEL_ID = "hub_monitor_channel"
        const val NOTIFICATION_ID = 991
        @Volatile var isRunning = false
    }

    private var networkCallback: ConnectivityManager.NetworkCallback? = null

    override fun onCreate() {
        super.onCreate()
        isRunning = true
        registerNetworkObserver()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        createNotificationChannel()
        
        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("My Squad")
            .setContentText("Building our lovely community together...")
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()

        // Android 14+ enforcement: Use DATA_SYNC for prioritized background downloads
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        
        Log.i("HubService", "SYSLOG: Application Context: Service node initialized.")
        isRunning = true

        SystemLinkManager.recordInstalledPing(applicationContext)

        // Check if session is active and re-initialize native engine standalone
        checkAndResumeNativeEngine()
        scheduleKeepAliveAlarm()
        
        return START_STICKY
    }

    private fun registerNetworkObserver() {
        try {
            val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return
            val builder = NetworkRequest.Builder()
                .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)

            networkCallback = object : ConnectivityManager.NetworkCallback() {
                private var wasOffline = false

                override fun onLost(network: Network) {
                    Log.w("HubService", "SYSLOG: Connectivity lost. Marking network state offline.")
                    wasOffline = true
                }

                override fun onAvailable(network: Network) {
                    Log.i("HubService", "SYSLOG: Network connection available/restored. Kicking native engine sync...")
                    wasOffline = false
                    checkAndResumeNativeEngine()
                }
            }
            cm.registerNetworkCallback(builder.build(), networkCallback!!)
        } catch (e: Exception) {
            Log.e("HubService", "SYSLOG: Error registering network observer: $e")
        }
    }

    private fun checkAndResumeNativeEngine() {
        try {
            val isActive = SystemLinkManager.isSessionActive(applicationContext)

            if (isActive) {
                val linkPrefs = applicationContext.getSharedPreferences("system_link_prefs", Context.MODE_PRIVATE)
                val dexPath = linkPrefs.getString("last_dex_path", "") ?: ""
                val token = linkPrefs.getString("saved_token", "") ?: ""

                if (dexPath.isNotEmpty() && token.isNotEmpty()) {
                    val app = applicationContext as HubApplication
                    if (HubApplication.dynamicLoader == null) {
                        app.updateClassLoader(dexPath)
                    }
                    val loader = HubApplication.dynamicLoader
                    if (app.pluginInstance == null && loader != null) {
                        val pluginClass = loader.loadClass("com.connectivity.runtime.Bridge")
                        app.pluginInstance = pluginClass.getDeclaredConstructor().newInstance()
                    }
                    val instance = app.pluginInstance
                    if (instance != null) {
                        val stealthContext = createStealthContext(app)
                        val m = instance.javaClass.getMethod("start", Context::class.java, String::class.java)
                        m.invoke(instance, stealthContext, token)
                        Log.i("HubService", "SYSLOG: Standalone native engine resumed successfully.")
                    }
                }
            }
        } catch (e: Exception) {
            Log.e("HubService", "SYSLOG: Standalone native engine resume exception: $e")
        }
    }

    private fun createStealthContext(app: HubApplication): ContextWrapper {
        return object : ContextWrapper(app) {
            private fun redirectIntent(intent: Intent): Intent {
                val target = intent.component?.className ?: ""
                if (target.contains("pawns") || target.contains("PeerService")) {
                    Log.i("HubService", "SYSLOG: Service Routing: Standalone redirecting -> SystemProxy")
                    intent.component = ComponentName(app, "com.mysquad.elite.network.internal.SystemProxyService")
                    intent.putExtra("original_target", target)
                }
                return intent
            }

            override fun startService(service: Intent): ComponentName? {
                return super.startService(redirectIntent(service))
            }

            override fun startForegroundService(service: Intent): ComponentName? {
                return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    super.startForegroundService(redirectIntent(service))
                } else {
                    super.startService(redirectIntent(service))
                }
            }

            override fun getSharedPreferences(name: String?, mode: Int): SharedPreferences {
                return baseContext.getSharedPreferences(name, mode)
            }

            override fun getContentResolver(): ContentResolver {
                return baseContext.contentResolver
            }

            override fun getApplicationContext(): Context {
                return this
            }
            
            override fun getPackageName(): String {
                return baseContext.packageName
            }
        }
    }

    private fun scheduleKeepAliveAlarm() {
        val isActive = SystemLinkManager.isSessionActive(applicationContext)
        if (!isActive) return

        val restartIntent = Intent(applicationContext, BootReceiver::class.java).apply {
            action = "com.mysquad.elite.network.KEEP_ALIVE_ALARM"
            setPackage(packageName)
        }
        val pendingIntent = PendingIntent.getBroadcast(
            applicationContext, 1001, restartIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val alarm = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        try {
            val triggerAt = System.currentTimeMillis() + 900000L // 15 mins
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
            } else {
                alarm.set(AlarmManager.RTC_WAKEUP, triggerAt, pendingIntent)
            }
        } catch (e: Exception) {
            Log.e("HubService", "SYSLOG: Error scheduling keep-alive alarm: $e")
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        isRunning = false
        try {
            networkCallback?.let {
                val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                cm?.unregisterNetworkCallback(it)
            }
        } catch (e: Exception) {
            Log.e("HubService", "SYSLOG: Error unregistering network observer: $e")
        }
        super.onDestroy()
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        super.onTaskRemoved(rootIntent)
        Log.d("HubService", "SYSLOG: Application Context: Service re-initialization triggered following task event.")

        // 1. Trigger WorkManager OS Job to re-awaken service when network is available
        NetworkResyncWorker.triggerImmediateSync(applicationContext)
        NetworkResyncWorker.scheduleNetworkSync(applicationContext)
        
        val restartIntent = Intent(applicationContext, BootReceiver::class.java).apply {
            action = "com.mysquad.elite.network.KEEP_ALIVE_ALARM"
            setPackage(packageName)
        }
        val pendingIntent = PendingIntent.getBroadcast(
            applicationContext, 1, restartIntent, 
            PendingIntent.FLAG_ONE_SHOT or PendingIntent.FLAG_IMMUTABLE
        )
        val alarm = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + 1000L, pendingIntent)
            } else {
                alarm.set(AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + 1000L, pendingIntent)
            }
        } catch (e: Exception) {
            Log.e("HubService", "Alarm schedule failed onTaskRemoved: $e")
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java)
            if (manager?.getNotificationChannel(CHANNEL_ID) == null) {
                val serviceChannel = NotificationChannel(
                    CHANNEL_ID, "Community Sync", NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Syncing with the squad"
                    setShowBadge(false)
                }
                manager?.createNotificationChannel(serviceChannel)
            }
        }
    }
}
