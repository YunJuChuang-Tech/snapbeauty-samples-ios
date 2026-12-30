import Foundation
import SwiftUI
import UIKit

/// Lightweight, zero-third-party-SDK, privacy-compliant Umami telemetry strictly for the official
/// SnapBeauty iOS Demo / Sample App shell. Never ship inside SnapBeautySDK.
final class DemoAnalytics {
    static let shared = DemoAnalytics()

    static let privacyNotice =
        "本体验包仅上报匿名功能体验与帧率分桶统计（不含设备唯一标识与画面数据），正式交付的 SDK 不含任何统计上报"

    private let endpoint = URL(string: "https://snapbeauty.cn/u/api/send")!
    private let websiteId = "5e7082a6-7119-4919-8d16-dcdba90da963"
    private let hostname = "www.snapbeauty.cn"
    private let platform = "ios"
    private let virtualUrl = "/demo-app/ios"
    private let appVersion = "1.4.8"
    private let utmCampaign = "demo_v148"
    private let enabledKey = "snapbeauty_demo_analytics_enabled"
    private let perfWindowSec: TimeInterval = 5.0

    private let queue = DispatchQueue(label: "ai.snapbeauty.demo.analytics", qos: .background)
    private let stateLock = NSLock()
    private let session: URLSession
    private let sessionStart = ProcessInfo.processInfo.systemUptime
    private let screenDim: String
    private let osMajor: String
    private let isReleaseBuild: Bool

    private var userEnabled: Bool
    private var forceUploadForTesting = false
    private var launchReported = false
    private var cameraReported = false
    private var depthReported = false
    private var triedModules = Set<String>()

    // Perf sampling state (touched inside perfLock only, minimal overhead)
    private let perfLock = NSLock()
    private var perfReportsSent = 0
    private var perfHeavyTriggered = false
    private var perfWindowStart: TimeInterval = 0
    private var perfFrameCount = 0
    private var perfFrameMsSum: Double = 0

    private init() {
        #if DEBUG
        self.isReleaseBuild = false
        #else
        self.isReleaseBuild = true
        #endif

        let defaults = UserDefaults.standard
        if defaults.object(forKey: enabledKey) == nil {
            self.userEnabled = true
        } else {
            self.userEnabled = defaults.bool(forKey: enabledKey)
        }

        let bounds = UIScreen.main.bounds
        self.screenDim = "\(Int(bounds.width.rounded()))x\(Int(bounds.height.rounded()))"
        self.osMajor = "\(ProcessInfo.processInfo.operatingSystemVersion.majorVersion)"

        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 3.0
        config.timeoutIntervalForResource = 3.0
        config.waitsForConnectivity = false
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.session = URLSession(configuration: config)
    }

    var isEnabled: Bool {
        get { stateLock.withLock { userEnabled } }
        set {
            stateLock.withLock { userEnabled = newValue }
            UserDefaults.standard.set(newValue, forKey: enabledKey)
        }
    }

    func setForceUploadForTesting(_ enabled: Bool) {
        stateLock.withLock { forceUploadForTesting = enabled }
    }

    func trackAppLaunch() {
        let shouldSend = stateLock.withLock { () -> Bool in
            guard !launchReported else { return false }
            launchReported = true
            return true
        }
        guard shouldSend else { return }
        sendEvent(name: "demo_app_launch", data: [
            "platform": platform,
            "app_version": appVersion,
            "os_major": osMajor,
            "lang": currentLang()
        ])
    }

    func trackCameraReady(status: String, errorCode: String, width: Int, height: Int) {
        let shouldSend = stateLock.withLock { () -> Bool in
            guard !cameraReported else { return false }
            cameraReported = true
            return true
        }
        guard shouldSend else { return }
        sendEvent(name: "demo_camera_ready", data: [
            "platform": platform,
            "status": status,
            "error_code": errorCode.isEmpty ? "none" : errorCode,
            "resolution": resolutionBucket(width: width, height: height)
        ])
    }

    func trackFeatureTry(module: String, preset: String = "default") {
        let cleanModule = module.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanModule.isEmpty else { return }
        let inserted = stateLock.withLock { triedModules.insert(cleanModule).inserted }
        guard inserted else { return }

        if cleanModule == "avatar_3d" || cleanModule == "segmentation" ||
            cleanModule == "sticker" || cleanModule == "gesture" || cleanModule == "multi_face" {
            perfLock.withLock {
                if !perfHeavyTriggered && perfReportsSent == 1 {
                    perfHeavyTriggered = true
                    perfWindowStart = 0
                    perfFrameCount = 0
                    perfFrameMsSum = 0
                }
            }
        }

        sendEvent(name: "demo_feature_try", data: [
            "platform": platform,
            "module": cleanModule,
            "preset": preset.isEmpty ? "default" : preset
        ])
    }

    func recordFrameSample(processMs: Double, activeModulesCount: Int) {
        let now = ProcessInfo.processInfo.systemUptime
        var payloadToSend: [String: Any]?
        perfLock.withLock {
            if perfReportsSent >= 2 { return }
            if perfReportsSent == 1 && !perfHeavyTriggered { return }
            if perfWindowStart == 0 {
                perfWindowStart = now
                perfFrameCount = 1
                perfFrameMsSum = max(0, processMs)
                return
            }
            perfFrameCount += 1
            perfFrameMsSum += max(0, processMs)
            let elapsed = now - perfWindowStart
            guard elapsed >= perfWindowSec && perfFrameCount >= 10 else { return }

            let fps = Double(perfFrameCount) / max(elapsed, 0.001)
            let avgMs = perfFrameMsSum / Double(perfFrameCount)
            perfReportsSent += 1
            perfWindowStart = 0
            perfFrameCount = 0
            perfFrameMsSum = 0
            payloadToSend = [
                "platform": platform,
                "fps_bucket": fpsBucket(fps),
                "frame_ms_bucket": frameMsBucket(avgMs),
                "active_modules_count": max(0, activeModulesCount)
            ]
        }
        if let data = payloadToSend {
            sendEvent(name: "demo_perf_bucket", data: data)
        }
    }

    func trackSessionDepth() {
        let (shouldSend, count) = stateLock.withLock { () -> (Bool, Int) in
            guard !depthReported else { return (false, 0) }
            depthReported = true
            return (true, triedModules.count)
        }
        guard shouldSend else { return }
        let staySec = max(0, Int(ProcessInfo.processInfo.systemUptime - sessionStart))
        sendEvent(name: "demo_session_depth", data: [
            "platform": platform,
            "modules_tried_count": count,
            "stay_bucket": stayBucket(staySec)
        ])
    }

    func trackCtaClick(target: String) {
        sendEvent(name: "demo_cta_click", data: [
            "platform": platform,
            "target": target
        ])
    }

    func ctaURL(target: String) -> URL {
        let utm = "utm_source=demo_app&utm_medium=\(platform)&utm_campaign=\(utmCampaign)"
        let urlString: String
        switch target {
        case "trial":
            urlString = "https://www.snapbeauty.cn/trial.html?\(utm)"
        case "api_docs":
            urlString = "https://www.snapbeauty.cn/api.html?\(utm)"
        case "pricing":
            urlString = "https://www.snapbeauty.cn/?\(utm)#pricing"
        default:
            urlString = "https://www.snapbeauty.cn/?contact=trial&\(utm)"
        }
        return URL(string: urlString)!
    }

    func openCTA(target: String) {
        trackCtaClick(target: target)
        let url = ctaURL(target: target)
        DispatchQueue.main.async {
            UIApplication.shared.open(url)
        }
    }

    static func countActiveModules(_ snapshot: EffectSnapshot) -> Int {
        var count = 0
        if snapshot.values[0] > 0.01 || snapshot.values[1] > 0.01 || snapshot.values[2] > 0.01 { count += 1 }
        if snapshot.values[3] > 0.01 || snapshot.values[10] > 0.01 || snapshot.values[4] > 0.01 { count += 1 }
        if snapshot.values[30] > 0.01 || snapshot.values[33] > 0.01 ||
            !snapshot.lowLight.isEmpty || !snapshot.studioLighting.isEmpty { count += 1 }
        if !snapshot.filter.isEmpty { count += 1 }
        if !snapshot.style.isEmpty || !snapshot.lipstick.isEmpty || !snapshot.blush.isEmpty ||
            !snapshot.eyebrow.isEmpty || !snapshot.eyeMakeup.isEmpty { count += 1 }
        if snapshot.maxFaces > 1 { count += 1 }
        if !snapshot.background.isEmpty || !snapshot.chromaMode.isEmpty { count += 1 }
        if !snapshot.sticker.isEmpty { count += 1 }
        if !snapshot.avatar.isEmpty { count += 1 }
        return count
    }

    private func sendEvent(name: String, data: [String: Any]) {
        let (enabled, allowNetwork) = stateLock.withLock { (userEnabled, isReleaseBuild || forceUploadForTesting) }
        guard enabled else { return }

        let bodyDict: [String: Any] = [
            "type": "event",
            "payload": [
                "website": websiteId,
                "hostname": hostname,
                "url": virtualUrl,
                "language": currentLang(),
                "screen": screenDim,
                "name": name,
                "data": data
            ]
        ]

        queue.async { [weak self] in
            guard let self,
                  let body = try? JSONSerialization.data(withJSONObject: bodyDict, options: []) else { return }
            if !allowNetwork {
                #if DEBUG
                if let text = String(data: body, encoding: .utf8) {
                    NSLog("[DemoAnalytics][dry-run] %@ %@", name, text)
                }
                #endif
                return
            }
            var request = URLRequest(url: self.endpoint)
            request.httpMethod = "POST"
            request.timeoutInterval = 3.0
            request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
            request.setValue(self.websiteId, forHTTPHeaderField: "x-umami-website-id")
            request.setValue(self.hostname, forHTTPHeaderField: "x-umami-hostname")
            request.setValue(
                "Mozilla/5.0 (iPhone; CPU iPhone OS \(self.osMajor)_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Mobile/15E148 SnapBeautyDemo/\(self.appVersion)",
                forHTTPHeaderField: "User-Agent"
            )
            request.httpBody = body
            let task = self.session.dataTask(with: request) { _, _, _ in
                // Silent drop on network failure or timeout.
            }
            task.resume()
        }
    }

    private func currentLang() -> String {
        let preferred = Locale.preferredLanguages.first ?? Locale.current.identifier
        return preferred.replacingOccurrences(of: "_", with: "-")
    }

    private func resolutionBucket(width: Int, height: Int) -> String {
        guard width > 0 && height > 0 else { return "other" }
        let shortSide = min(width, height)
        let longSide = max(width, height)
        if (680...760).contains(shortSide) && (1200...1360).contains(longSide) { return "720p" }
        if (1020...1120).contains(shortSide) && (1880...2000).contains(longSide) { return "1080p" }
        return "other"
    }

    private func fpsBucket(_ fps: Double) -> String {
        if fps < 20.0 { return "<20" }
        if fps < 28.0 { return "20-28" }
        return "28-30+"
    }

    private func frameMsBucket(_ ms: Double) -> String {
        if ms < 20.0 { return "<20ms" }
        if ms < 30.0 { return "20-30ms" }
        if ms < 45.0 { return "30-45ms" }
        return ">45ms"
    }

    private func stayBucket(_ seconds: Int) -> String {
        if seconds < 15 { return "<15s" }
        if seconds < 60 { return "15-60s" }
        if seconds < 180 { return "1-3m" }
        return ">3m"
    }
}

private extension NSLock {
    func withLock<T>(_ body: () -> T) -> T {
        lock()
        defer { unlock() }
        return body()
    }
}

struct DemoAboutSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var analyticsEnabled = DemoAnalytics.shared.isEnabled

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("隐私与匿名统计"), footer: Text(DemoAnalytics.privacyNotice)) {
                    Toggle("允许匿名功能与帧率统计", isOn: $analyticsEnabled)
                        .onChange(of: analyticsEnabled) { value in
                            DemoAnalytics.shared.isEnabled = value
                        }
                }
                Section(header: Text("开发与试用")) {
                    Button("15 天全功能试用  ↗") {
                        DemoAnalytics.shared.openCTA(target: "trial")
                    }
                    Button("查看五端接入文档  ↗") {
                        DemoAnalytics.shared.openCTA(target: "api_docs")
                    }
                    Button("在线咨询  ↗") {
                        DemoAnalytics.shared.openCTA(target: "chat")
                    }
                }
            }
            .navigationTitle("关于与隐私设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
