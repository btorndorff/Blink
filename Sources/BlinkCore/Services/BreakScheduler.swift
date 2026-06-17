import Foundation

@MainActor
public final class BreakScheduler: ObservableObject {
  public enum State: Equatable, Sendable {
    case stopped
    case running(nextBreakAt: Date)
    case notifying(breakAt: Date)
    case inBreak(startedAt: Date, endsAt: Date)
    case paused(resumeAt: Date?)
    case idleReset
  }

  @Published public private(set) var state: State = .stopped

  public var onNotification: (() -> Void)?
  public var onBreakDue: (() -> Void)?
  public var onBreakEnded: (() -> Void)?

  private var timer: Timer?

  public init() {}

  public func start(settings: AppSettingsSnapshot, now: Date = Date()) {
    guard settings.isEnabled else {
      stop()
      return
    }

    let breakAt = now.addingTimeInterval(settings.clampedBreakIntervalSeconds)
    scheduleTowardBreak(breakAt: breakAt, settings: settings)
  }

  public func stop() {
    invalidateTimer()
    state = .stopped
  }

  public func pause(until resumeAt: Date? = nil) {
    invalidateTimer()
    state = .paused(resumeAt: resumeAt)
    guard let resumeAt else { return }
    timer = Timer.scheduledTimer(withTimeInterval: max(0.1, resumeAt.timeIntervalSinceNow), repeats: false) {
      [weak self] _ in
      Task { @MainActor in
        self?.onBreakDue?()
      }
    }
  }

  public func resume(settings: AppSettingsSnapshot, now: Date = Date()) {
    start(settings: settings, now: now)
  }

  public func snooze(settings: AppSettingsSnapshot, now: Date = Date()) {
    let breakAt = now.addingTimeInterval(settings.clampedSnoozeSeconds)
    scheduleTowardBreak(breakAt: breakAt, settings: settings)
  }

  public func startBreakNow() {
    invalidateTimer()
    onBreakDue?()
  }

  public func enterBreak(durationSeconds: Int, now: Date = Date()) {
    invalidateTimer()
    let duration = TimeInterval(max(1, durationSeconds))
    let endsAt = now.addingTimeInterval(duration)
    state = .inBreak(startedAt: now, endsAt: endsAt)
    timer = Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { [weak self] _ in
      Task { @MainActor in
        self?.onBreakEnded?()
      }
    }
  }

  public func completeBreak(settings: AppSettingsSnapshot, now: Date = Date()) {
    start(settings: settings, now: now)
  }

  public static func breakDate(from now: Date, settings: AppSettingsSnapshot) -> Date {
    now.addingTimeInterval(settings.clampedBreakIntervalSeconds)
  }

  public static func notificationDate(for breakAt: Date, settings: AppSettingsSnapshot) -> Date {
    breakAt.addingTimeInterval(-settings.clampedNotificationLeadSeconds)
  }

  private func scheduleTowardBreak(breakAt: Date, settings: AppSettingsSnapshot) {
    invalidateTimer()

    let notificationAt = Self.notificationDate(for: breakAt, settings: settings)
    let shouldNotify = settings.notificationLeadSeconds > 0 && notificationAt > Date()

    if shouldNotify {
      state = .running(nextBreakAt: breakAt)
      timer = Timer.scheduledTimer(
        withTimeInterval: max(0.1, notificationAt.timeIntervalSinceNow),
        repeats: false
      ) { [weak self] _ in
        Task { @MainActor in
          self?.enterNotificationWindow(breakAt: breakAt)
        }
      }
    } else {
      state = .running(nextBreakAt: breakAt)
      timer = Timer.scheduledTimer(
        withTimeInterval: max(0.1, breakAt.timeIntervalSinceNow),
        repeats: false
      ) { [weak self] _ in
        Task { @MainActor in
          self?.onBreakDue?()
        }
      }
    }
  }

  private func enterNotificationWindow(breakAt: Date) {
    state = .notifying(breakAt: breakAt)
    onNotification?()
    invalidateTimer()
    timer = Timer.scheduledTimer(
      withTimeInterval: max(0.1, breakAt.timeIntervalSinceNow),
      repeats: false
    ) { [weak self] _ in
      Task { @MainActor in
        self?.onBreakDue?()
      }
    }
  }

  private func invalidateTimer() {
    timer?.invalidate()
    timer = nil
  }
}
