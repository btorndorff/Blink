import Combine
import Foundation

@MainActor
public final class AppSettingsStore: ObservableObject {
  public static let storageKey = "BlinkNative.AppSettings"

  @Published public private(set) var settings: AppSettingsSnapshot {
    didSet {
      persist(settings)
    }
  }

  private let defaults: UserDefaults
  private let encoder = JSONEncoder()
  private let decoder = JSONDecoder()

  public init(
    defaults: UserDefaults = .standard,
    initialSettings: AppSettingsSnapshot? = nil,
    reset: Bool = false
  ) {
    self.defaults = defaults

    if reset {
      defaults.removeObject(forKey: Self.storageKey)
    }

    if let initialSettings {
      self.settings = initialSettings
      persist(initialSettings)
    } else if let data = defaults.data(forKey: Self.storageKey),
      let decoded = try? decoder.decode(AppSettingsSnapshot.self, from: data)
    {
      self.settings = decoded
    } else {
      self.settings = AppSettingsSnapshot()
    }
  }

  public func update(_ transform: (inout AppSettingsSnapshot) -> Void) {
    var copy = settings
    transform(&copy)
    settings = copy
  }

  public func replace(with settings: AppSettingsSnapshot) {
    self.settings = settings
  }

  private func persist(_ settings: AppSettingsSnapshot) {
    guard let data = try? encoder.encode(settings) else { return }
    defaults.set(data, forKey: Self.storageKey)
  }
}
