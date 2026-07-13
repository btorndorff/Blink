import AVFoundation
import Foundation

struct MeetingActivitySnapshot: Equatable {
  var isCameraInUse: Bool
  var isMicrophoneInUse: Bool

  var isActive: Bool {
    isCameraInUse || isMicrophoneInUse
  }

  var statusText: String {
    switch (isCameraInUse, isMicrophoneInUse) {
    case (true, true):
      return "Camera and microphone active"
    case (true, false):
      return "Camera active"
    case (false, true):
      return "Microphone active"
    case (false, false):
      return "Camera and microphone idle"
    }
  }
}

struct MeetingActivityMonitor {
  func snapshot() -> MeetingActivitySnapshot {
    MeetingActivitySnapshot(
      isCameraInUse: isAnyCameraInUse(),
      isMicrophoneInUse: isDefaultDeviceInUse(for: .audio)
    )
  }

  private func isAnyCameraInUse() -> Bool {
    var deviceTypes: [AVCaptureDevice.DeviceType] = [.builtInWideAngleCamera]
    if #available(macOS 14.0, *) {
      deviceTypes.append(.external)
    }

    return AVCaptureDevice.DiscoverySession(
      deviceTypes: deviceTypes,
      mediaType: .video,
      position: .unspecified
    )
    .devices
    .contains(where: isDeviceInUse)
  }

  private func isDefaultDeviceInUse(for mediaType: AVMediaType) -> Bool {
    guard let device = AVCaptureDevice.default(for: mediaType) else { return false }
    return isDeviceInUse(device)
  }

  private func isDeviceInUse(_ device: AVCaptureDevice) -> Bool {
    device.isConnected && device.isInUseByAnotherApplication
  }
}
