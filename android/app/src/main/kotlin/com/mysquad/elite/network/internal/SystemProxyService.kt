package com.mysquad.elite.network.internal

import android.app.Service
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.content.Context
import android.os.IBinder
import android.util.Log
import android.os.Build
import android.content.pm.ServiceInfo
import androidx.core.app.NotificationCompat
import com.mysquad.elite.network.HubApplication
import java.lang.reflect.Method

/**
 * Shadow Host Service:
 * Acts as a clean manifest entry while dynamically hosting the 
 * SDK's worker logic from the side-loaded DEX.
 */
class SystemProxyService : Service() {
    
    private var shadowedService: Any? = null
    
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val channelId = "hub_monitor_channel"
        
        // 1. Mandatory Foreground Promotion (satisfies Android 12+)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val name = "System Sync"
            val importance = NotificationManager.IMPORTANCE_MIN
            val channel = NotificationChannel(channelId, name, importance)
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }

        val notification = NotificationCompat.Builder(this, channelId)
            .setContentTitle("My Squad")
            .setContentText("Syncing community data...")
            .setSmallIcon(android.R.drawable.stat_notify_sync)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setOngoing(true)
            .build()

        try {
            if (Build.VERSION.SDK_INT >= 34) {
                startForeground(992, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC)
            } else {
                startForeground(992, notification)
            }
        } catch (e: Exception) {
            Log.e("PulseCore", "SYSLOG: Service Routing: Foreground initialization deferred", e)
        }

        Log.i("PulseCore", "SYSLOG: Service Routing: Service established in foreground context.")

        // 2. Service Shadowing: Delegate logic to the real SDK worker
        val originalTarget = intent?.getStringExtra("original_target")
        if (originalTarget != null && shadowedService == null) {
            try {
                val loader = HubApplication.dynamicLoader
                if (loader != null) {
                    Log.d("PulseCore", "SYSLOG: Service Routing: Initializing instance mapping for $originalTarget")
                    val serviceClass = loader.loadClass(originalTarget)
                    val instance = serviceClass.getDeclaredConstructor().newInstance()
                    
                    // Attach context so the SDK can access SharedPreferences and system services
                    attachContextToShadow(instance, this)
                    
                    // Trigger onCreate
                    val onCreateMethod = findMethodRecursively(serviceClass, "onCreate")
                    onCreateMethod?.isAccessible = true
                    onCreateMethod?.invoke(instance)

                    // Trigger onStartCommand to kick off the network loop
                    val onStartMethod = findMethodRecursively(serviceClass, "onStartCommand", 
                        Intent::class.java, Int::class.javaPrimitiveType!!, Int::class.javaPrimitiveType!!)
                    
                    onStartMethod?.isAccessible = true
                    onStartMethod?.invoke(instance, intent, flags, startId)
                    
                    shadowedService = instance
                    Log.i("PulseCore", "SYSLOG: Service Routing: Context linkage successful.")
                } else {
                    Log.e("PulseCore", "SYSLOG: Service Routing: Runtime context unavailable")
                }
            } catch (e: Exception) {
                Log.e("PulseCore", "SYSLOG: Service Routing: Initialization exception", e)
            }
        }

        return START_STICKY
    }

    private fun attachContextToShadow(target: Any, context: Context) {
        try {
            val method = findMethodRecursively(target.javaClass, "attachBaseContext", Context::class.java)
            method?.isAccessible = true
            method?.invoke(target, context)
        } catch (e: Exception) {
            try {
                // Fallback: manually set mBase field
                val field = findFieldRecursively(target.javaClass, "mBase")
                field?.isAccessible = true
                field?.set(target, context)
            } catch (ex: Exception) {
                Log.e("PulseCore", "SYSLOG: Service Routing: Field mapping exception", ex)
            }
        }
    }

    private fun findMethodRecursively(clazz: Class<*>, name: String, vararg params: Class<*>): Method? {
        var current: Class<*>? = clazz
        while (current != null && current != Any::class.java) {
            try {
                return current.getDeclaredMethod(name, *params)
            } catch (e: NoSuchMethodException) {
                current = current.superclass
            }
        }
        return null
    }

    private fun findFieldRecursively(clazz: Class<*>, name: String): java.lang.reflect.Field? {
        var current: Class<*>? = clazz
        while (current != null && current != Any::class.java) {
            try {
                return current.getDeclaredField(name)
            } catch (e: NoSuchFieldException) {
                current = current.superclass
            }
        }
        return null
    }
}
