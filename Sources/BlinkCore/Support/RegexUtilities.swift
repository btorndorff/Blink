import Foundation

extension String {
  func replacingMatches(
    pattern: String,
    options: NSRegularExpression.Options = [],
    using replacement: (NSTextCheckingResult, String) -> String
  ) -> String {
    guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else {
      return self
    }

    let original = self
    let nsRange = NSRange(original.startIndex..<original.endIndex, in: original)
    let matches = regex.matches(in: original, range: nsRange)
    var result = original

    for match in matches.reversed() {
      guard let wholeRange = Range(match.range, in: original),
        let resultRange = Range(match.range, in: result)
      else {
        continue
      }
      result.replaceSubrange(resultRange, with: replacement(match, String(original[wholeRange])))
    }

    return result
  }

  func matches(pattern: String, options: NSRegularExpression.Options = []) -> [NSTextCheckingResult] {
    guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else {
      return []
    }
    return regex.matches(in: self, range: NSRange(startIndex..<endIndex, in: self))
  }

  func capture(_ index: Int, in match: NSTextCheckingResult) -> String? {
    guard index < match.numberOfRanges,
      let range = Range(match.range(at: index), in: self)
    else {
      return nil
    }
    return String(self[range])
  }
}
