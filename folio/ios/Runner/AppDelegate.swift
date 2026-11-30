import UIKit
import AVFoundation
import background_fetch
import ActivityKit
import Flutter
import Security
import WebKit

@main
@objc class AppDelegate: FlutterAppDelegate {
    private var methodChannel: FlutterMethodChannel?
    private var accessibilityChannel: FlutterMethodChannel?

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        GeneratedPluginRegistrant.register(with: self)
        guard let controller = window?.rootViewController as? FlutterViewController else {
            fatalError("rootViewController is not type FlutterViewController")
        }
        methodChannel = FlutterMethodChannel(
            name: "app.zan1456.folio/liveactivity",
            binaryMessenger: controller as! FlutterBinaryMessenger
        )
        methodChannel?.setMethodCallHandler({ [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) -> Void in
            guard call.method == "createLiveActivity"
                || call.method == "endLiveActivity"
                || call.method == "updateLiveActivity"
                || call.method == "getCookies"
                || call.method == "keepAliveStart"
                || call.method == "keepAliveStop"
            else {
                result(FlutterMethodNotImplemented)
                return
            }
            self?.handleMethodCall(call, result: result)
        })

        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("LiveActivityDismissed"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            let deviceId = self?.getOrCreateDeviceId() ?? ""
            self?.methodChannel?.invokeMethod("liveActivityDismissed", arguments: [
                "deviceId": deviceId,
            ])
        }

        // Üveg theme: Flutter doesn't expose "Reduce Transparency", so report
        // it (and its changes) to Dart (lib/helpers/reduce_transparency.dart).
        accessibilityChannel = FlutterMethodChannel(
            name: "app.zan1456.folio/accessibility",
            binaryMessenger: controller as! FlutterBinaryMessenger
        )
        accessibilityChannel?.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
            if call.method == "reduceTransparency" {
                result(UIAccessibility.isReduceTransparencyEnabled)
            } else {
                result(FlutterMethodNotImplemented)
            }
        }
        NotificationCenter.default.addObserver(
            forName: UIAccessibility.reduceTransparencyStatusDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.accessibilityChannel?.invokeMethod(
                "reduceTransparencyChanged",
                arguments: UIAccessibility.isReduceTransparencyEnabled
            )
        }

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    override func applicationWillTerminate(_ application: UIApplication) {
        if #available(iOS 16.2, *) {
            LiveActivityManager.stop()
        }
    }

    private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        if call.method == "createLiveActivity" {
            guard let args = call.arguments as? [String: Any] else {
                result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid iOS arguments received", details: nil))
                return
            }
            lessonDataDictionary = args
            globalLessonData = LessonData(from: lessonDataDictionary)
            print("swift: megkapott flutter adatok:", lessonDataDictionary)
            print("Live Activity bekapcsolva az eszközön:", checkLiveActivityFeatureAvailable())

            guard checkLiveActivityFeatureAvailable() else {
                result(nil)
                return
            }

            if #available(iOS 16.2, *) {
                LiveActivityManager.create { success in
                    let deviceId = self.getOrCreateDeviceId()
                    let bundleId = Bundle.main.bundleIdentifier ?? ""
                    result([
                        "success": success,
                        "deviceId": deviceId,
                        "bundleId": bundleId,
                    ])
                }
            } else {
                result(nil)
            }

        } else if call.method == "updateLiveActivity" {
            guard let args = call.arguments as? [String: Any] else {
                result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid iOS arguments received", details: nil))
                return
            }
            lessonDataDictionary = args
            globalLessonData = LessonData(from: lessonDataDictionary)
            if #available(iOS 16.2, *) {
                LiveActivityManager.update()
            }
            result(nil)

        } else if call.method == "endLiveActivity" {
            if #available(iOS 16.2, *) {
                LiveActivityManager.stop()
            }
            result(nil)
        } else if call.method == "keepAliveStart" {
            result(SilentKeepAlive.shared.start())
        } else if call.method == "keepAliveStop" {
            SilentKeepAlive.shared.stop()
            result(nil)
        } else if call.method == "getCookies" {
            guard let args = call.arguments as? [String: Any],
                  let urlString = args["url"] as? String else {
                result("")
                return
            }
            if #available(iOS 11.0, *) {
                WKWebsiteDataStore.default().httpCookieStore.getAllCookies { cookies in
                    let host = URL(string: urlString)?.host ?? ""
                    let filtered = cookies.filter { cookie in
                        let d = cookie.domain.hasPrefix(".") ? String(cookie.domain.dropFirst()) : cookie.domain
                        return host.hasSuffix(d) || d.hasSuffix(host)
                    }
                    let cookieString = filtered.map { "\($0.name)=\($0.value)" }.joined(separator: "; ")
                    result(cookieString)
                }
            } else {
                result("")
            }
        }
    }

    private func getOrCreateDeviceId() -> String {
        let keychainKey = "refilc.live.device_id"
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: keychainKey,
            kSecReturnData as String:  true,
            kSecMatchLimit as String:  kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        if SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
           let data = item as? Data,
           let existingId = String(data: data, encoding: .utf8) {
            return existingId
        }
        let newId = UUID().uuidString
        let addQuery: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: keychainKey,
            kSecValueData as String:   newId.data(using: .utf8)!,
        ]
        SecItemAdd(addQuery as CFDictionary, nil)
        return newId
    }

    private func checkLiveActivityFeatureAvailable() -> Bool {
        if #available(iOS 16.2, *) {
            return ActivityAuthorizationInfo().areActivitiesEnabled
        }
        return false
    }
}

/// Optional "keep the Live Activity fresh" mode (Settings, off by default).
///
/// Without push, iOS suspends Tinta soon after it goes to the background, so
/// the Live Activity stops advancing. While this plays silence (audio
/// background mode), the app keeps running and its 5-second Dart timer keeps
/// updating the card. It mixes with other audio, so music is not paused.
/// Costs battery, which the switch warns about; the app stops it when the
/// school day's Live Activity ends.
final class SilentKeepAlive {
    static let shared = SilentKeepAlive()

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var running = false
    private var observers: [NSObjectProtocol] = []

    private init() {}

    /// Returns true if the silence is playing.
    func start() -> Bool {
        if running { return true }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            let format = engine.mainMixerNode.outputFormat(forBus: 0)
            if engine.attachedNodes.contains(player) == false {
                engine.attach(player)
                engine.connect(player, to: engine.mainMixerNode, format: format)
            }
            // One second of zeros, looped.
            guard let buffer = AVAudioPCMBuffer(
                pcmFormat: format,
                frameCapacity: AVAudioFrameCount(max(format.sampleRate, 8017))
            ) else { return false }
            buffer.frameLength = buffer.frameCapacity
            engine.mainMixerNode.outputVolume = 0

            try engine.start()
            player.scheduleBuffer(buffer, at: nil, options: .loops)
            player.play()
            running = true
            observe()
            return true
        } catch {
            print("SilentKeepAlive: start failed: \(error)")
            stop()
            return false
        }
    }

    func stop() {
        for o in observers { NotificationCenter.default.removeObserver(o) }
        observers.removeAll()
        player.stop()
        engine.stop()
        running = false
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    /// A phone call or a route change stops the engine; start it again
    /// afterwards.
    private func observe() {
        let center = NotificationCenter.default
        let restart: (Notification) -> Void = { [weak self] _ in
            guard let self = self, self.running else { return }
            self.running = false
            self.player.stop()
            self.engine.stop()
            _ = self.start()
        }
        observers.append(center.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { note in
            let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            if raw == AVAudioSession.InterruptionType.ended.rawValue { restart(note) }
        })
        observers.append(center.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main,
            using: restart
        ))
    }
}
