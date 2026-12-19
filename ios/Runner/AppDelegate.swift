import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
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

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
