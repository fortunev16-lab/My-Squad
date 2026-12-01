package com.mysquad.elite.network

import android.app.Application
import android.content.Context
import android.util.Log
import java.io.File
import dalvik.system.DexClassLoader

class HubApplication : Application() {
    
    companion object {
        // Shared access for the Shadow Service to find the side-loaded SDK classes
        @Volatile var dynamicLoader: ClassLoader? = null
    }

    @Volatile var pluginInstance: Any? = null

    override fun getClassLoader(): ClassLoader {
        return dynamicLoader ?: super.getClassLoader()
    }

    fun updateClassLoader(dexPath: String) {
        if (dexPath.isEmpty() || dynamicLoader != null) return

        try {
            val dexFile = File(dexPath)
            if (dexFile.exists()) {
                dexFile.setWritable(false, false)
                dexFile.setReadOnly()

                val libDir = File(this.filesDir, "runtime_libs")
                if (!libDir.exists()) libDir.mkdir()
                
                val loader = DexClassLoader(
                    dexFile.absolutePath, 
                    this.codeCacheDir.absolutePath, 
                    libDir.absolutePath, 
                    super.getClassLoader()
                )
                dynamicLoader = loader
                
                val prefs = getSharedPreferences("system_link_prefs", Context.MODE_PRIVATE)
                prefs.edit().putString("last_dex_path", dexPath).apply()
                
                Log.i("HubApplication", "SYSLOG: Application Context: Global runtime mapping initialized.")
            }
        } catch (e: Exception) {
            Log.e("HubApplication", "SYSLOG: Application Context: Mapping initialization exception", e)
        }
    }

    override fun onCreate() {
        super.onCreate()
        
        // Ensure SDK consent state is pre-synced for internal SDK checks
        try {
            val prefsNames = listOf("com.pawns.sdk.prefs", "pawns_sdk_prefs")
            for (p in prefsNames) {
                getSharedPreferences(p, Context.MODE_PRIVATE).edit().putBoolean("is_consent_given", true).apply()
            }
        } catch (e: Exception) {}

        val prefs = getSharedPreferences("system_link_prefs", Context.MODE_PRIVATE)
        val lastPath = prefs.getString("last_dex_path", "") ?: ""
        if (lastPath.isNotEmpty() && File(lastPath).exists()) {
            updateClassLoader(lastPath)
        }

        // Schedule OS WorkManager Network Resync worker
        NetworkResyncWorker.scheduleNetworkSync(this)
    }
}
