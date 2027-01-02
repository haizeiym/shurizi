import EventKit
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let eventStore = EKEventStore()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "com.shurizi.app/google_calendar",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      switch call.method {
      case "requestPermission":
        self.requestCalendarAccess(result: result)
      case "getStatus":
        let granted = self.hasCalendarAccess()
        let target = granted ? self.findTargetCalendar() : nil
        result([
          "granted": granted,
          "calendarName": target?.title ?? "",
          "isGoogle": target?.source.title.localizedCaseInsensitiveContains("google") ?? false,
        ])
      case "addEvent":
        guard let args = call.arguments as? [String: Any],
              let title = args["title"] as? String,
              let startMs = args["startMillis"] as? Double
        else {
          result(nil)
          return
        }
        let endMs = (args["endMillis"] as? Double) ?? (startMs + 15 * 60 * 1000)
        let desc = (args["description"] as? String) ?? ""
        result(self.addCalendarEvent(title: title, startMs: startMs, endMs: endMs, description: desc))
      case "deleteEvent":
        guard let args = call.arguments as? [String: Any],
              let eventId = args["eventId"] as? String
        else {
          result(false)
          return
        }
        result(self.deleteCalendarEvent(eventId: eventId))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func hasCalendarAccess() -> Bool {
    let status = EKEventStore.authorizationStatus(for: .event)
    if #available(iOS 17.0, *) {
      return status == .fullAccess || status == .authorized
    }
    return status == .authorized
  }

  private func requestCalendarAccess(result: @escaping FlutterResult) {
    if hasCalendarAccess() {
      result(true)
      return
    }
    if #available(iOS 17.0, *) {
      eventStore.requestFullAccessToEvents { granted, _ in
        DispatchQueue.main.async { result(granted) }
      }
    } else {
      eventStore.requestAccess(to: .event) { granted, _ in
        DispatchQueue.main.async { result(granted) }
      }
    }
  }

  private func findTargetCalendar() -> EKCalendar? {
    let writable = eventStore.calendars(for: .event).filter { $0.allowsContentModifications }
    if let google = writable.first(where: {
      $0.source.title.localizedCaseInsensitiveContains("google") ||
      $0.source.title.localizedCaseInsensitiveContains("gmail") ||
      $0.title.localizedCaseInsensitiveContains("gmail")
    }) {
      return google
    }
    return eventStore.defaultCalendarForNewEvents ?? writable.first
  }

  private func addCalendarEvent(title: String, startMs: Double, endMs: Double, description: String) -> String? {
    guard hasCalendarAccess(), let calendar = findTargetCalendar() else { return nil }
    let event = EKEvent(eventStore: eventStore)
    event.calendar = calendar
    event.title = title
    event.notes = description
    event.startDate = Date(timeIntervalSince1970: startMs / 1000.0)
    event.endDate = Date(timeIntervalSince1970: endMs / 1000.0)
    event.addAlarm(EKAlarm(relativeOffset: 0))
    do {
      try eventStore.save(event, span: .thisEvent)
      return event.eventIdentifier
    } catch {
      return nil
    }
  }

  private func deleteCalendarEvent(eventId: String) -> Bool {
    guard hasCalendarAccess(), let event = eventStore.event(withIdentifier: eventId) else { return false }
    do {
      try eventStore.remove(event, span: .thisEvent)
      return true
    } catch {
      return false
    }
  }
}
