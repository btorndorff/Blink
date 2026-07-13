import BlinkCore
import Foundation

struct AppEnvironment {
  let isTestMode: Bool
  let ankiEndpoint: URL
  let disableBreakWindows: Bool
  let disableNotifications: Bool
  let resetStateOnLaunch: Bool
  let settingsDefaults: UserDefaults
  let initialSettings: AppSettingsSnapshot?
  let retryQueueURL: URL?

  init(environment: [String: String] = ProcessInfo.processInfo.environment) {
    isTestMode = environment.bool("BLINK_TEST_MODE")
    ankiEndpoint = URL(string: environment["BLINK_ANKI_ENDPOINT"] ?? "") ?? URL(string: "http://127.0.0.1:8765")!
    disableBreakWindows = environment.bool("BLINK_DISABLE_BREAK_WINDOWS", default: isTestMode)
    disableNotifications = environment.bool("BLINK_DISABLE_NOTIFICATIONS", default: isTestMode)
    resetStateOnLaunch = environment.bool("BLINK_RESET_TEST_STATE")

    if isTestMode {
      settingsDefaults = UserDefaults(suiteName: "com.blink.native.test") ?? .standard
      retryQueueURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("BlinkNativeTest", isDirectory: true)
        .appendingPathComponent("anki-review-queue.json")
    } else {
      settingsDefaults = .standard
      retryQueueURL = nil
    }

    initialSettings = Self.initialSettings(from: environment, isTestMode: isTestMode)
  }

  private static func initialSettings(
    from environment: [String: String],
    isTestMode: Bool
  ) -> AppSettingsSnapshot? {
    let hasOverrides =
      isTestMode || environment["BLINK_ENABLED"] != nil || environment["BLINK_TEST_DECK"] != nil
      || environment["BLINK_BREAK_INTERVAL_MINUTES"] != nil || environment["BLINK_CARDS_PER_BREAK"] != nil
      || environment["BLINK_MAX_BREAK_SECONDS"] != nil || environment["BLINK_NOTIFICATION_LEAD_SECONDS"] != nil
      || environment["BLINK_AVOID_MEDIA_USE"] != nil

    guard hasOverrides else { return nil }

    var settings = AppSettingsSnapshot(isEnabled: !isTestMode)
    if let enabled = environment.optionalBool("BLINK_ENABLED") {
      settings.isEnabled = enabled
    }
    if let selectedDeck = environment["BLINK_TEST_DECK"] {
      settings.selectedDeck = selectedDeck
    }
    if let breakInterval = environment.positiveInt("BLINK_BREAK_INTERVAL_MINUTES") {
      settings.breakIntervalMinutes = breakInterval
    }
    if let cardsPerBreak = environment.positiveInt("BLINK_CARDS_PER_BREAK") {
      settings.cardsPerBreak = cardsPerBreak
    }
    if let maxBreakSeconds = environment.positiveInt("BLINK_MAX_BREAK_SECONDS") {
      settings.maxBreakDurationSeconds = maxBreakSeconds
    }
    if let leadSeconds = environment.nonNegativeInt("BLINK_NOTIFICATION_LEAD_SECONDS") {
      settings.notificationLeadSeconds = leadSeconds
    }
    if let avoidMediaUse = environment.optionalBool("BLINK_AVOID_MEDIA_USE") {
      settings.avoidBreaksDuringMediaUse = avoidMediaUse
    }
    return settings
  }
}

extension Dictionary where Key == String, Value == String {
  fileprivate func bool(_ key: String, default defaultValue: Bool = false) -> Bool {
    optionalBool(key) ?? defaultValue
  }

  fileprivate func optionalBool(_ key: String) -> Bool? {
    guard let value = self[key]?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() else {
      return nil
    }
    switch value {
    case "1", "true", "yes", "on":
      return true
    case "0", "false", "no", "off":
      return false
    default:
      return nil
    }
  }

  fileprivate func positiveInt(_ key: String) -> Int? {
    guard let value = self[key], let intValue = Int(value), intValue > 0 else { return nil }
    return intValue
  }

  fileprivate func nonNegativeInt(_ key: String) -> Int? {
    guard let value = self[key], let intValue = Int(value), intValue >= 0 else { return nil }
    return intValue
  }
}
