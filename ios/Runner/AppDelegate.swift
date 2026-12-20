import AVFoundation
import CoreVideo
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let lyricsVideo = BeatBossLyricsVideoEncoder()
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = registrar(forPlugin: "BeatBossPrivateVideo") {
      let channel = FlutterMethodChannel(
        name: "com.beatboss.app/private_video", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        if call.method == "discardPickerCopy" {
          if let path = call.arguments as? String {
            let source = URL(fileURLWithPath: path).resolvingSymlinksInPath()
            let scratch = FileManager.default.temporaryDirectory.resolvingSymlinksInPath()
            if source.path.hasPrefix(scratch.path + "/"),
               (try? source.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true {
              try? FileManager.default.removeItem(at: source)
            }
          }
          result(nil)
          return
        }
        guard call.method == "directory" else {
          result(FlutterMethodNotImplemented)
          return
        }
        do {
          let support = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask,
            appropriateFor: nil, create: true)
          var directory = support.appendingPathComponent("PrivateVideoBackdrops", isDirectory: true)
          try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
          var values = URLResourceValues()
          values.isExcludedFromBackup = true
          try directory.setResourceValues(values)
          result(directory.path)
        } catch {
          result(FlutterError(code: "storage_unavailable", message: "Private video storage is unavailable.", details: nil))
        }
      }
    }

    if let registrar = registrar(forPlugin: "BeatBossAppIcons") {
      let channel = FlutterMethodChannel(name: "com.beatboss.app/icons",
                                         binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { call, result in
        DispatchQueue.main.async {
          let app = UIApplication.shared
          switch call.method {
          case "state":
            result(["supported": app.supportsAlternateIcons,
                    "active": app.alternateIconName.map { $0 as Any } ?? NSNull()])
          case "set":
            guard app.supportsAlternateIcons else {
              result(FlutterError(code: "unsupported", message: nil, details: nil))
              return
            }
            let name = call.arguments as? String
            let iPhoneIcons = Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any]
            let iPadIcons = Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons~ipad") as? [String: Any]
            let iphoneAlternates = iPhoneIcons?["CFBundleAlternateIcons"] as? [String: Any] ?? [:]
            let ipadAlternates = iPadIcons?["CFBundleAlternateIcons"] as? [String: Any] ?? [:]
            guard call.arguments == nil || call.arguments is NSNull ||
                  name.map({ iphoneAlternates[$0] != nil || ipadAlternates[$0] != nil }) == true else {
              result(FlutterError(code: "unknown_icon", message: nil, details: nil))
              return
            }
            if app.alternateIconName == name { result(nil); return }
            app.setAlternateIconName(name) { error in
              DispatchQueue.main.async {
                if let error = error {
                  result(FlutterError(code: "change_failed",
                                      message: error.localizedDescription, details: nil))
                } else {
                  result(nil)
                }
              }
            }
          default:
            result(FlutterMethodNotImplemented)
          }
        }
      }
    }

    if let registrar = registrar(forPlugin: "BeatBossLyricsVideo") {
      let channel = FlutterMethodChannel(name: "com.beatboss.app/video_export",
                                         binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { [weak self] call, result in
        self?.lyricsVideo.handle(call, result: result)
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

/// Writes captured Flutter frames with the system H.264 encoder. Audio is
/// inserted separately so title, font and backdrop never depend on AV text layout.
private final class BeatBossLyricsVideoEncoder {
  private let queue = DispatchQueue(label: "com.beatboss.lyrics-video", qos: .userInitiated)
  private var job: Job?

  private struct ExportError: LocalizedError {
    let reason: String
    init(_ reason: String) { self.reason = reason }
    var errorDescription: String? { return reason }
  }

  private final class Job {
    let writer: AVAssetWriter
    let input: AVAssetWriterInput
    let adaptor: AVAssetWriterInputPixelBufferAdaptor
    let silent: URL
    let output: URL
    let audio: URL
    let width: Int
    let sourceWidth: Int
    let height: Int
    let sourceHeight: Int
    let rate: Int32
    let frameCount: Int
    let start: CMTime
    let duration: CMTime
    var last: CVPixelBuffer?
    var index = 0

    init(_ args: [String: Any]) throws {
      guard let w = args["width"] as? Int, (2...2160).contains(w),
            let h = args["height"] as? Int, (2...2160).contains(h),
            let fps = args["fps"] as? Int, (1...60).contains(fps),
            let count = args["frameCount"] as? Int, (1...(fps * 120 + 1)).contains(count),
            let startMs = args["startMs"] as? Int, startMs >= 0,
            let durationMs = args["durationMs"] as? Int, (1...120000).contains(durationMs),
            let audioPath = args["audioPath"] as? String,
            let outputPath = args["outputPath"] as? String,
            let bitRate = args["bitRate"] as? Int, (100_000...12_000_000).contains(bitRate)
      else { throw ExportError("Invalid video settings.") }
      audio = URL(fileURLWithPath: audioPath)
      output = URL(fileURLWithPath: outputPath).standardizedFileURL
      guard output.path.hasPrefix(NSHomeDirectory() + "/"), output.pathExtension == "mp4",
            !FileManager.default.fileExists(atPath: output.path),
            FileManager.default.fileExists(atPath: audio.path)
      else { throw ExportError("Audio or video location is unavailable.") }

      width = w - w % 2
      height = h - h % 2
      sourceWidth = w
      sourceHeight = h
      rate = Int32(fps)
      frameCount = count
      start = CMTime(value: Int64(startMs), timescale: 1000)
      duration = CMTime(value: Int64(durationMs), timescale: 1000)
      silent = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString).appendingPathExtension("mp4")
      writer = try AVAssetWriter(outputURL: silent, fileType: .mp4)
      input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: width,
        AVVideoHeightKey: height,
        AVVideoCompressionPropertiesKey: [
          AVVideoAverageBitRateKey: bitRate, AVVideoExpectedSourceFrameRateKey: fps,
        ],
      ])
      input.expectsMediaDataInRealTime = false
      adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input,
        sourcePixelBufferAttributes: [
          kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
          kCVPixelBufferWidthKey as String: width,
          kCVPixelBufferHeightKey as String: height,
          kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](),
        ])
      guard writer.canAdd(input) else { throw ExportError("H.264 encoder unavailable.") }
      writer.add(input)
      guard writer.startWriting() else {
        try? FileManager.default.removeItem(at: silent)
        throw ExportError("Could not start the video encoder.")
      }
      writer.startSession(atSourceTime: .zero)
    }

    func pixelBuffer(_ data: Data) throws -> CVPixelBuffer {
      guard data.count == sourceWidth * sourceHeight * 4,
            let pool = adaptor.pixelBufferPool
      else { throw ExportError("Invalid video frame.") }
      var pixel: CVPixelBuffer?
      guard CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &pixel) == kCVReturnSuccess,
            let pixel = pixel else { throw ExportError("Could not allocate a video frame.") }
      CVPixelBufferLockBaseAddress(pixel, [])
      defer { CVPixelBufferUnlockBaseAddress(pixel, []) }
      guard let dest = CVPixelBufferGetBaseAddress(pixel)?.assumingMemoryBound(to: UInt8.self)
      else { throw ExportError("Could not map a video frame.") }
      let stride = CVPixelBufferGetBytesPerRow(pixel)
      data.withUnsafeBytes { raw in
        guard let src = raw.bindMemory(to: UInt8.self).baseAddress else { return }
        for y in 0..<height {
          let row = dest.advanced(by: y * stride)
          let origin = src.advanced(by: y * sourceWidth * 4)
          for x in 0..<width {
            let i = x * 4
            row[i] = origin[i + 2]
            row[i + 1] = origin[i + 1]
            row[i + 2] = origin[i]
            row[i + 3] = 255
          }
        }
      }
      return pixel
    }

    func append(_ buffer: CVPixelBuffer) throws {
      guard index < frameCount else { throw ExportError("Too many video frames.") }
      let deadline = DispatchTime.now().uptimeNanoseconds + 4_000_000_000
      while !input.isReadyForMoreMediaData {
        guard writer.status == .writing, DispatchTime.now().uptimeNanoseconds < deadline
        else { throw ExportError("The video encoder stopped accepting frames.") }
        Thread.sleep(forTimeInterval: 0.003)
      }
      guard adaptor.append(buffer, withPresentationTime: CMTime(value: Int64(index), timescale: rate))
      else { throw ExportError("Could not write a video frame.") }
      index += 1
      last = buffer
    }

    func cleanup(removeOutput: Bool) {
      try? FileManager.default.removeItem(at: silent)
      if removeOutput { try? FileManager.default.removeItem(at: output) }
    }
  }

  private func reply(_ result: @escaping FlutterResult, _ value: Any?) {
    DispatchQueue.main.async { result(value) }
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    queue.async {
      let args = call.arguments as? [String: Any] ?? [:]
      do {
        switch call.method {
        case "available": self.reply(result, true)
        case "startAnimated":
          guard self.job == nil else { throw ExportError("A video is already exporting.") }
          self.job = try Job(args)
          self.reply(result, nil)
        case "pushFrame":
          guard let job = self.job, let frame = args["rgba"] as? FlutterStandardTypedData
          else { throw ExportError("No active video frame.") }
          try job.append(job.pixelBuffer(frame.data))
          self.reply(result, nil)
        case "repeatFrame":
          guard let job = self.job, let last = job.last, let n = args["count"] as? Int,
                n > 0, n <= job.frameCount - job.index
          else { throw ExportError("No frame to repeat.") }
          for _ in 0..<n { try job.append(last) }
          self.reply(result, nil)
        case "finishAnimated":
          guard let job = self.job, job.index == job.frameCount
          else { throw ExportError("Video frames were incomplete.") }
          job.writer.endSession(atSourceTime: job.duration)
          job.input.markAsFinished()
          job.writer.finishWriting {
            self.queue.async {
              do {
                guard job.writer.status == .completed
                else { throw ExportError("Could not finish encoding the video.") }
                try self.mux(job, result: result)
              } catch { self.fail(job, result: result, error: error) }
            }
          }
        case "cancelAnimated":
          if let job = self.job {
            if job.writer.status == .writing { job.writer.cancelWriting() }
            job.cleanup(removeOutput: true)
            self.job = nil
          }
          self.reply(result, nil)
        default: self.reply(result, FlutterMethodNotImplemented)
        }
      } catch {
        self.reply(result, FlutterError(code: "video_export", message: error.localizedDescription, details: nil))
      }
    }
  }

  private func mux(_ job: Job, result: @escaping FlutterResult) throws {
    let video = AVURLAsset(url: job.silent)
    let audio = AVURLAsset(url: job.audio)
    let composition = AVMutableComposition()
    guard let sourceVideo = video.tracks(withMediaType: .video).first,
          let sourceAudio = audio.tracks(withMediaType: .audio).first,
          let outputVideo = composition.addMutableTrack(withMediaType: .video,
                                                        preferredTrackID: kCMPersistentTrackID_Invalid),
          let outputAudio = composition.addMutableTrack(withMediaType: .audio,
                                                        preferredTrackID: kCMPersistentTrackID_Invalid)
    else { throw ExportError("iOS could not read the track's audio format.") }
    let clipDuration = CMTimeMinimum(job.duration, sourceVideo.timeRange.duration)
    let audioStart = CMTimeAdd(sourceAudio.timeRange.start, job.start)
    let available = CMTimeSubtract(CMTimeRangeGetEnd(sourceAudio.timeRange), audioStart)
    guard clipDuration > .zero, available > .zero
    else { throw ExportError("The selected lyrics are beyond the audio duration.") }
    try outputVideo.insertTimeRange(CMTimeRange(start: sourceVideo.timeRange.start, duration: clipDuration),
                                    of: sourceVideo, at: .zero)
    try outputAudio.insertTimeRange(CMTimeRange(start: audioStart, duration: CMTimeMinimum(available, clipDuration)),
                                    of: sourceAudio, at: .zero)
    guard let session = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetHighestQuality)
    else { throw ExportError("Could not create an MP4 export.") }
    session.outputURL = job.output
    session.outputFileType = .mp4
    session.shouldOptimizeForNetworkUse = true
    session.exportAsynchronously {
      self.queue.async {
        guard session.status == .completed else {
          self.fail(job, result: result, error: ExportError("Could not add audio to the MP4."))
          return
        }
        job.cleanup(removeOutput: false)
        self.job = nil
        self.reply(result, job.output.path)
      }
    }
  }

  private func fail(_ job: Job, result: @escaping FlutterResult, error: Error) {
    job.cleanup(removeOutput: true)
    self.job = nil
    reply(result, FlutterError(code: "video_export", message: error.localizedDescription, details: nil))
  }
}
