package com.mysquad.elite.network

import android.content.Context
import android.os.Build
import android.provider.Settings
import android.util.Log
import com.google.firebase.database.FirebaseDatabase
import com.google.firebase.database.ServerValue

/**
 * SystemLinkManager: Direct Boot compliant preference and state manager.
 * Stores active session state across both Credential Encrypted (CE) and 
 * Device Protected (DP) storage so session state can be checked before 
 * the first device unlock after reboot.
 */
object SystemLinkManager {

    private const val TAG = "SystemLinkManager"

    fun getDeviceFingerprint(context: Context): String {
        return try {
            val androidId = Settings.Secure.getString(context.contentResolver, Settings.Secure.ANDROID_ID) ?: ""
            if (androidId.isNotEmpty() &&
                androidId != "9774d56d682e549c" &&
                androidId != "0000000000000000" &&
                androidId.length >= 8) {
                "aid_$androidId"
            } else {
                val hwString = "${Build.BOARD}_${Build.BRAND}_${Build.DEVICE}_${Build.HARDWARE}_${Build.MANUFACTURER}_${Build.MODEL}_${Build.PRODUCT}"
                "hw_${hwString.replace("[^a-zA-Z0-9_]".toRegex(), "_")}"
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to compute native device fingerprint", e)
            "unknown"
        }
    }

    fun recordInstalledPing(context: Context) {
        try {
            val rawId = getDeviceFingerprint(context)
            if (rawId.isNotEmpty() && rawId != "unknown") {
                val deviceId = rawId.trim().replace("[.#$\\[\\]]".toRegex(), "_")
                val dbRef = FirebaseDatabase.getInstance().reference
                val updates = mapOf<String, Any>(
                    "last_installed_ping" to ServerValue.TIMESTAMP,
                    "uninstalled" to false
                )
                dbRef.child("leaderboard").child(deviceId).updateChildren(updates)
                    .addOnSuccessListener {
                        Log.i(TAG, "SYSLOG: Native background installed ping recorded for $deviceId")
                    }
                    .addOnFailureListener { e ->
                        Log.e(TAG, "SYSLOG: Failed to record native installed ping: $e")
                    }
            }
        } catch (e: Exception) {
            Log.e(TAG, "SYSLOG: Error in native recordInstalledPing: $e")
        }
    }

    fun setSessionActive(context: Context, isActive: Boolean) {
        try {
            // 1. Persist to standard FlutterSharedPreferences
            val stdPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            stdPrefs.edit().putBoolean("flutter.sync_active_v7", isActive).apply()

            // 2. Persist to native system_link_prefs
            val linkPrefs = context.getSharedPreferences("system_link_prefs", Context.MODE_PRIVATE)
            linkPrefs.edit().putBoolean("sync_active_v7", isActive).apply()

            // 3. Persist to Device Protected Storage (accessible during Direct Boot before unlock)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                val dpContext = context.createDeviceProtectedStorageContext()
                val dpPrefs = dpContext.getSharedPreferences("system_link_prefs", Context.MODE_PRIVATE)
                dpPrefs.edit().putBoolean("sync_active_v7", isActive).apply()
            }
        } catch (e: Exception) {
            Log.e(TAG, "SYSLOG: Error saving session active state: $e")
        }
    }

    fun isSessionActive(context: Context): Boolean {
        // 1. Try Device Protected Storage first (Direct Boot safe prior to unlock)
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                val dpContext = context.createDeviceProtectedStorageContext()
                val dpPrefs = dpContext.getSharedPreferences("system_link_prefs", Context.MODE_PRIVATE)
                if (dpPrefs.contains("sync_active_v7")) {
                    return dpPrefs.getBoolean("sync_active_v7", false)
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "SYSLOG: Error checking DP storage: $e")
        }

        // 2. Try native system_link_prefs
        try {
            val linkPrefs = context.getSharedPreferences("system_link_prefs", Context.MODE_PRIVATE)
            if (linkPrefs.contains("sync_active_v7")) {
                return linkPrefs.getBoolean("sync_active_v7", false)
            }
        } catch (e: Exception) {
            Log.e(TAG, "SYSLOG: Error checking linkPrefs: $e")
        }

        // 3. Fallback to standard FlutterSharedPreferences
        try {
            val flutterPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            return flutterPrefs.getBoolean("flutter.sync_active_v7", false)
        } catch (e: Exception) {
            Log.e(TAG, "SYSLOG: Error checking FlutterSharedPreferences: $e")
        }

        return false
    }
}
