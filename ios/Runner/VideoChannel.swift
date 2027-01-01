import AVFoundation
import Flutter
import Photos

/// The `hadeeths/video` channel: makes a verse film out of the frames Flutter draws, with the phone's
/// own codecs. All of it runs on one queue of its own.
final class VideoChannel {
  private let channel: FlutterMethodChannel
  private let queue = DispatchQueue(label: "hadeeths.video", qos: .userInitiated)

  /// The film under way; touched on `queue` only.
  private var film: FilmWriter?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "hadeeths/video", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { return }
      self.queue.async {
        do {
          let known = try self.answer(call)
          DispatchQueue.main.async { result(known ? nil : FlutterMethodNotImplemented) }
        } catch {
          self.drop()
          DispatchQueue.main.async {
            result(FlutterError(code: "video", message: "\(error)", details: nil))
          }
        }
      }
    }
  }

  private func answer(_ call: FlutterMethodCall) throws -> Bool {
    let arguments = call.arguments as? [String: Any]
    func value<T>(_ name: String) throws -> T {
      guard let value = arguments?[name] as? T else { throw VideoError.badArguments }
      return value
    }
    switch call.method {
    case "decode":
      try VoiceDecoder.decode(from: value("from"), to: value("to"))
    case "start":
      drop()
      film = try FilmWriter(
        path: value("path"), width: value("width"), height: value("height"), fps: value("fps"),
        voice: arguments?["audio"] as? String)
    case "add":
      guard let film = film, let frame = call.arguments as? FlutterStandardTypedData else {
        throw VideoError.badArguments
      }
      try film.add(frame.data)
    case "finish":
      guard let film = film else { throw VideoError.badArguments }
      try film.finish()
      self.film = nil
    case "cancel":
      drop()
    case "save":
      try FilmGallery.save(path: value("path"))
    default:
      return false
    }
    return true
  }

  /// Gives up on the film under way and removes its file.
  private func drop() {
    film?.abandon()
    film = nil
  }
}

/// Adds a finished film to the user's photos. iOS asks them the first time; the app never sees what
/// else is there.
enum FilmGallery {
  static func save(path: String) throws {
    let asked = DispatchSemaphore(value: 0)
    var allowed = false
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      allowed = status == .authorized || status == .limited
      asked.signal()
    }
    asked.wait()
    guard allowed else { throw VideoError.failed("photos not allowed") }
    try PHPhotoLibrary.shared().performChangesAndWait {
      PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: URL(fileURLWithPath: path))
    }
  }
}

enum VideoError: Error {
  case badArguments
  case noSound
  case wrongSize
  case failed(String)
}

/// Turns a recording into WAV: one channel, 16 bits, 44,100 samples a second.
enum VoiceDecoder {
  private static let rate = 44_100

  static func decode(from: String, to: String) throws {
    let asset = AVURLAsset(
      url: URL(fileURLWithPath: from), options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
    guard let track = asset.tracks(withMediaType: .audio).first else { throw VideoError.noSound }
    let reader = try AVAssetReader(asset: asset)
    let output = AVAssetReaderTrackOutput(
      track: track,
      outputSettings: [
        AVFormatIDKey: kAudioFormatLinearPCM,
        AVSampleRateKey: rate,
        AVNumberOfChannelsKey: 1,
        AVLinearPCMBitDepthKey: 16,
        AVLinearPCMIsFloatKey: false,
        AVLinearPCMIsBigEndianKey: false,
        AVLinearPCMIsNonInterleaved: false,
      ])
    reader.add(output)
    guard reader.startReading() else {
      throw VideoError.failed(String(describing: reader.error))
    }
    var samples = Data()
    while let buffer = output.copyNextSampleBuffer() {
      guard let block = CMSampleBufferGetDataBuffer(buffer) else { continue }
      let size = CMBlockBufferGetDataLength(block)
      if size == 0 { continue }
      var bytes = Data(count: size)
      let status = bytes.withUnsafeMutableBytes { raw in
        CMBlockBufferCopyDataBytes(
          block, atOffset: 0, dataLength: size, destination: raw.baseAddress!)
      }
      guard status == kCMBlockBufferNoErr else { throw VideoError.failed("copy \(status)") }
      samples.append(bytes)
    }
    guard reader.status == .completed, !samples.isEmpty else {
      throw VideoError.failed(String(describing: reader.error))
    }
    var file = header(samples: samples.count / 2)
    file.append(samples)
    try file.write(to: URL(fileURLWithPath: to))
  }

  private static func header(samples: Int) -> Data {
    var data = Data()
    func tag(_ text: String) { data.append(contentsOf: Array(text.utf8)) }
    func number<T: FixedWidthInteger>(_ value: T) {
      withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) }
    }
    tag("RIFF")
    number(UInt32(36 + samples * 2))
    tag("WAVE")
    tag("fmt ")
    number(UInt32(16))
    number(UInt16(1))
    number(UInt16(1))
    number(UInt32(rate))
    number(UInt32(rate * 2))
    number(UInt16(2))
    number(UInt16(16))
    tag("data")
    number(UInt32(samples * 2))
    return data
  }
}

/// Writes one MP4: H.264 from RGBA frames, and AAC from a WAV file.
final class FilmWriter {
  private let url: URL
  private let width: Int
  private let height: Int
  private let fps: Int32
  private let writer: AVAssetWriter
  private let video: AVAssetWriterInput
  private let adaptor: AVAssetWriterInputPixelBufferAdaptor
  private var frames: Int64 = 0

  private var sound: AVAssetWriterInput?
  private var soundReader: AVAssetReader?
  private var soundOutput: AVAssetReaderTrackOutput?
  private let soundDone = DispatchSemaphore(value: 0)

  init(path: String, width: Int, height: Int, fps: Int, voice: String?) throws {
    url = URL(fileURLWithPath: path)
    self.width = width
    self.height = height
    self.fps = Int32(fps)
    try? FileManager.default.removeItem(at: url)
    writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    writer.shouldOptimizeForNetworkUse = true
    video = AVAssetWriterInput(
      mediaType: .video,
      outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: width,
        AVVideoHeightKey: height,
        AVVideoCompressionPropertiesKey: [
          // 8 Mbit/s for 1080p, and less for less.
          AVVideoAverageBitRateKey: width * height * 8_000_000 / (1080 * 1920),
          AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
          AVVideoMaxKeyFrameIntervalKey: fps * 2,
        ],
      ])
    video.expectsMediaDataInRealTime = false
    adaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: video,
      sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: width,
        kCVPixelBufferHeightKey as String: height,
      ])
    writer.add(video)
    if let voice = voice { try prepare(voice: voice) }
    guard writer.startWriting() else {
      throw VideoError.failed(String(describing: writer.error))
    }
    writer.startSession(atSourceTime: .zero)
    feedSound()
  }

  private func prepare(voice: String) throws {
    let asset = AVURLAsset(url: URL(fileURLWithPath: voice))
    guard let track = asset.tracks(withMediaType: .audio).first else { throw VideoError.noSound }
    let reader = try AVAssetReader(asset: asset)
    let output = AVAssetReaderTrackOutput(
      track: track, outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM])
    reader.add(output)
    let input = AVAssetWriterInput(
      mediaType: .audio,
      outputSettings: [
        AVFormatIDKey: kAudioFormatMPEG4AAC,
        AVSampleRateKey: 44_100,
        AVNumberOfChannelsKey: 1,
        AVEncoderBitRateKey: 96_000,
      ])
    input.expectsMediaDataInRealTime = false
    writer.add(input)
    guard reader.startReading() else {
      throw VideoError.failed(String(describing: reader.error))
    }
    sound = input
    soundReader = reader
    soundOutput = output
  }

  /// The writer takes the sound beside the picture, as it needs it.
  private func feedSound() {
    guard let input = sound, let output = soundOutput else { return }
    var done = false
    input.requestMediaDataWhenReady(on: DispatchQueue(label: "hadeeths.video.sound")) {
      [soundDone] in
      while input.isReadyForMoreMediaData && !done {
        if let buffer = output.copyNextSampleBuffer(), input.append(buffer) { continue }
        done = true
        input.markAsFinished()
        soundDone.signal()
      }
    }
  }

  func add(_ rgba: Data) throws {
    guard rgba.count == width * height * 4 else { throw VideoError.wrongSize }
    // Holds the next frame back until this one can be taken.
    var waited = 0
    while !video.isReadyForMoreMediaData {
      guard writer.status == .writing, waited < 5_000 else {
        throw VideoError.failed(String(describing: writer.error))
      }
      usleep(2_000)
      waited += 1
    }
    try autoreleasepool {
      guard let pool = adaptor.pixelBufferPool else { throw VideoError.failed("no buffers") }
      var made: CVPixelBuffer?
      CVPixelBufferPoolCreatePixelBuffer(nil, pool, &made)
      guard let buffer = made else { throw VideoError.failed("no buffer") }
      CVPixelBufferLockBaseAddress(buffer, [])
      defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
      copy(rgba, to: buffer)
      let time = CMTime(value: frames, timescale: fps)
      guard adaptor.append(buffer, withPresentationTime: time) else {
        throw VideoError.failed(String(describing: writer.error))
      }
      frames += 1
    }
  }

  /// RGBA to BGRA, row by row.
  private func copy(_ rgba: Data, to buffer: CVPixelBuffer) {
    let stride = CVPixelBufferGetBytesPerRow(buffer)
    guard let base = CVPixelBufferGetBaseAddress(buffer) else { return }
    rgba.withUnsafeBytes { raw in
      for y in 0..<height {
        let from = raw.baseAddress!.advanced(by: y * width * 4)
          .assumingMemoryBound(to: UInt32.self)
        let to = base.advanced(by: y * stride).assumingMemoryBound(to: UInt32.self)
        for x in 0..<width {
          let p = UInt32(littleEndian: from[x])
          to[x] =
            ((p & 0xFF00_FF00) | ((p & 0x0000_00FF) << 16) | ((p & 0x00FF_0000) >> 16)).littleEndian
        }
      }
    }
  }

  func finish() throws {
    video.markAsFinished()
    if sound != nil { _ = soundDone.wait(timeout: .now() + 30) }
    writer.endSession(atSourceTime: CMTime(value: frames, timescale: fps))
    let written = DispatchSemaphore(value: 0)
    writer.finishWriting { written.signal() }
    written.wait()
    guard writer.status == .completed else {
      throw VideoError.failed(String(describing: writer.error))
    }
  }

  func abandon() {
    soundReader?.cancelReading()
    if writer.status == .writing { writer.cancelWriting() }
    try? FileManager.default.removeItem(at: url)
  }
}
