import Foundation

public actor ReviewRetryQueue {
  public struct FlushResult: Equatable, Sendable {
    public let flushed: Int
    public let remaining: Int

    public init(flushed: Int, remaining: Int) {
      self.flushed = flushed
      self.remaining = remaining
    }
  }

  private let fileURL: URL
  private let maxEntries: Int
  private var entries: [QueuedReviewAnswer]
  private let encoder = JSONEncoder()
  private let decoder = JSONDecoder()

  public init(fileURL: URL, maxEntries: Int = 500) {
    self.fileURL = fileURL
    self.maxEntries = maxEntries
    self.entries = []
    encoder.dateEncodingStrategy = .iso8601
    decoder.dateDecodingStrategy = .iso8601
    self.entries = Self.loadEntries(from: fileURL, decoder: decoder)
  }

  public static func defaultFileURL() throws -> URL {
    let base = try FileManager.default.url(
      for: .applicationSupportDirectory,
      in: .userDomainMask,
      appropriateFor: nil,
      create: true
    )
    return
      base
      .appendingPathComponent("BlinkNative", isDirectory: true)
      .appendingPathComponent("anki-review-queue.json")
  }

  public func size() -> Int {
    entries.count
  }

  public func snapshot() -> [QueuedReviewAnswer] {
    entries
  }

  public func enqueue(_ answer: ReviewAnswer) throws {
    entries.append(QueuedReviewAnswer(cardId: answer.cardId, ease: answer.ease))
    if entries.count > maxEntries {
      entries.removeFirst(entries.count - maxEntries)
    }
    try persist()
  }

  public func flush(using client: AnkiConnectClient) async throws -> FlushResult {
    guard !entries.isEmpty else {
      return FlushResult(flushed: 0, remaining: 0)
    }

    let answers = entries.map(\.answer)
    do {
      let ok = try await client.answerCards(answers)
      guard ok else {
        return FlushResult(flushed: 0, remaining: entries.count)
      }
      let count = entries.count
      entries.removeAll()
      try persist()
      return FlushResult(flushed: count, remaining: 0)
    } catch {
      return FlushResult(flushed: 0, remaining: entries.count)
    }
  }

  private static func loadEntries(from fileURL: URL, decoder: JSONDecoder) -> [QueuedReviewAnswer] {
    guard let data = try? Data(contentsOf: fileURL),
      let decoded = try? decoder.decode([QueuedReviewAnswer].self, from: data)
    else {
      return []
    }
    return decoded
  }

  private func persist() throws {
    let directory = fileURL.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let data = try encoder.encode(entries)
    try data.write(to: fileURL, options: .atomic)
  }
}
