import AppKit
import BlinkCore
import Combine
import Foundation
import ServiceManagement
import UserNotifications

@MainActor
final class AppModel: ObservableObject {
  @Published private(set) var decks: [String] = []
  @Published private(set) var connectionStatus = "Not checked"
  @Published private(set) var isCheckingSetup = true
  @Published private(set) var isAnkiInstalled = false
  @Published private(set) var isAnkiRunning = false
  @Published private(set) var isAnkiConnectAvailable = false
  @Published private(set) var ankiConnectVersion: Int?
  @Published private(set) var setupActionMessage: String?
  @Published private(set) var mediaActivity = MeetingActivitySnapshot(
    isCameraInUse: false,
    isMicrophoneInUse: false
  )
  @Published private(set) var mediaDeferralMessage: String?
  @Published private(set) var isPreparingCards = false
  @Published private(set) var pendingBundle: AnkiCardBundle?
  @Published private(set) var activeBundle: AnkiCardBundle?
  @Published private(set) var activeSession: ReviewSession?
  @Published private(set) var breakStartedAt: Date?
  @Published private(set) var breakEndsAt: Date?
  @Published var now = Date()

  let settingsStore: AppSettingsStore
  let scheduler: BreakScheduler

  private let environment: AppEnvironment
  private let client: AnkiConnectClient
  private let retryQueue: ReviewRetryQueue
  private let bundleService: AnkiBundleService
  private let ankiApplication = AnkiApplicationService()
  private let meetingActivityMonitor = MeetingActivityMonitor()
  private let breakWindowController = BreakWindowController()
  private let settingsWindowController = SettingsWindowController()
  private var cancellables: Set<AnyCancellable> = []
  private var clockTimer: Timer?
  private var setupTimer: Timer?
  private var mediaActivityTimer: Timer?
  private var unavailableNotificationLastShownAt: Date?
  private var endingBreak = false
  private var setupCheckInProgress = false

  init(environment: AppEnvironment = AppEnvironment()) {
    self.environment = environment
    settingsStore = AppSettingsStore(
      defaults: environment.settingsDefaults,
      initialSettings: environment.initialSettings,
      reset: environment.resetStateOnLaunch
    )
    scheduler = BreakScheduler()
    client = AnkiConnectClient(endpoint: environment.ankiEndpoint)

    let queueURL =
      environment.retryQueueURL ?? (try? ReviewRetryQueue.defaultFileURL())
      ?? FileManager.default.temporaryDirectory.appendingPathComponent("blink-native-anki-review-queue.json")
    retryQueue = ReviewRetryQueue(fileURL: queueURL)
    bundleService = AnkiBundleService(client: client, retryQueue: retryQueue)

    settingsStore.objectWillChange
      .sink { [weak self] _ in
        Task { @MainActor in
          self?.objectWillChange.send()
        }
      }
      .store(in: &cancellables)

    scheduler.objectWillChange
      .sink { [weak self] _ in
        Task { @MainActor in
          self?.objectWillChange.send()
        }
      }
      .store(in: &cancellables)

    scheduler.onNotification = { [weak self] in
      Task { @MainActor in
        self?.showBreakNotification()
        self?.prewarmCards()
      }
    }
    scheduler.onBreakDue = { [weak self] in
      Task { @MainActor in
        await self?.beginBreak()
      }
    }
    scheduler.onBreakEnded = { [weak self] in
      Task { @MainActor in
        await self?.endBreak(completedNaturally: true)
      }
    }

    clockTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
      Task { @MainActor in
        self?.now = Date()
      }
    }

    Task {
      await refreshSetupStatus()
    }

    setupTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
      Task { @MainActor in
        await self?.refreshSetupStatus()
      }
    }

    refreshMediaActivity()
    mediaActivityTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
      Task { @MainActor in
        self?.refreshMediaActivity()
      }
    }
  }

  var menuBarSystemImage: String {
    switch scheduler.state {
    case .inBreak:
      "rectangle.on.rectangle.circle"
    case .paused:
      "pause.circle"
    case .notifying:
      "bell.circle"
    case .running:
      "bolt.circle"
    case .idleReset:
      "moon.circle"
    case .stopped:
      "circle"
    }
  }

  var statusLine: String {
    if let mediaDeferralMessage {
      return mediaDeferralMessage
    }

    if settingsStore.settings.isEnabled, !isReadyForCardBreaks {
      return "Setup required"
    }

    switch scheduler.state {
    case .stopped:
      return "Stopped"
    case .running(let nextBreakAt):
      return "Next break \(relativeTime(to: nextBreakAt))"
    case .notifying(let breakAt):
      return "Break soon \(relativeTime(to: breakAt))"
    case .inBreak(_, let endsAt):
      return "In break \(relativeTime(to: endsAt))"
    case .paused(let resumeAt):
      if let resumeAt {
        return "Paused until \(resumeAt.formatted(date: .omitted, time: .shortened))"
      }
      return "Paused"
    case .idleReset:
      return "Idle reset"
    }
  }

  var breakProgress: Double {
    guard let breakStartedAt, let breakEndsAt else { return 0 }
    let total = breakEndsAt.timeIntervalSince(breakStartedAt)
    guard total > 0 else { return 1 }
    return min(1, max(0, now.timeIntervalSince(breakStartedAt) / total))
  }

  var remainingBreakText: String {
    guard let breakEndsAt else { return "" }
    let seconds = max(0, Int(breakEndsAt.timeIntervalSince(now).rounded()))
    let minutesPart = seconds / 60
    let secondsPart = seconds % 60
    return "\(minutesPart):" + String(format: "%02d", secondsPart)
  }

  var isSetupComplete: Bool {
    isAnkiRunning && isAnkiConnectAvailable
  }

  var isReadyForCardBreaks: Bool {
    isSetupComplete
      && !settingsStore.settings.selectedDeck
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .isEmpty
  }

  func updateSettings(_ transform: (inout AppSettingsSnapshot) -> Void) {
    let oldSettings = settingsStore.settings
    settingsStore.update(transform)
    let newSettings = settingsStore.settings

    if oldSettings.startAtLogin != newSettings.startAtLogin {
      applyStartAtLogin(newSettings.startAtLogin)
    }

    if oldSettings != newSettings {
      pendingBundle = nil
      if case .inBreak = scheduler.state {
        return
      }
      reconcileScheduling(restart: true)
    }
  }

  func refreshDecks() async {
    await refreshSetupStatus()
  }

  func testConnection() async {
    connectionStatus = "Checking..."
    await refreshSetupStatus()
  }

  func openAnki() {
    setupActionMessage = nil
    guard ankiApplication.isInstalled else {
      ankiApplication.openAnkiDownload()
      return
    }

    _ = ankiApplication.openAnki()
    connectionStatus = "Waiting for Anki..."
    Task {
      for _ in 0..<15 {
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        await refreshSetupStatus()
        if isAnkiConnectAvailable {
          return
        }
      }
    }
  }

  func installAnkiConnect() {
    setupActionMessage = "Add-on code \(AnkiApplicationService.addOnCode) copied"
    ankiApplication.openAnkiConnectPage()
    _ = ankiApplication.openAnki()
  }

  func openSettings() {
    settingsWindowController.show(model: self)
  }

  func quit() {
    NSApp.terminate(nil)
  }

  func pauseOrResume() {
    switch scheduler.state {
    case .paused:
      guard isReadyForCardBreaks else {
        reconcileScheduling()
        return
      }
      scheduler.resume(settings: settingsStore.settings)
      prewarmCards()
    default:
      scheduler.pause()
    }
  }

  func startBreakNow() {
    guard isReadyForCardBreaks else {
      setupActionMessage = "Complete Anki setup and choose a deck first"
      return
    }
    mediaDeferralMessage = nil
    scheduler.startBreakNow()
  }

  func snoozeActiveBreak() async {
    breakWindowController.close()
    activeSession = nil
    activeBundle = nil
    breakStartedAt = nil
    breakEndsAt = nil
    scheduler.snooze(settings: settingsStore.settings)
    prewarmCards()
  }

  func showAnswer() {
    activeSession?.showAnswer()
  }

  func rateCurrent(ease: Int) {
    guard let answer = activeSession?.rateCurrent(ease: ease) else { return }
    submit(answer)

    if activeSession?.phase == .finished {
      Task {
        try? await Task.sleep(nanoseconds: 900_000_000)
        await endBreak(completedNaturally: true)
      }
    }
  }

  func handleKey(_ key: String) {
    guard let answer = activeSession?.handleKey(key) else { return }
    submit(answer)
    if activeSession?.phase == .finished {
      Task {
        try? await Task.sleep(nanoseconds: 900_000_000)
        await endBreak(completedNaturally: true)
      }
    }
  }

  func endBreak(completedNaturally: Bool = false) async {
    guard activeBundle != nil || activeSession != nil else { return }
    if endingBreak { return }
    endingBreak = true
    breakWindowController.close()
    activeSession = nil
    activeBundle = nil
    breakStartedAt = nil
    breakEndsAt = nil
    scheduler.completeBreak(settings: settingsStore.settings)
    pendingBundle = nil
    reconcileScheduling()
    endingBreak = false
  }

  func prewarmCards() {
    guard isReadyForCardBreaks else { return }
    Task {
      await preparePendingBundle()
    }
  }

  private func refreshSetupStatus() async {
    guard !setupCheckInProgress else { return }
    setupCheckInProgress = true
    isCheckingSetup = true

    let installed = ankiApplication.isInstalled
    let running = ankiApplication.isRunning

    do {
      let version = try await client.version()
      isAnkiInstalled = installed || version >= 6
      isAnkiRunning = running || version >= 6
      isAnkiConnectAvailable = version >= 6
      ankiConnectVersion = version
      decks = try await client.getDecks()
      connectionStatus = "Connected (\(decks.count) decks)"
      setupActionMessage = nil
    } catch {
      isAnkiInstalled = installed
      isAnkiRunning = running
      isAnkiConnectAvailable = false
      ankiConnectVersion = nil
      decks = []
      connectionStatus = running ? "AnkiConnect not responding" : "Open Anki to connect"
    }

    isCheckingSetup = false
    setupCheckInProgress = false
    reconcileScheduling()
  }

  private func refreshMediaActivity() {
    let snapshot = meetingActivityMonitor.snapshot()
    mediaActivity = snapshot
    if !snapshot.isActive {
      mediaDeferralMessage = nil
    }
  }

  private func reconcileScheduling(restart: Bool = false) {
    if case .inBreak = scheduler.state {
      return
    }

    guard settingsStore.settings.isEnabled, isReadyForCardBreaks else {
      scheduler.stop()
      pendingBundle = nil
      return
    }

    if restart {
      scheduler.start(settings: settingsStore.settings)
      prewarmCards()
      return
    }

    if case .stopped = scheduler.state {
      scheduler.start(settings: settingsStore.settings)
      prewarmCards()
    }
  }

  private func beginBreak() async {
    guard activeBundle == nil else { return }
    let settings = settingsStore.settings
    guard settings.isEnabled, isReadyForCardBreaks else {
      scheduler.stop()
      return
    }

    if shouldDeferBreakForMediaUse(settings: settings) {
      deferBreakForMediaUse(settings: settings)
      return
    }

    let bundle: AnkiCardBundle
    if let pendingBundle {
      bundle = pendingBundle
      self.pendingBundle = nil
    } else {
      bundle = await prepareBundleWithTimeout(settings: settings, seconds: 8)
    }

    if bundle.mode == .eyeRest, bundle.message == "Anki is not reachable." {
      maybeNotifyAnkiUnavailable()
    }

    startBreak(with: bundle, settings: settings)
  }

  private func startBreak(with bundle: AnkiCardBundle, settings: AppSettingsSnapshot) {
    let startedAt = Date()
    let duration = settings.clampedMaxBreakDurationSeconds
    activeBundle = bundle
    activeSession = bundle.cards.isEmpty ? nil : ReviewSession(cards: bundle.cards)
    breakStartedAt = startedAt
    breakEndsAt = startedAt.addingTimeInterval(TimeInterval(duration))
    scheduler.enterBreak(durationSeconds: duration, now: startedAt)
    if !environment.disableBreakWindows {
      breakWindowController.show(model: self)
    }
  }

  private func shouldDeferBreakForMediaUse(settings: AppSettingsSnapshot) -> Bool {
    guard settings.avoidBreaksDuringMediaUse else { return false }
    refreshMediaActivity()
    return mediaActivity.isActive
  }

  private func deferBreakForMediaUse(settings: AppSettingsSnapshot) {
    mediaDeferralMessage = "\(mediaActivity.statusText), break deferred"
    pendingBundle = nil
    scheduler.snooze(settings: settings)
  }

  private func preparePendingBundle() async {
    guard !isPreparingCards else { return }
    isPreparingCards = true
    pendingBundle = await prepareBundleWithTimeout(settings: settingsStore.settings, seconds: 8)
    isPreparingCards = false
  }

  private func prepareBundleWithTimeout(settings: AppSettingsSnapshot, seconds: TimeInterval) async -> AnkiCardBundle {
    await withTaskGroup(of: AnkiCardBundle.self) { group in
      group.addTask { [bundleService] in
        await bundleService.prepareBundle(settings: settings)
      }
      group.addTask {
        let delay = UInt64(max(0.1, seconds) * 1_000_000_000)
        try? await Task.sleep(nanoseconds: delay)
        return .eyeRest("Anki card preparation timed out.")
      }

      let result = await group.next() ?? .eyeRest("Anki card preparation failed.")
      group.cancelAll()
      return result
    }
  }

  private func submit(_ answer: ReviewAnswer) {
    Task {
      do {
        let ok = try await client.answerCards([answer])
        if !ok {
          try? await retryQueue.enqueue(answer)
        }
      } catch {
        try? await retryQueue.enqueue(answer)
      }
    }
  }

  private func showBreakNotification() {
    guard !environment.disableNotifications else { return }
    if shouldDeferBreakForMediaUse(settings: settingsStore.settings) {
      return
    }

    let content = UNMutableNotificationContent()
    content.title = "Blink break soon"
    content.body = "Your Anki review break is about to start."
    content.sound = .default
    let request = UNNotificationRequest(
      identifier: "blink-break-\(UUID().uuidString)",
      content: content,
      trigger: nil
    )
    UNUserNotificationCenter.current().add(request)
  }

  private func maybeNotifyAnkiUnavailable() {
    guard !environment.disableNotifications else { return }

    if let unavailableNotificationLastShownAt,
      Date().timeIntervalSince(unavailableNotificationLastShownAt) < 10 * 60
    {
      return
    }

    unavailableNotificationLastShownAt = Date()
    let content = UNMutableNotificationContent()
    content.title = "Anki not reachable"
    content.body = "Blink will show an eye-rest break this time."
    content.sound = .default
    UNUserNotificationCenter.current().add(
      UNNotificationRequest(identifier: "blink-anki-unavailable", content: content, trigger: nil)
    )
  }

  private func applyStartAtLogin(_ enabled: Bool) {
    do {
      if enabled {
        try SMAppService.mainApp.register()
      } else {
        try SMAppService.mainApp.unregister()
      }
    } catch {
      connectionStatus = "Start at login unavailable for this build"
    }
  }

  private func relativeTime(to date: Date) -> String {
    let seconds = Int(date.timeIntervalSince(now).rounded())
    if seconds <= 0 {
      return "now"
    }
    if seconds < 60 {
      return "in \(seconds)s"
    }
    return "in \(seconds / 60)m"
  }
}
