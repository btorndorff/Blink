import Foundation

public enum AnkiConnectError: Error, Equatable, LocalizedError, Sendable {
  case unavailable(String)
  case rpc(String)
  case invalidResponse

  public var errorDescription: String? {
    switch self {
    case .unavailable(let message):
      "AnkiConnect unavailable: \(message)"
    case .rpc(let message):
      "AnkiConnect error: \(message)"
    case .invalidResponse:
      "AnkiConnect returned an unexpected response."
    }
  }
}

public enum AnkiBundleMode: String, Codable, Equatable, Sendable {
  case due
  case learningAhead = "learning-ahead"
  case newCards = "new"
  case eyeRest = "eye-rest"
}

public struct AnkiPreparedCard: Codable, Equatable, Identifiable, Sendable {
  public let cardId: Int64
  public let question: String
  public let answer: String
  public let css: String
  public let audioMap: [String: String]

  public var id: Int64 { cardId }

  public init(
    cardId: Int64,
    question: String,
    answer: String,
    css: String,
    audioMap: [String: String] = [:]
  ) {
    self.cardId = cardId
    self.question = question
    self.answer = answer
    self.css = css
    self.audioMap = audioMap
  }
}

public struct AnkiCardBundle: Codable, Equatable, Sendable {
  public let mode: AnkiBundleMode
  public let cards: [AnkiPreparedCard]
  public let message: String?

  public init(mode: AnkiBundleMode, cards: [AnkiPreparedCard], message: String? = nil) {
    self.mode = mode
    self.cards = cards
    self.message = message
  }

  public static func eyeRest(_ message: String? = nil) -> AnkiCardBundle {
    AnkiCardBundle(mode: .eyeRest, cards: [], message: message)
  }
}

public struct ReviewAnswer: Codable, Equatable, Sendable {
  public let cardId: Int64
  public let ease: Int

  public init(cardId: Int64, ease: Int) {
    self.cardId = cardId
    self.ease = ease
  }
}

public struct QueuedReviewAnswer: Codable, Equatable, Sendable {
  public let cardId: Int64
  public let ease: Int
  public let reviewedAt: Date

  public init(cardId: Int64, ease: Int, reviewedAt: Date = Date()) {
    self.cardId = cardId
    self.ease = ease
    self.reviewedAt = reviewedAt
  }

  public var answer: ReviewAnswer {
    ReviewAnswer(cardId: cardId, ease: ease)
  }
}
