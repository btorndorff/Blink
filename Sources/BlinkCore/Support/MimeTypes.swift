import Foundation

public enum MimeTypes {
  public static func mimeType(for filename: String) -> String {
    let ext = URL(fileURLWithPath: filename).pathExtension.lowercased()

    switch ext {
    case "png":
      return "image/png"
    case "jpg", "jpeg":
      return "image/jpeg"
    case "gif":
      return "image/gif"
    case "webp":
      return "image/webp"
    case "svg":
      return "image/svg+xml"
    case "bmp":
      return "image/bmp"
    case "mp3":
      return "audio/mpeg"
    case "ogg", "oga", "opus":
      return "audio/ogg"
    case "wav":
      return "audio/wav"
    case "m4a":
      return "audio/mp4"
    case "aac":
      return "audio/aac"
    case "flac":
      return "audio/flac"
    case "webm":
      return "audio/webm"
    default:
      return "application/octet-stream"
    }
  }
}
