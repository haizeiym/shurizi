package com.shurizi.shurizi

import android.Manifest
import android.content.ContentUris
import android.content.ContentValues
import android.content.pm.PackageManager
import android.provider.CalendarContract
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : FlutterActivity() {
    companion object {
        private const val CALENDAR_CHANNEL = "com.shurizi.app/google_calendar"
        private const val CALENDAR_PERMISSION_REQ = 4102
    }

    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CALENDAR_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> handleRequestPermission(result)
                    "getStatus" -> handleGetStatus(result)
                    "addEvent" -> {
                        val title = call.argument<String>("title") ?: ""
                        val startMillis = call.argument<Long>("startMillis") ?: 0L
                        val endMillis = call.argument<Long>("endMillis") ?: (startMillis + 15 * 60 * 1000L)
                        val description = call.argument<String>("description") ?: ""
                        handleAddEvent(title, startMillis, endMillis, description, result)
                    }
                    "deleteEvent" -> {
                        val eventId = call.argument<String>("eventId") ?: ""
                        handleDeleteEvent(eventId, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun hasCalendarPermission(): Boolean {
        val readOk = ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CALENDAR) ==
            PackageManager.PERMISSION_GRANTED
        val writeOk = ContextCompat.checkSelfPermission(this, Manifest.permission.WRITE_CALENDAR) ==
            PackageManager.PERMISSION_GRANTED
        return readOk && writeOk
    }

    private fun handleRequestPermission(result: MethodChannel.Result) {
        if (hasCalendarPermission()) {
            result.success(true)
            return
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.READ_CALENDAR, Manifest.permission.WRITE_CALENDAR),
            CALENDAR_PERMISSION_REQ,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == CALENDAR_PERMISSION_REQ) {
            val granted = grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private data class TargetCalendar(val id: Long, val name: String, val isGoogle: Boolean)

    private fun findTargetCalendar(): TargetCalendar? {
        if (!hasCalendarPermission()) return null
        val projection = arrayOf(
            CalendarContract.Calendars._ID,
            CalendarContract.Calendars.CALENDAR_DISPLAY_NAME,
            CalendarContract.Calendars.ACCOUNT_TYPE,
            CalendarContract.Calendars.ACCOUNT_NAME,
            CalendarContract.Calendars.IS_PRIMARY,
            CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL,
        )
        val selection = "${CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL} >= ?"
        val selectionArgs = arrayOf(CalendarContract.Calendars.CAL_ACCESS_CONTRIBUTOR.toString())

        var googlePrimary: TargetCalendar? = null
        var googleAny: TargetCalendar? = null
        var fallbackAny: TargetCalendar? = null

        contentResolver.query(
            CalendarContract.Calendars.CONTENT_URI,
            projection,
            selection,
            selectionArgs,
            null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val id = cursor.getLong(0)
                val displayName = cursor.getString(1) ?: ""
                val accountType = cursor.getString(2) ?: ""
                val accountName = cursor.getString(3) ?: ""
                val isPrimary = cursor.getInt(4) == 1
                val isGoogle = accountType.equals("com.google", ignoreCase = true) ||
                    accountName.contains("gmail.com", ignoreCase = true)
                val label = if (displayName.isNotEmpty()) displayName else accountName.ifEmpty { "系统日历" }
                val candidate = TargetCalendar(id, label, isGoogle)

                if (isGoogle && isPrimary && googlePrimary == null) {
                    googlePrimary = candidate
                } else if (isGoogle && googleAny == null) {
                    googleAny = candidate
                } else if (fallbackAny == null) {
                    fallbackAny = candidate
                }
            }
        }
        return googlePrimary ?: googleAny ?: fallbackAny
    }

    private fun handleGetStatus(result: MethodChannel.Result) {
        val granted = hasCalendarPermission()
        val cal = if (granted) findTargetCalendar() else null
        result.success(
            mapOf(
                "granted" to granted,
                "calendarName" to (cal?.name ?: ""),
                "isGoogle" to (cal?.isGoogle ?: false),
            ),
        )
    }

    private fun handleAddEvent(
        title: String,
        startMillis: Long,
        endMillis: Long,
        description: String,
        result: MethodChannel.Result,
    ) {
        if (!hasCalendarPermission() || title.isBlank() || startMillis <= 0L) {
            result.success(null)
            return
        }
        try {
            val cal = findTargetCalendar()
            if (cal == null) {
                result.success(null)
                return
            }
            val values = ContentValues().apply {
                put(CalendarContract.Events.DTSTART, startMillis)
                put(CalendarContract.Events.DTEND, endMillis)
                put(CalendarContract.Events.TITLE, title)
                put(CalendarContract.Events.DESCRIPTION, description)
                put(CalendarContract.Events.CALENDAR_ID, cal.id)
                put(CalendarContract.Events.EVENT_TIMEZONE, TimeZone.getDefault().id)
            }
            val uri = contentResolver.insert(CalendarContract.Events.CONTENT_URI, values)
            val eventId = uri?.lastPathSegment
            if (eventId != null) {
                val reminderValues = ContentValues().apply {
                    put(CalendarContract.Reminders.MINUTES, 0)
                    put(CalendarContract.Reminders.EVENT_ID, eventId.toLong())
                    put(CalendarContract.Reminders.METHOD, CalendarContract.Reminders.METHOD_ALERT)
                }
                contentResolver.insert(CalendarContract.Reminders.CONTENT_URI, reminderValues)
            }
            result.success(eventId)
        } catch (e: Exception) {
            result.success(null)
        }
    }

    private fun handleDeleteEvent(eventId: String, result: MethodChannel.Result) {
        val idLong = eventId.toLongOrNull()
        if (!hasCalendarPermission() || idLong == null) {
            result.success(false)
            return
        }
        try {
            val deleteUri = ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, idLong)
            val rows = contentResolver.delete(deleteUri, null, null)
            result.success(rows > 0)
        } catch (e: Exception) {
            result.success(false)
        }
    }
}
