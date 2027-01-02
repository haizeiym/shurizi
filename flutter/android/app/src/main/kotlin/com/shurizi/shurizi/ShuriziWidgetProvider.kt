package com.shurizi.shurizi

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class ShuriziWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val dateText = widgetData.getString("widget_date", "数日子") ?: "数日子"
        val festivalText = widgetData.getString("widget_festival", "打开数日子查看节日") ?: "打开数日子查看节日"
        val festivalExtra = widgetData.getString("widget_festival_extra", "") ?: ""
        val todo1 = widgetData.getString("widget_todo_1", "") ?: ""
        val todo2 = widgetData.getString("widget_todo_2", "") ?: ""
        val todo3 = widgetData.getString("widget_todo_3", "") ?: ""

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.shurizi_widget).apply {
                setTextViewText(R.id.widget_date, dateText)
                setTextViewText(R.id.widget_festival, festivalText)
                setTextViewText(R.id.widget_festival_extra, festivalExtra)

                val hasAnyTodo = todo1.isNotEmpty() || todo2.isNotEmpty() || todo3.isNotEmpty()
                setViewVisibility(R.id.widget_todo_empty, if (hasAnyTodo) View.GONE else View.VISIBLE)

                bindTodoLine(this, R.id.widget_todo_1, todo1)
                bindTodoLine(this, R.id.widget_todo_2, todo2)
                bindTodoLine(this, R.id.widget_todo_3, todo3)

                // 点击小组件主体打开应用
                val openAppIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("shurizi://home"),
                )
                setOnClickPendingIntent(R.id.widget_root, openAppIntent)

                // 点击右上角「+ 添加」直接打开添加待办弹窗
                val addTodoIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("shurizi://add-todo"),
                )
                setOnClickPendingIntent(R.id.widget_add_btn, addTodoIntent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun bindTodoLine(views: RemoteViews, viewId: Int, text: String) {
        if (text.isNotEmpty()) {
            views.setViewVisibility(viewId, View.VISIBLE)
            views.setTextViewText(viewId, text)
        } else {
            views.setViewVisibility(viewId, View.GONE)
        }
    }
}
