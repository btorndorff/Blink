import Foundation

private struct EmptyParams: Encodable, Sendable {}

private struct AnkiRequest<Params: Encodable>: Encodable {
  let action: String
  let version: Int
  let params: Params
}

private struct AnkiResponse<Result: Decodable>: Decodable {
  let result: Result?
  let error: String?
}

private struct FindCardsParams: Encodable {
  let query: String
}

private struct CardsInfoParams: Encodable {
  let cards: [Int64]
}

private struct RetrieveMediaParams: Encodable {
  let filename: String
}

private struct AnswerCardsParams: Encodable {
  let answers: [ReviewAnswer]
}

private struct AnkiField: Decodable {
  let value: String
  let order: Int?
}

private struct AnkiCardInfo: Decodable {
  let cardId: Int64
  let question: String?
  let answer: String?
  let css: String?
  let fields: [String: AnkiField]?
}

private enum MediaFileResult: Decodable {
  case data(String)
  case missing

  init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if let value = try? container.decode(String.self) {
      self = .data(value)
    } else {
      self = .missing
    }
  }
}

private enum AnswerCardsResult: Decodable {
  case list([Bool])
  case single(Bool)

  init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    if let value = try? container.decode([Bool].self) {
      self = .list(value)
    } else if let value = try? container.decode(Bool.self) {
      self = .single(value)
    } else {
      self = .single(false)
    }
  }

  var isSuccessful: Bool {
    switch self {
    case .list(let values):
      values.allSatisfy { $0 }
    case .single(let value):
      value
    }
  }
}

public actor AnkiConnectClient {
  private let endpoint: URL
  private let session: URLSession
  private let timeoutSeconds: TimeInterval
  private let encoder: JSONEncoder
  private let decoder: JSONDecoder

  private let soundTagPattern = #"\[sound:([^\]]+)\]"#
  private let ankiPlayPattern = #"\[anki:play:([qa]):(\d+)\]"#
  private let ankiTtsPattern = #"\[anki:tts[^\]]*\]"#
  private let imageSourcePattern = #"<img\b[^>]*\bsrc\s*=\s*(['"])([^'"]+)\1[^>]*>"#

  public init(
    endpoint: URL = URL(string: "http://127.0.0.1:8765")!,
    session: URLSession = .shared,
    timeoutSeconds: TimeInterval = 3
  ) {
    self.endpoint = endpoint
    self.session = session
    self.timeoutSeconds = timeoutSeconds
    self.encoder = JSONEncoder()
    self.decoder = JSONDecoder()
  }

  public func version() async throws -> Int {
    try await invoke("version", params: EmptyParams())
  }

  public func isAvailable() async -> Bool {
    do {
      return try await version() >= 6
    } catch {
      return false
    }
  }

  public func getDecks() async throws -> [String] {
    try await invoke("deckNames", params: EmptyParams())
  }

  public func findDueCards(deckName: String, limit: Int) async throws -> [Int64] {
    let query = #"deck:"\#(Self.escapedDeckName(deckName))" is:due"#
    let ids: [Int64] = try await invoke("findCards", params: FindCardsParams(query: query))
    return Array(ids.shuffled().prefix(max(0, limit)))
  }

  public func findLearningAheadCards(deckName: String, limit: Int) async throws -> [Int64] {
    let query = #"deck:"\#(Self.escapedDeckName(deckName))" prop:due<=0.25"#
    let ids: [Int64] = try await invoke("findCards", params: FindCardsParams(query: query))
    return Array(ids.prefix(max(0, limit)))
  }

  public func findNewCards(deckName: String, limit: Int) async throws -> [Int64] {
    let query = #"deck:"\#(Self.escapedDeckName(deckName))" is:new"#
    let ids: [Int64] = try await invoke("findCards", params: FindCardsParams(query: query))
    return Array(ids.prefix(max(0, limit)))
  }

  public func prepareCards(_ cardIds: [Int64]) async throws -> [AnkiPreparedCard] {
    guard !cardIds.isEmpty else { return [] }

    let infos: [AnkiCardInfo] = try await invoke("cardsInfo", params: CardsInfoParams(cards: cardIds))
    var prepared: [AnkiPreparedCard] = []

    for info in infos {
      var question = info.question ?? ""
      var answer = info.answer ?? ""
      var audioMap: [String: String] = [:]

      question = await inlineImages(in: question)
      answer = await inlineImages(in: answer)

      let fieldSounds = soundsFromFields(info.fields)
      let inlineSounds = soundNames(in: question + " " + answer)
      let allSounds = Array(Set(fieldSounds + inlineSounds))

      for name in allSounds {
        do {
          if let base64 = try await retrieveMediaFile(name), !base64.isEmpty {
            audioMap[name] = "data:\(MimeTypes.mimeType(for: name));base64,\(base64)"
          }
        } catch {
          continue
        }
      }

      question = substituteAudio(in: question, fieldSounds: fieldSounds, audioMap: audioMap)
      answer = substituteAudio(in: answer, fieldSounds: fieldSounds, audioMap: audioMap)

      question = question.replacingMatches(pattern: ankiTtsPattern) { _, _ in "" }
      answer = answer.replacingMatches(pattern: ankiTtsPattern) { _, _ in "" }

      prepared.append(
        AnkiPreparedCard(
          cardId: info.cardId,
          question: question,
          answer: answer,
          css: info.css ?? "",
          audioMap: audioMap
        )
      )
    }

    return prepared
  }

  public func answerCards(_ answers: [ReviewAnswer]) async throws -> Bool {
    guard !answers.isEmpty else { return true }
    let result: AnswerCardsResult = try await invoke(
      "answerCards",
      params: AnswerCardsParams(answers: answers)
    )
    return result.isSuccessful
  }

  @discardableResult
  public func guiDeckBrowser() async -> Bool {
    do {
      let _: EmptyResult = try await invoke("guiDeckBrowser", params: EmptyParams())
      return true
    } catch {
      return false
    }
  }

  public static func escapedDeckName(_ deckName: String) -> String {
    deckName
      .replacingOccurrences(of: #"\"#, with: #"\\\"#)
      .replacingOccurrences(of: #"""#, with: #"\""#)
  }

  private func invoke<Result: Decodable, Params: Encodable>(
    _ action: String,
    params: Params
  ) async throws -> Result {
    var request = URLRequest(url: endpoint)
    request.httpMethod = "POST"
    request.timeoutInterval = timeoutSeconds
    request.httpBody = try encoder.encode(AnkiRequest(action: action, version: 6, params: params))

    do {
      let (data, response) = try await session.data(for: request)
      guard let http = response as? HTTPURLResponse,
        (200..<300).contains(http.statusCode)
      else {
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        throw AnkiConnectError.unavailable("HTTP \(status)")
      }

      let body = try decoder.decode(AnkiResponse<Result>.self, from: data)
      if let error = body.error, !error.isEmpty {
        throw AnkiConnectError.rpc(error)
      }
      guard let result = body.result else {
        throw AnkiConnectError.invalidResponse
      }
      return result
    } catch let error as AnkiConnectError {
      throw error
    } catch {
      throw AnkiConnectError.unavailable(error.localizedDescription)
    }
  }

  private func retrieveMediaFile(_ filename: String) async throws -> String? {
    let result: MediaFileResult = try await invoke(
      "retrieveMediaFile",
      params: RetrieveMediaParams(filename: filename)
    )
    switch result {
    case .data(let value):
      return value
    case .missing:
      return nil
    }
  }

  private func soundsFromFields(_ fields: [String: AnkiField]?) -> [String] {
    guard let fields else { return [] }
    return fields.values
      .sorted { ($0.order ?? 0) < ($1.order ?? 0) }
      .flatMap { soundNames(in: $0.value) }
  }

  private func soundNames(in html: String) -> [String] {
    html.matches(pattern: soundTagPattern).compactMap { html.capture(1, in: $0) }
  }

  private func inlineImages(in html: String) async -> String {
    var output = html
    let matches = html.matches(pattern: imageSourcePattern, options: [.caseInsensitive])

    for match in matches.reversed() {
      guard let fullRange = Range(match.range, in: html),
        let outputRange = Range(match.range, in: output),
        let src = html.capture(2, in: match)
      else {
        continue
      }
      guard !src.hasPrefix("data:"), !src.hasPrefix("http://"), !src.hasPrefix("https://") else {
        continue
      }

      do {
        if let base64 = try await retrieveMediaFile(src), !base64.isEmpty {
          let originalTag = String(html[fullRange])
          let dataUri = "data:\(MimeTypes.mimeType(for: src));base64,\(base64)"
          output.replaceSubrange(outputRange, with: originalTag.replacingOccurrences(of: src, with: dataUri))
        } else {
          output.replaceSubrange(outputRange, with: "")
        }
      } catch {
        output.replaceSubrange(outputRange, with: "")
      }
    }

    return output
  }

  private func substituteAudio(
    in html: String,
    fieldSounds: [String],
    audioMap: [String: String]
  ) -> String {
    let questionPlayCount = html.matches(pattern: #"\[anki:play:q:\d+\]"#).count
    let withAnkiPlay = html.replacingMatches(pattern: ankiPlayPattern) { match, _ in
      guard let side = html.capture(1, in: match),
        let indexText = html.capture(2, in: match),
        let index = Int(indexText)
      else {
        return ""
      }
      let offset = side == "a" ? questionPlayCount : 0
      let soundIndex = offset + index
      guard fieldSounds.indices.contains(soundIndex),
        let src = audioMap[fieldSounds[soundIndex]]
      else {
        return ""
      }
      return audioElement(src: src)
    }

    return withAnkiPlay.replacingMatches(pattern: soundTagPattern) { match, _ in
      guard let name = withAnkiPlay.capture(1, in: match),
        let src = audioMap[name]
      else {
        return ""
      }
      return audioElement(src: src)
    }
  }

  private func audioElement(src: String) -> String {
    #"<span class="anki-audio" data-anki-audio><audio preload="auto" src="\#(src)"></audio></span>"#
  }
}

private struct EmptyResult: Decodable {}
