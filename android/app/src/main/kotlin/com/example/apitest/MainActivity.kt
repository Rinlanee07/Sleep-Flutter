package com.example.apitest

import android.Manifest
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.example.apitest.sleep.SleepBroadcastReceiver
import com.google.android.gms.location.ActivityRecognition
import com.google.android.gms.location.SleepSegmentRequest
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val METHOD_CHANNEL = "sleep_api/methods"
        private const val EVENT_CHANNEL = "sleep_api/events"
        private const val REQ_ACTIVITY_RECOGNITION = 1001
        @Volatile
        var eventSink: EventChannel.EventSink? = null
    }

    private fun pendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, SleepBroadcastReceiver::class.java)
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(context, 0, intent, flags)
    }

    private fun hasActivityRecognitionPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.ACTIVITY_RECOGNITION
        ) == PackageManager.PERMISSION_GRANTED
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
                when (call.method) {
                    "checkPermission" -> {
                        result.success(hasActivityRecognitionPermission())
                    }
                    "requestPermission" -> {
                        if (hasActivityRecognitionPermission()) {
                            result.success(true)
                        } else {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.ACTIVITY_RECOGNITION),
                                    REQ_ACTIVITY_RECOGNITION
                                )
                                result.success(null)
                            } else {
                                result.success(true)
                            }
                        }
                    }
                    "startSleepTracking" -> {
                        val client = ActivityRecognition.getClient(this)
                        client.requestSleepSegmentUpdates(
                            pendingIntent(this),
                            SleepSegmentRequest.getDefaultSleepSegmentRequest()
                        ).addOnSuccessListener { result.success(true) }
                            .addOnFailureListener { e -> result.error("START_FAIL", e.message, null) }
                    }
                    "stopSleepTracking" -> {
                        val client = ActivityRecognition.getClient(this)
                        client.removeSleepSegmentUpdates(pendingIntent(this))
                            .addOnSuccessListener { result.success(true) }
                            .addOnFailureListener { e -> result.error("STOP_FAIL", e.message, null) }
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })
    }
}
