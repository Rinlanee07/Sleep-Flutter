package com.example.apitest.sleep

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.example.apitest.MainActivity
import com.google.android.gms.location.SleepClassifyEvent
import com.google.android.gms.location.SleepSegmentEvent

class SleepBroadcastReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Try segment events first
        val segmentEvents = SleepSegmentEvent.extractEvents(intent)
        if (!segmentEvents.isNullOrEmpty()) {
            for (e in segmentEvents) {
                val map = mapOf(
                    "type" to "segment",
                    "startMillis" to e.startTimeMillis,
                    "endMillis" to e.endTimeMillis,
                    "status" to e.status
                )
                MainActivity.eventSink?.success(map)
            }
            return
        }

        // Then classification events (finer-grained sleep confidence)
        val classifyEvents = SleepClassifyEvent.extractEvents(intent)
        if (!classifyEvents.isNullOrEmpty()) {
            for (e in classifyEvents) {
                val map = mapOf(
                    "type" to "classify",
                    "timestampMillis" to e.timestampMillis,
                    "confidence" to e.confidence,
                    "motion" to e.motion,
                    "light" to e.light
                )
                MainActivity.eventSink?.success(map)
            }
        }
    }
}


