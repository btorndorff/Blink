import BlinkCore
import Foundation

enum CheckFailure: Error, CustomStringConvertible {
  case failed(String)

  var description: String {
    switch self {
    case .failed(let message):
      return message
    }
  }
}

func expect(_ condition: @autoclosure () -> Bool, _ message: String) throws {
  if !condition() {
    throw CheckFailure.failed(message)
  }
}

@MainActor
@main
struct BlinkCoreChecks {
  static func main() async {
    var failures = 0

    await run("Anki availability") {
      MockURLProtocol.reset()
      MockURLProtocol.handler = { _ in
        try jsonResponse(["result": 6, "error": NSNull()])
      }
      let client = AnkiConnectClient(session: makeMockSession())
      let isAvailable = await client.isAvailable()
      try expect(isAvailable, "Expected Anki version 6 to be available")
    } failed: {
      failures += 1
    }

    await run("Anki deck names") {
      MockURLProtocol.reset()
      MockURLProtocol.handler = { _ in
        try jsonResponse(["result": ["Default", "Spanish"], "error": NSNull()])
      }
      let client = AnkiConnectClient(session: makeMockSession())
      let decks = try await client.getDecks()
      try expect(decks == ["Default", "Spanish"], "Deck names did not decode")
    } failed: {
      failures += 1
    }

    await run("Anki RPC error mapping") {
      MockURLProtocol.reset()
      MockURLProtocol.handler = { _ in
        try jsonResponse(["result": NSNull(), "error": "bad card"])
      }
      let client = AnkiConnectClient(session: makeMockSession())
      do {
        _ = try await client.getDecks()
        throw CheckFailure.failed("Expected RPC error")
      } catch AnkiConnectError.rpc(let message) {
        try expect(message == "bad card", "Wrong RPC error message")
      }
    } failed: {
      failures += 1
    }

    await run("Anki deck query escaping") {
      MockURLProtocol.reset()
      MockURLProtocol.handler = { request in
        let body = requestBody(request)
        let params = body["params"] as? [String: Any]
        try expect(
          params?["query"] as? String == #"deck:"A \"Quoted\" Deck" is:due"#,
          "Deck query was not escaped"
        )
        return try jsonResponse(["result": [1, 2, 3], "error": NSNull()])
      }
      let client = AnkiConnectClient(session: makeMockSession())
      let ids = try await client.findDueCards(deckName: #"A "Quoted" Deck"#, limit: 2)
      try expect(ids.count == 2, "Card limit was not applied")
    } failed: {
      failures += 1
    }

    await run("Anki card media preparation") {
      MockURLProtocol.reset()
      MockURLProtocol.handler = { request in
        let body = requestBody(request)
        switch body["action"] as? String {
        case "cardsInfo":
          return try jsonResponse([
            "result": [
              [
                "cardId": 42,
                "question": #"<p>Q</p><img src="pic.png"> [sound:a.mp3] [anki:tts en_US:Hello]"#,
                "answer": "<p>A</p>",
                "css": ".card { color: red; }",
                "fields": [:],
              ]
            ],
            "error": NSNull(),
          ])
        case "retrieveMediaFile":
          return try jsonResponse(["result": "BASE64DATA", "error": NSNull()])
        default:
          return try jsonResponse(["result": NSNull(), "error": NSNull()])
        }
      }
      let client = AnkiConnectClient(session: makeMockSession())
      let cards = try await client.prepareCards([42])
      try expect(cards.first?.cardId == 42, "Prepared card ID mismatch")
      try expect(cards.first?.question.contains("data:image/png;base64,BASE64DATA") == true, "Image not inlined")
      try expect(cards.first?.question.contains("data:audio/mpeg;base64,BASE64DATA") == true, "Audio not inlined")
      try expect(cards.first?.question.contains("[anki:tts") == false, "TTS placeholder not stripped")
    } failed: {
      failures += 1
    }

    await run("Anki answer submission") {
      MockURLProtocol.reset()
      MockURLProtocol.handler = { request in
        let body = requestBody(request)
        try expect(body["action"] as? String == "answerCards", "Wrong action")
        let params = body["params"] as? [String: Any]
        let answers = params?["answers"] as? [[String: Any]]
        try expect(answers?.first?["cardId"] as? Int == 99, "Wrong card ID")
        try expect(answers?.first?["ease"] as? Int == 3, "Wrong ease")
        return try jsonResponse(["result": [true], "error": NSNull()])
      }
      let client = AnkiConnectClient(session: makeMockSession())
      let ok = try await client.answerCards([ReviewAnswer(cardId: 99, ease: 3)])
      try expect(ok, "answerCards should succeed")
    } failed: {
      failures += 1
    }

    await run("Retry queue persistence") {
      let fileURL = temporaryFileURL()
      let queue = ReviewRetryQueue(fileURL: fileURL)
      try await queue.enqueue(ReviewAnswer(cardId: 1, ease: 3))
      try await queue.enqueue(ReviewAnswer(cardId: 2, ease: 4))

      let reloaded = ReviewRetryQueue(fileURL: fileURL)
      let entries = await reloaded.snapshot()
      try expect(entries.map(\.cardId) == [1, 2], "Persisted card IDs mismatch")
      try expect(entries.map(\.ease) == [3, 4], "Persisted ease values mismatch")
    } failed: {
      failures += 1
    }

    await run("Retry queue cap") {
      let queue = ReviewRetryQueue(fileURL: temporaryFileURL(), maxEntries: 3)
      for id in 1...5 {
        try await queue.enqueue(ReviewAnswer(cardId: Int64(id), ease: 3))
      }
      let entries = await queue.snapshot()
      try expect(entries.map(\.cardId) == [3, 4, 5], "Queue did not drop oldest entries")
    } failed: {
      failures += 1
    }

    await run("Retry queue flush") {
      MockURLProtocol.reset()
      MockURLProtocol.handler = { _ in
        try jsonResponse(["result": [true, true], "error": NSNull()])
      }
      let queue = ReviewRetryQueue(fileURL: temporaryFileURL())
      try await queue.enqueue(ReviewAnswer(cardId: 1, ease: 3))
      try await queue.enqueue(ReviewAnswer(cardId: 2, ease: 1))
      let result = try await queue.flush(using: AnkiConnectClient(session: makeMockSession()))
      try expect(result == .init(flushed: 2, remaining: 0), "Queue did not report flush")
      let remaining = await queue.size()
      try expect(remaining == 0, "Queue did not drain")
    } failed: {
      failures += 1
    }

    await run("Settings migration defaults") {
      let oldSettingsData = """
        {
          "isEnabled": true,
          "selectedDeck": "Vietnamese",
          "breakIntervalMinutes": 25,
          "cardsPerBreak": 4,
          "maxBreakDurationSeconds": 150,
          "fallbackMode": "eye-rest",
          "idleResetMinutes": 5,
          "notificationLeadSeconds": 20,
          "snoozeMinutes": 3,
          "startAtLogin": false
        }
        """.data(using: .utf8)!

      let decoded = try JSONDecoder().decode(AppSettingsSnapshot.self, from: oldSettingsData)
      try expect(decoded.selectedDeck == "Vietnamese", "Selected deck was not preserved")
      try expect(decoded.breakIntervalMinutes == 25, "Break interval was not preserved")
      try expect(decoded.avoidBreaksDuringMediaUse, "Media-use guard should default on")
    } failed: {
      failures += 1
    }

    await run("Scheduler transitions") {
      try await MainActor.run {
        let scheduler = BreakScheduler()
        let now = Date(timeIntervalSince1970: 1000)
        scheduler.start(settings: .init(breakIntervalMinutes: 30), now: now)
        try expect(
          scheduler.state == .running(nextBreakAt: now.addingTimeInterval(30 * 60)),
          "Scheduler did not set next break"
        )
        scheduler.snooze(settings: .init(snoozeMinutes: 5), now: now)
        try expect(
          scheduler.state == .running(nextBreakAt: now.addingTimeInterval(5 * 60)),
          "Snooze did not reschedule"
        )
        scheduler.enterBreak(durationSeconds: 120, now: now)
        try expect(
          scheduler.state == .inBreak(startedAt: now, endsAt: now.addingTimeInterval(120)),
          "Break end time mismatch"
        )
        scheduler.start(settings: .init(isEnabled: false))
        try expect(scheduler.state == .stopped, "Disabled settings did not stop")
      }
    } failed: {
      failures += 1
    }

    await run("Review session") {
      try await MainActor.run {
        let session = ReviewSession(cards: [
          AnkiPreparedCard(cardId: 1, question: "Q1", answer: "A1", css: ""),
          AnkiPreparedCard(cardId: 2, question: "Q2", answer: "A2", css: ""),
        ])
        try expect(session.phase == .question, "Initial phase should be question")
        session.showAnswer()
        try expect(session.phase == .answer, "Phase should be answer")
        let first = session.rateCurrent(ease: 3)
        try expect(first == ReviewAnswer(cardId: 1, ease: 3), "Wrong first answer")
        try expect(session.currentCard?.cardId == 2, "Did not advance to second card")
        session.showAnswer()
        _ = session.rateCurrent(ease: 4)
        try expect(session.phase == .finished, "Session did not finish")
        try expect(session.progress == 1, "Progress did not complete")
      }
    } failed: {
      failures += 1
    }

    MockURLProtocol.reset()

    if failures > 0 {
      Foundation.exit(1)
    }
  }

  private static func run(
    _ name: String,
    operation: () async throws -> Void,
    failed: () -> Void
  ) async {
    do {
      try await operation()
      print("ok - \(name)")
    } catch {
      failed()
      print("not ok - \(name): \(error)")
    }
  }

  private static func temporaryFileURL() -> URL {
    FileManager.default.temporaryDirectory
      .appendingPathComponent("blink-native-checks-\(UUID().uuidString)")
      .appendingPathComponent("queue.json")
  }
}
