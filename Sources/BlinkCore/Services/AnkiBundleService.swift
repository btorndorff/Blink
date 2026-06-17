import Foundation

public actor AnkiBundleService {
  private let client: AnkiConnectClient
  private let retryQueue: ReviewRetryQueue

  public init(client: AnkiConnectClient, retryQueue: ReviewRetryQueue) {
    self.client = client
    self.retryQueue = retryQueue
  }

  public func prepareBundle(settings: AppSettingsSnapshot) async -> AnkiCardBundle {
    guard settings.isEnabled else {
      return .eyeRest("Breaks are disabled.")
    }

    do {
      _ = try await retryQueue.flush(using: client)

      guard await client.isAvailable() else {
        return .eyeRest("Anki is not reachable.")
      }

      let deckName = settings.selectedDeck.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !deckName.isEmpty else {
        return .eyeRest("Choose an Anki deck in Settings.")
      }

      let decks = try await client.getDecks()
      guard decks.contains(deckName) else {
        return .eyeRest("The selected Anki deck was not found.")
      }

      let limit = settings.clampedCardsPerBreak
      var mode = AnkiBundleMode.due
      var ids = try await client.findDueCards(deckName: deckName, limit: limit)

      if ids.isEmpty {
        switch settings.fallbackMode {
        case .eyeRest:
          return .eyeRest("No cards are due.")
        case .learningAhead:
          ids = try await client.findLearningAheadCards(deckName: deckName, limit: limit)
          mode = .learningAhead
        case .newCards:
          ids = try await client.findNewCards(deckName: deckName, limit: limit)
          mode = .newCards
        }
      }

      guard !ids.isEmpty else {
        return .eyeRest("No Anki cards are available.")
      }

      let cards = try await client.prepareCards(ids)
      return cards.isEmpty
        ? .eyeRest("No Anki cards could be prepared.")
        : AnkiCardBundle(mode: mode, cards: cards)
    } catch {
      return .eyeRest("Anki card preparation failed.")
    }
  }
}
