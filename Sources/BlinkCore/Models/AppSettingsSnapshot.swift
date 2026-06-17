import Foundation

public enum FallbackMode: String, Codable, CaseIterable, Identifiable, Sendable {
  case eyeRest = "eye-rest"
  case learningAhead = "learning-ahead"
  case newCards = "new"

  public var id: String { rawValue }

  public var title: String {
    switch self {
    case .eyeRest:
      "Eye-rest break"
    case .learningAhead:
      "Learning cards due soon"
    case .newCards:
      "New cards"
    }
  }
}

public struct AppSettingsSnapshot: Codable, Equatable, Sendable {
  public var isEnabled: Bool
  public var selectedDeck: String
  public var breakIntervalMinutes: Int
  public var cardsPerBreak: Int
  public var maxBreakDurationSeconds: Int
  public var fallbackMode: FallbackMode
  public var idleResetMinutes: Int
  public var notificationLeadSeconds: Int
  public var snoozeMinutes: Int
  public var startAtLogin: Bool

  public init(
    isEnabled: Bool = true,
    selectedDeck: String = "",
    breakIntervalMinutes: Int = 30,
    cardsPerBreak: Int = 3,
    maxBreakDurationSeconds: Int = 120,
    fallbackMode: FallbackMode = .eyeRest,
    idleResetMinutes: Int = 5,
    notificationLeadSeconds: Int = 30,
    snoozeMinutes: Int = 5,
    startAtLogin: Bool = false
  ) {
    self.isEnabled = isEnabled
    self.selectedDeck = selectedDeck
    self.breakIntervalMinutes = breakIntervalMinutes
    self.cardsPerBreak = cardsPerBreak
    self.maxBreakDurationSeconds = maxBreakDurationSeconds
    self.fallbackMode = fallbackMode
    self.idleResetMinutes = idleResetMinutes
    self.notificationLeadSeconds = notificationLeadSeconds
    self.snoozeMinutes = snoozeMinutes
    self.startAtLogin = startAtLogin
  }

  public var clampedCardsPerBreak: Int {
    min(10, max(1, cardsPerBreak))
  }

  public var clampedMaxBreakDurationSeconds: Int {
    min(600, max(30, maxBreakDurationSeconds))
  }

  public var clampedBreakIntervalSeconds: TimeInterval {
    TimeInterval(max(1, breakIntervalMinutes) * 60)
  }

  public var clampedNotificationLeadSeconds: TimeInterval {
    TimeInterval(max(0, min(notificationLeadSeconds, max(0, breakIntervalMinutes * 60 - 1))))
  }

  public var clampedSnoozeSeconds: TimeInterval {
    TimeInterval(max(1, snoozeMinutes) * 60)
  }
}
