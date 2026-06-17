import Foundation

final class MockURLProtocol: URLProtocol {
  nonisolated(unsafe) static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?
  nonisolated(unsafe) static var requests: [URLRequest] = []

  override class func canInit(with request: URLRequest) -> Bool {
    true
  }

  override class func canonicalRequest(for request: URLRequest) -> URLRequest {
    request
  }

  override func startLoading() {
    Self.requests.append(request)
    do {
      guard let handler = Self.handler else {
        throw URLError(.badServerResponse)
      }
      let (response, data) = try handler(request)
      client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
      client?.urlProtocol(self, didLoad: data)
      client?.urlProtocolDidFinishLoading(self)
    } catch {
      client?.urlProtocol(self, didFailWithError: error)
    }
  }

  override func stopLoading() {}

  static func reset() {
    handler = nil
    requests = []
  }
}

func makeMockSession() -> URLSession {
  let configuration = URLSessionConfiguration.ephemeral
  configuration.protocolClasses = [MockURLProtocol.self]
  return URLSession(configuration: configuration)
}

func jsonResponse(_ object: Any, status: Int = 200) throws -> (HTTPURLResponse, Data) {
  let data = try JSONSerialization.data(withJSONObject: object)
  let response = HTTPURLResponse(
    url: URL(string: "http://127.0.0.1:8765")!,
    statusCode: status,
    httpVersion: nil,
    headerFields: ["Content-Type": "application/json"]
  )!
  return (response, data)
}

func requestBody(_ request: URLRequest) -> [String: Any] {
  let data =
    request.httpBodyStream.flatMap { stream -> Data? in
      stream.open()
      defer { stream.close() }
      var data = Data()
      let bufferSize = 1024
      let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
      defer { buffer.deallocate() }
      while stream.hasBytesAvailable {
        let count = stream.read(buffer, maxLength: bufferSize)
        if count <= 0 { break }
        data.append(buffer, count: count)
      }
      return data
    } ?? request.httpBody ?? Data()

  return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
}
