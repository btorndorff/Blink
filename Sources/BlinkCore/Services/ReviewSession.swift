import Foundation

@MainActor
public final class ReviewSession: ObservableObject {
  public enum Phase: Equatable, Sendable {
    case question
    case answer
    case finished
  }

  @Published public private(set) var cards: [AnkiPreparedCard]
  @Published public private(set) var currentIndex: Int
  @Published public private(set) var phase: Phase

  public init(cards: [AnkiPreparedCard]) {
    self.cards = cards
    self.currentIndex = 0
    self.phase = cards.isEmpty ? .finished : .question
  }

  public var currentCard: AnkiPreparedCard? {
    guard cards.indices.contains(currentIndex), phase != .finished else {
      return nil
    }
    return cards[currentIndex]
  }

  public var progress: Double {
    guard !cards.isEmpty else { return 1 }
    if phase == .finished { return 1 }
    let phaseOffset = phase == .answer ? 0.5 : 0
    return min(1, max(0, (Double(currentIndex) + phaseOffset) / Double(cards.count)))
  }

  public var reviewedCount: Int {
    min(currentIndex, cards.count)
  }

  public func showAnswer() {
    guard phase == .question else { return }
    phase = .answer
  }

  @discardableResult
  public func rateCurrent(ease: Int) -> ReviewAnswer? {
    guard phase == .answer,
          let card = currentCard else {
      return nil
    }

    let answer = ReviewAnswer(cardId: card.cardId, ease: ease)
    currentIndex += 1
    phase = currentIndex >= cards.count ? .finished : .question
    return answer
  }

  @discardableResult
  public func handleKey(_ key: String) -> ReviewAnswer? {
    switch key {
    case " ":
      showAnswer()
      return nil
    case "1":
      return rateCurrent(ease: 1)
    case "2":
      return rateCurrent(ease: 2)
    case "3":
      return rateCurrent(ease: 3)
    case "4":
      return rateCurrent(ease: 4)
    default:
      return nil
    }
  }
}
