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
                        val startMillis = call.argument<Number>("startMillis")?.toLong() ?: 0L
                        val endMillis = call.argument<Number>("endMillis")?.toLong()
                            ?: (startMillis + 15 * 60 * 1000L)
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
            CalendarContract.Calendars.VISIBLE,
        )
        val selection =
            "${CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL} >= ? AND ${CalendarContract.Calendars.DELETED} != 1"
        val selectionArgs = arrayOf(CalendarContract.Calendars.CAL_ACCESS_CONTRIBUTOR.toString())

        var googlePrimary: TargetCalendar? = null
        var googleVisible: TargetCalendar? = null
        var googleAny: TargetCalendar? = null
        var fallbackVisible: TargetCalendar? = null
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
                val visible = cursor.getInt(6) == 1
                val isGoogle = accountType.equals("com.google", ignoreCase = true) ||
                    accountName.contains("gmail.com", ignoreCase = true)
                val label = if (displayName.isNotEmpty()) displayName else accountName.ifEmpty { "系统日历" }
                val candidate = TargetCalendar(id, label, isGoogle)

                if (isGoogle && isPrimary && googlePrimary == null) {
                    googlePrimary = candidate
                } else if (isGoogle && visible && googleVisible == null) {
                    googleVisible = candidate
                } else if (isGoogle && googleAny == null) {
                    googleAny = candidate
                } else if (visible && fallbackVisible == null) {
                    fallbackVisible = candidate
                } else if (fallbackAny == null) {
                    fallbackAny = candidate
                }
            }
        }
        return googlePrimary ?: googleVisible ?: googleAny ?: fallbackVisible ?: fallbackAny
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
        if (!hasCalendarPermission()) {
            result.success(mapOf("ok" to false, "error" to "未授予日历权限"))
            return
        }
        if (title.isBlank() || startMillis <= 0L) {
            result.success(mapOf("ok" to false, "error" to "待办标题或时间无效"))
            return
        }
        try {
            val cal = findTargetCalendar()
            if (cal == null) {
                result.success(mapOf("ok" to false, "error" to "未找到可写入的 Google 或系统日历账户"))
                return
            }
            val safeEnd = if (endMillis > startMillis) endMillis else startMillis + 15 * 60 * 1000L
            val values = ContentValues().apply {
                put(CalendarContract.Events.DTSTART, startMillis)
                put(CalendarContract.Events.DTEND, safeEnd)
                put(CalendarContract.Events.TITLE, title)
                put(CalendarContract.Events.DESCRIPTION, description)
                put(CalendarContract.Events.CALENDAR_ID, cal.id)
                put(CalendarContract.Events.EVENT_TIMEZONE, TimeZone.getDefault().id)
                put(CalendarContract.Events.STATUS, CalendarContract.Events.STATUS_CONFIRMED)
                put(CalendarContract.Events.HAS_ALARM, 1)
            }
            val uri = contentResolver.insert(CalendarContract.Events.CONTENT_URI, values)
            val eventId = uri?.lastPathSegment
            if (eventId == null) {
                result.success(mapOf("ok" to false, "error" to "日历写入失败"))
                return
            }
            // 附加提醒独立捕获异常，不影响已成功写入的主事件
            try {
                val reminderValues = ContentValues().apply {
                    put(CalendarContract.Reminders.MINUTES, 0)
                    put(CalendarContract.Reminders.EVENT_ID, eventId.toLong())
                    put(CalendarContract.Reminders.METHOD, CalendarContract.Reminders.METHOD_ALERT)
                }
                contentResolver.insert(CalendarContract.Reminders.CONTENT_URI, reminderValues)
            } catch (_: Exception) {
            }
            result.success(
                mapOf(
                    "ok" to true,
                    "eventId" to eventId,
                    "calendarName" to cal.name,
                    "isGoogle" to cal.isGoogle,
                ),
            )
        } catch (e: Exception) {
            result.success(mapOf("ok" to false, "error" to (e.localizedMessage ?: "同步日历发生异常")))
        }
    }

    private fun handleDeleteEvent(eventId: String, result: MethodChannel.Result) {
        if (!hasCalendarPermission()) {
            result.success(mapOf("ok" to false, "error" to "未授予日历权限"))
            return
        }
        val idLong = eventId.toLongOrNull()
        if (idLong == null) {
            result.success(mapOf("ok" to false, "error" to "日历事件 ID 无效"))
            return
        }
        try {
            // 先查出事件的 _sync_id 与所属账号，避免对尚未完成云端上传的事件标记 DELETED 导致 Google 日历报“同步错误”
            var syncId: String? = null
            var accountName: String? = null
            var accountType: String? = null
            var exists = false

            val eventProjection = arrayOf(
                CalendarContract.Events._ID,
                CalendarContract.Events._SYNC_ID,
                CalendarContract.Events.ACCOUNT_NAME,
                CalendarContract.Events.ACCOUNT_TYPE,
            )
            val eventUri = ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, idLong)
            contentResolver.query(eventUri, eventProjection, null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) {
                    exists = true
                    syncId = cursor.getString(1)
                    accountName = cursor.getString(2)
                    accountType = cursor.getString(3)
                }
            }

            if (!exists) {
                result.success(mapOf("ok" to true, "error" to ""))
                return
            }

            // 先清理关联的 Reminders，避免残留提醒引发同步冲突
            try {
                contentResolver.delete(
                    CalendarContract.Reminders.CONTENT_URI,
                    "${CalendarContract.Reminders.EVENT_ID} = ?",
                    arrayOf(idLong.toString()),
                )
            } catch (_: Exception) {
            }

            val rows = if (syncId.isNullOrEmpty() && !accountName.isNullOrEmpty() && !accountType.isNullOrEmpty()) {
                // 尚未上传至 Google 云端的本地事件：直接通过 SyncAdapter 参数彻底移除本地行，不留脏删除记录
                val syncDeleteUri = eventUri.buildUpon()
                    .appendQueryParameter(CalendarContract.CALLER_IS_SYNCADAPTER, "true")
                    .appendQueryParameter(CalendarContract.Calendars.ACCOUNT_NAME, accountName)
                    .appendQueryParameter(CalendarContract.Calendars.ACCOUNT_TYPE, accountType)
                    .build()
                contentResolver.delete(syncDeleteUri, null, null)
            } else {
                // 已同步到云端的事件：标准删除，由 Google 日历同步适配器安全删除云端副本
                contentResolver.delete(eventUri, null, null)
            }
            result.success(mapOf("ok" to (rows > 0), "error" to if (rows > 0) "" else "未找到对应日历事件"))
        } catch (e: Exception) {
            result.success(mapOf("ok" to false, "error" to (e.localizedMessage ?: "删除日历事件异常")))
        }
    }
}
