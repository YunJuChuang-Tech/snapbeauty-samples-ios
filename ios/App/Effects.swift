import Foundation
import Combine
import CryptoKit

struct EffectParameter: Identifiable {
    let index: Int
    let name: String
    var neutral: Float = 0
    var id: Int { index }
}

struct EffectChoice: Identifiable, Equatable {
    let key: String
    let name: String
    var makeupFilter: String = ""
    var id: String { key }
}

enum Effects {
    static let lipsticks: [(choice: EffectChoice, rgba: [Float])] = [
        (.init(key: "coral", name: "珊瑚色"), [0.425, 0.135, 0.130, 0.780]),
        (.init(key: "grapefruit", name: "西柚色"), [0.495, 0.088, 0.075, 0.850]),
        (.init(key: "rosewood", name: "豆沙粉"), [0.455, 0.120, 0.106, 0.820]),
        (.init(key: "tangerine", name: "元气橘"), [0.515, 0.118, 0.088, 0.840]),
        (.init(key: "vintage", name: "复古红"), [0.415, 0.012, 0.032, 0.900])
    ]
    static let backgrounds: [EffectChoice] = [
        .init(key: "", name: "关闭"),
        .init(key: "blur", name: "背景虚化"),
        .init(key: "office", name: "办公室"),
        .init(key: "studio", name: "影棚"),
        .init(key: "lounge", name: "客厅"),
        .init(key: "dynamic", name: "动态流光")
    ]
    static let studioLights: [EffectChoice] = [
        .init(key: "", name: "关闭"),
        .init(key: "studio_key", name: "影棚"),
        .init(key: "cinematic_cool", name: "冷调"),
        .init(key: "color_pop", name: "留色")
    ]
    static let chromaKeys: [EffectChoice] = [
        .init(key: "", name: "关闭"),
        .init(key: "green", name: "绿幕"),
        .init(key: "blue", name: "蓝幕"),
        .init(key: "smoothness", name: "边缘羽化"),
        .init(key: "spill", name: "去溢色")
    ]
    static let blushes: [EffectChoice] = [
        .init(key: "", name: "关闭"),
        .init(key: "peach", name: "日常"),
        .init(key: "apricot", name: "甜橙"),
        .init(key: "rose", name: "蔷薇"),
        .init(key: "berry", name: "知性"),
        .init(key: "sunburn", name: "冻伤"),
        .init(key: "tipsy", name: "微醺")
    ]
    static let eyebrows: [EffectChoice] = [
        .init(key: "", name: "关闭"),
        .init(key: "natural", name: "自然"),
        .init(key: "soft", name: "柔雾"),
        .init(key: "wild", name: "野生"),
        .init(key: "arch", name: "弯月"),
        .init(key: "fine", name: "细挑"),
        .init(key: "bold", name: "英气")
    ]
    static let eyeMakeups: [EffectChoice] = [
        .init(key: "", name: "关闭"),
        .init(key: "daily", name: "日常裸棕"),
        .init(key: "sweet", name: "纯欲蜜桃"),
        .init(key: "smoky", name: "轻烟熏"),
        .init(key: "glam", name: "碎钻闪耀"),
        .init(key: "cool", name: "清冷蓝灰"),
        .init(key: "forest", name: "森系微醺"),
        .init(key: "lens:amber_brown", name: "美瞳·琥珀"),
        .init(key: "lens:milk_tea", name: "美瞳·奶咖"),
        .init(key: "lens:mist_gray", name: "美瞳·冷灰"),
        .init(key: "lens:hazel_gold", name: "美瞳·榛果"),
        .init(key: "lens:ocean_blue", name: "美瞳·蓝灰"),
        .init(key: "lens:olive_green", name: "美瞳·橄榄")
    ]
    struct StickerMeta: Equatable {
        let id: String
        let name: String
        let category: String
        let description: String
        let archiveFormat: String
        let archiveUrl: String
        let archiveSha256: String
        let archiveBytes: Int64
    }
    static var stickerCatalog: [StickerMeta] { StickerAssetStore.shared.catalogSnapshot() }
    static var stickers: [EffectChoice] { StickerAssetStore.shared.stickers }
    static var gestures: [EffectChoice] { StickerAssetStore.shared.gestures }
    struct AvatarModelMeta: Equatable {
        let id: String
        let bundleUrl: String
        let bundleSha256: String
        let bundleBytes: Int64
    }
    struct AvatarMeta: Equatable {
        let id: String
        let name: String
        let mode: String
        let archiveFormat: String
        let archiveUrl: String
        let archiveSha256: String
        let archiveBytes: Int64
    }
    static var avatars: [EffectChoice] { AvatarAssetStore.shared.avatars }
    static let lowLights: [EffectChoice] = [
        .init(key: "", name: "关闭"),
        .init(key: "auto", name: "智能暗光"),
        .init(key: "night", name: "夜播增强"),
        .init(key: "backlit", name: "逆光补光")
    ]
    static let skin = [EffectParameter(index: 0, name: "磨皮"), .init(index: 1, name: "美白"), .init(index: 2, name: "红润"),
        .init(index: 38, name: "卧蚕"),
        .init(index: 28, name: "锐化"), .init(index: 29, name: "清晰"), .init(index: 30, name: "祛斑痘"),
        .init(index: 31, name: "亮眼"), .init(index: 32, name: "美牙"), .init(index: 33, name: "去黑眼圈"),
        .init(index: 34, name: "去法令纹"), .init(index: 35, name: "五官立体")]
    static let shape = [EffectParameter(index: 3, name: "瘦脸"), .init(index: 4, name: "V 脸"), .init(index: 5, name: "窄脸"),
        .init(index: 6, name: "短脸"), .init(index: 7, name: "小脸"), .init(index: 8, name: "颧骨"), .init(index: 9, name: "下颌骨"),
        .init(index: 10, name: "大眼"), .init(index: 11, name: "圆眼"), .init(index: 12, name: "下巴", neutral: 0.5),
        .init(index: 13, name: "额头", neutral: 0.5), .init(index: 14, name: "瘦鼻"), .init(index: 15, name: "嘴型", neutral: 0.5),
        .init(index: 16, name: "唇厚", neutral: 0.5), .init(index: 17, name: "眼睛高度", neutral: 0.5), .init(index: 18, name: "开眼角"),
        .init(index: 19, name: "眼睑下至"), .init(index: 20, name: "眼距", neutral: 0.5), .init(index: 21, name: "眼睛倾斜", neutral: 0.5),
        .init(index: 22, name: "鼻长", neutral: 0.5), .init(index: 23, name: "人中", neutral: 0.5), .init(index: 24, name: "微笑嘴角"),
        .init(index: 25, name: "眉高", neutral: 0.5), .init(index: 26, name: "眉间距", neutral: 0.5), .init(index: 27, name: "眉毛粗细", neutral: 0.5)]
    // Both platforms read the same names and public IDs from the original-artwork manifest.
    static let styles: [EffectChoice] = {
        struct Manifest: Decodable {
            struct Style: Decodable { let key: String; let name: String; let filter: String }
            let styles: [Style]
        }
        let url = Bundle.main.bundleURL.appendingPathComponent("Assets/sample_makeup/manifest.json")
        guard let data = try? Data(contentsOf: url), let manifest = try? JSONDecoder().decode(Manifest.self, from: data) else {
            return [.init(key: "", name: "无妆")]
        }
        return [.init(key: "", name: "无妆")] + manifest.styles.map { .init(key: $0.key, name: $0.name, makeupFilter: $0.filter) }
    }()

    private static let sdkBundledFilterIDs: [String] = [
        "bright1", "bright2", "bright4",
        "cool1", "cool4", "cool11",
        "fresh2", "fresh3",
        "muted1", "natural1",
        "peach1", "peach5",
        "rose1", "rose2", "rose7", "rose8",
        "stylized5",
    ]

    static func filters(at assets: URL) -> [EffectChoice] {
        let families = ["bright": "明亮", "rose": "玫瑰", "stylized": "个性", "mono": "黑白", "cool": "冷调",
                        "peach": "蜜桃", "warm": "暖调", "fresh": "清新", "muted": "柔灰", "natural": "自然"]
        let fm = FileManager.default
        // SDK built-in LUTs (plaintext directory or encrypted snapbeauty_core.bundle) plus host filters.
        let sdkPlain = ((try? fm.contentsOfDirectory(at: assets.appendingPathComponent("snapbeauty/luts"), includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "png" }
            .map { $0.deletingPathExtension().lastPathComponent }
        let sdkKeys: [String]
        if !sdkPlain.isEmpty {
            sdkKeys = sdkPlain
        } else if fm.fileExists(atPath: assets.appendingPathComponent("snapbeauty/snapbeauty_core.bundle").path) {
            sdkKeys = sdkBundledFilterIDs
        } else {
            sdkKeys = []
        }
        let hostKeys = ((try? fm.contentsOfDirectory(at: assets.appendingPathComponent("host-filters/luts"), includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "png" }
            .map { $0.deletingPathExtension().lastPathComponent }
        let keys = Array(Set(sdkKeys + hostKeys)).sorted()
        return [.init(key: "", name: "原色")] + keys.map { key in
            let prefix = String(key.prefix { !$0.isNumber })
            return EffectChoice(key: key, name: (families[prefix] ?? "光谱") + " " + key.dropFirst(prefix.count))
        }
    }
}

struct EffectSnapshot: Equatable {
    var values: [Float] = {
        var values = [Float](repeating: 0, count: 40)
        for parameter in Effects.skin + Effects.shape { values[parameter.index] = parameter.neutral }
        values[0] = 0.65; values[1] = 0.35; values[2] = 0.1
        values[3] = 0.28; values[4] = 0.22; values[7] = 0.15; values[8] = 0.15; values[9] = 0.18
        values[10] = 0.18; values[11] = 0.10; values[14] = 0.14
        values[28] = 0.4; values[29] = 0.12; values[30] = 0.38; values[31] = 0.28
        values[33] = 0.45; values[34] = 0.35; values[35] = 0.28
        values[36] = 0.6; values[37] = 0.6; values[38] = 0.9
        return values
    }()
    static func malePreset() -> EffectSnapshot {
        var s = EffectSnapshot()
        s.values[0] = 0.65; s.values[1] = 0.35; s.values[2] = 0.12
        s.values[3] = 0.24; s.values[4] = 0.16; s.values[7] = 0.15; s.values[8] = 0; s.values[9] = 0; s.values[12] = 0.5
        s.values[10] = 0.18; s.values[11] = 0; s.values[14] = 0.14
        s.values[28] = 0.22; s.values[29] = 0.06; s.values[30] = 0.48; s.values[31] = 0.28
        s.values[33] = 0.55; s.values[34] = 0.35; s.values[35] = 0.18; s.values[38] = 0.4
        s.style = ""; s.filter = ""; s.filterFollowsMakeup = false
        s.values[37] = 0.0
        s.blush = ""; s.blushStrength = 0.50
        s.lipstick = "coral"; s.lipstickAmounts["coral"] = 0.26
        return s
    }
    var style = Effects.styles.dropFirst().first?.key ?? ""
    var filter = Effects.styles.dropFirst().first?.makeupFilter ?? ""
    var filterFollowsMakeup = true
    mutating func selectStyle(_ key: String) {
        style = key
        guard let choice = Effects.styles.first(where: { $0.key == key }), !key.isEmpty else {
            if filterFollowsMakeup { filter = "" }
            filterFollowsMakeup = false
            return
        }
        filter = choice.makeupFilter; values[37] = values[36]; filterFollowsMakeup = true
    }
    mutating func selectFilter(_ key: String) { filter = key; filterFollowsMakeup = false }
    mutating func setAmount(_ index: Int, _ value: Float) {
        let clamped = value.isFinite ? min(1, max(0, value)) : 0
        values[index] = clamped
        if index == 36 && filterFollowsMakeup { values[37] = clamped }
        if index == 37 { filterFollowsMakeup = false }
    }
    var lipstick = ""
    var lipstickAmounts: [String: Float] = [:]
    var lipstickAmount: Float { lipstickAmounts[lipstick] ?? 0.6 }
    var blush = "peach"
    var blushStrength: Float = 0.70
    var eyebrow = ""
    var eyebrowStrength: Float = 0.58
    var eyeMakeup = ""
    var eyeMakeupStrength: Float = 0.75
    var sticker = ""
    var anchorHud = false
    var avatar = ""
    var avatarMode = "head_overlay"
    var avatarHud = false
    var lowLight = ""
    var lowLightStrength: Float = 1.0
    var background = ""
    var backgroundBlur: Float = 0.7
    var studioLighting = ""
    var studioLightingStrength: Float = 1.0
    var chromaMode = ""
    var chromaSimilarity: Float = 0.40
    var chromaSmoothness: Float = 0.10
    var chromaSpill: Float = 0.35
    var maxFaces: Int = 2
    var frameBudgetMs: Float = 0
    var original = false
    var sdkValues: [NSNumber] {
        var packed = values; packed[0] *= 6
        let shade = Effects.lipsticks.first { $0.choice.key == lipstick }
        packed += (shade?.rgba ?? [0, 0, 0, 0]) + [shade == nil ? 0 : lipstickAmount]
        return packed.map { NSNumber(value: $0) }
    }
}

final class EffectsStore: ObservableObject {
    @Published var snapshot = EffectSnapshot()
    @Published var malePreset = false
    @Published var category = 0
    @Published var selectedSkin = 0
    @Published var selectedShape = 3
    @Published var chromaSubTab = 0
    let assets: URL
    let filters: [EffectChoice]
    let resourceError: String?
    var selectedIndex: Int { category == 0 ? selectedSkin : category == 1 ? selectedShape : category == 2 ? 36 : 37 }
    var currentParameter: EffectParameter? { (Effects.skin + Effects.shape).first { $0.index == selectedIndex } }
    var currentTitle: String {
        switch category {
        case 2: return "妆容浓度"
        case 3: return "滤镜"
        case 4: return "口红"
        case 5: return "腮红强度"
        case 6: return "眉毛强度"
        case 7: return snapshot.eyeMakeup.hasPrefix("lens:") ? "美瞳强度" : "眼妆强度"
        case 8:
            if let meta = Effects.stickerCatalog.first(where: { $0.id == snapshot.sticker && $0.category != "gesture" }), !meta.description.isEmpty {
                return meta.description
            }
            return "2D 贴纸"
        case 9:
            if let meta = Effects.stickerCatalog.first(where: { $0.id == snapshot.sticker && $0.category == "gesture" }), !meta.description.isEmpty {
                return meta.description
            }
            return "手势特效"
        case 10: return "暗光强度"
        case 11: return "虚化强度"
        case 12: return "追光强度"
        case 13:
            switch chromaSubTab {
            case 1: return "绿幕相似度"
            case 2: return "蓝幕相似度"
            case 3: return "边缘羽化"
            case 4: return "去溢色"
            default: return "绿幕抠图"
            }
        case 14: return "3D 头像"
        default: return currentParameter?.name ?? "强度"
        }
    }
    var amountEnabled: Bool {
        switch category {
        case 0, 1: return true
        case 2: return !snapshot.style.isEmpty
        case 3: return !snapshot.filter.isEmpty
        case 4: return !snapshot.lipstick.isEmpty
        case 5: return !snapshot.blush.isEmpty
        case 6: return !snapshot.eyebrow.isEmpty
        case 7: return !snapshot.eyeMakeup.isEmpty
        case 8, 9: return false
        case 10: return !snapshot.lowLight.isEmpty
        case 11: return snapshot.background == "blur"
        case 12: return !snapshot.studioLighting.isEmpty
        case 13: return !snapshot.chromaMode.isEmpty && chromaSubTab > 0
        case 14: return false
        default: return false
        }
    }
    var currentSliderValue: Float {
        get {
            switch category {
            case 4: return snapshot.lipstickAmount
            case 5: return snapshot.blushStrength
            case 6: return snapshot.eyebrowStrength
            case 7: return snapshot.eyeMakeupStrength
            case 10: return snapshot.lowLightStrength
            case 11: return snapshot.backgroundBlur
            case 12: return snapshot.studioLightingStrength
            case 13:
                switch chromaSubTab {
                case 3: return snapshot.chromaSmoothness
                case 4: return snapshot.chromaSpill
                default: return snapshot.chromaSimilarity
                }
            default: return snapshot.values[selectedIndex]
            }
        }
        set {
            let v = newValue.isFinite ? min(1, max(0, newValue)) : 0
            switch category {
            case 4: snapshot.lipstickAmounts[snapshot.lipstick] = v
            case 5: snapshot.blushStrength = v
            case 6: snapshot.eyebrowStrength = v
            case 7: snapshot.eyeMakeupStrength = v
            case 10: snapshot.lowLightStrength = v
            case 11: snapshot.backgroundBlur = v
            case 12: snapshot.studioLightingStrength = v
            case 13:
                switch chromaSubTab {
                case 3: snapshot.chromaSmoothness = v
                case 4: snapshot.chromaSpill = v
                default: snapshot.chromaSimilarity = v
                }
            default: snapshot.setAmount(selectedIndex, v)
            }
        }
    }
    var adjustedCount: Int { (Effects.skin + Effects.shape).filter { adjusted($0.index) }.count }
    func currentDefaults() -> EffectSnapshot { malePreset ? EffectSnapshot.malePreset() : EffectSnapshot() }
    func adjusted(_ index: Int) -> Bool { abs(snapshot.values[index] - currentDefaults().values[index]) > 0.005 }
    var canRestoreCurrent: Bool {
        if category < 2 { return adjusted(selectedIndex) }
        if category == 13 && !snapshot.chromaMode.isEmpty && chromaSubTab > 0 {
            let def = currentDefaults()
            switch chromaSubTab {
            case 3: return abs(snapshot.chromaSmoothness - def.chromaSmoothness) > 0.005
            case 4: return abs(snapshot.chromaSpill - def.chromaSpill) > 0.005
            default: return abs(snapshot.chromaSimilarity - def.chromaSimilarity) > 0.005
            }
        }
        return false
    }
    func displayValue() -> String {
        guard amountEnabled else { return "—" }
        let number = Int((currentSliderValue * 100).rounded())
        if category < 2 && currentParameter?.neutral == 0.5 {
            let signed = number - 50
            return signed > 0 ? "+\(signed)" : "\(signed)"
        }
        return "\(number)"
    }
    func restoreCurrent() {
        let def = currentDefaults()
        if category == 13 {
            switch chromaSubTab {
            case 3: snapshot.chromaSmoothness = def.chromaSmoothness
            case 4: snapshot.chromaSpill = def.chromaSpill
            default: snapshot.chromaSimilarity = def.chromaSimilarity
            }
        } else {
            snapshot.values[selectedIndex] = def.values[selectedIndex]
        }
    }
    func selectChroma(_ key: String) {
        switch key {
        case "":
            snapshot.chromaMode = ""
            chromaSubTab = 0
        case "green":
            snapshot.chromaMode = "green"
            chromaSubTab = 1
            if snapshot.background.isEmpty { snapshot.background = "studio" }
        case "blue":
            snapshot.chromaMode = "blue"
            chromaSubTab = 2
            if snapshot.background.isEmpty { snapshot.background = "studio" }
        case "smoothness":
            if snapshot.chromaMode.isEmpty {
                snapshot.chromaMode = "green"
                if snapshot.background.isEmpty { snapshot.background = "studio" }
            }
            chromaSubTab = 3
        case "spill":
            if snapshot.chromaMode.isEmpty {
                snapshot.chromaMode = "green"
                if snapshot.background.isEmpty { snapshot.background = "studio" }
            }
            chromaSubTab = 4
        default: break
        }
    }
    func applyGenderPreset(_ male: Bool) { malePreset = male; snapshot = currentDefaults(); chromaSubTab = 0 }
    func reset() { snapshot = currentDefaults(); selectedSkin = 0; selectedShape = 3; chromaSubTab = 0 }
    init(bundle: Bundle = .main) {
        assets = (try? SampleSPMResources.assets.get()) ?? bundle.bundleURL.appendingPathComponent("Assets")
        filters = Effects.filters(at: assets)
        do { _ = try SampleSPMResources.assets.get(); try Self.validateAssets(assets); resourceError = nil }
        catch { resourceError = "美妆资源不完整，请安装完整示例。" }
    }
    static func validateAssets(_ root: URL) throws {
        struct Manifest: Decodable { struct Entry: Decodable { let sha256: String }; let files: [String: Entry] }
        let manifest = try JSONDecoder().decode(Manifest.self, from: Data(contentsOf: root.appendingPathComponent("sample_makeup/manifest.json")))
        guard manifest.files.count == 53 else { throw CocoaError(.fileReadCorruptFile) }
        for (path, entry) in manifest.files {
            guard path.hasPrefix("makeup/"), !path.contains("..") else { throw CocoaError(.fileReadCorruptFile) }
            let bytes = try Data(contentsOf: root.appendingPathComponent(path))
            guard SHA256.hash(data: bytes).map({ String(format: "%02x", $0) }).joined() == entry.sha256 else { throw CocoaError(.fileReadCorruptFile) }
        }
    }
}

extension NSLock {
    func locked<T>(_ action: () throws -> T) rethrows -> T { lock(); defer { unlock() }; return try action() }
}

final class StickerAssetStore: NSObject, ObservableObject {
    static let shared = StickerAssetStore()

    private static let defaultManifestURL = "https://downloads.snapbeauty.cn/samples/stickers/v2/manifest.json"
    private static let refreshMinInterval: TimeInterval = 60

    @Published private(set) var stickers: [EffectChoice] = [.init(key: "", name: "关闭"), .init(key: "anchor_hud", name: "锚点 HUD")]
    @Published private(set) var gestures: [EffectChoice] = [.init(key: "", name: "关闭"), .init(key: "anchor_hud", name: "手势 HUD")]
    @Published private(set) var downloadProgress: [String: Int] = [:]

    private let stateLock = NSLock()
    private var catalog: [Effects.StickerMeta] = []
    private var manifestURLString: String = StickerAssetStore.defaultManifestURL
    private var manifestSha256: String = ""
    private var lastFetchAt: Date = .distantPast
    private var isFetchingManifest = false
    private var inFlightCompletions: [String: [(Result<String, Error>) -> Void]] = [:]

    private struct RawManifest: Decodable {
        struct Entry: Decodable {
            let id: String
            let name: String?
            let category: String?
            let description: String?
            let triggers: [String]?
            let archiveFormat: String?
            let archiveUrl: String?
            let archiveSha256: String?
            let archiveBytes: Int64?
        }
        let schema: Int?
        let manifestUrl: String?
        let packs: [Entry]
    }
    private struct PackConfig: Decodable {
        let id: String?
        let name: String?
        let category: String?
        let description: String?
    }

    private override init() {
        super.init()
        loadInitialManifest()
    }

    func catalogSnapshot() -> [Effects.StickerMeta] {
        stateLock.locked { catalog }
    }

    private func bundledStickersDir() -> URL {
        Bundle.main.bundleURL.appendingPathComponent("Assets/stickers")
    }

    private func cacheRoot(sub: String) -> URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let dir = base.appendingPathComponent(sub, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func manifestCacheURL() -> URL {
        cacheRoot(sub: "stickers-manifest-v1").appendingPathComponent("manifest.json")
    }

    private func targetFileURL(for meta: Effects.StickerMeta) -> URL {
        let ext = meta.archiveFormat == "bundle" ? "bundle" : "zip"
        let rev = meta.archiveSha256.count >= 12 ? String(meta.archiveSha256.prefix(12)) : "v1"
        return cacheRoot(sub: "stickers-dl-v1").appendingPathComponent("\(meta.id)_\(rev).\(ext)")
    }

    private func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func parseManifest(data: Data) -> (String, [Effects.StickerMeta])? {
        guard let decoded = try? JSONDecoder().decode(RawManifest.self, from: data) else { return nil }
        if let s = decoded.schema, s != 1 { return nil }
        guard !decoded.packs.isEmpty else { return nil }
        var list: [Effects.StickerMeta] = []
        var seen = Set<String>()
        for p in decoded.packs where !p.id.isEmpty && seen.insert(p.id).inserted {
            let isGesture = (p.category == "gesture") || (p.triggers?.contains(where: { $0.hasPrefix("gesture_") }) ?? false)
            list.append(Effects.StickerMeta(
                id: p.id,
                name: p.name ?? p.id,
                category: isGesture ? "gesture" : (p.category ?? "face"),
                description: p.description ?? "",
                archiveFormat: p.archiveFormat ?? "zip",
                archiveUrl: p.archiveUrl ?? "",
                archiveSha256: p.archiveSha256 ?? "",
                archiveBytes: p.archiveBytes ?? 0
            ))
        }
        guard !list.isEmpty else { return nil }
        // Backward compatibility: also discover any user-dropped local `<pack_id>/config.json`.
        let dir = bundledStickersDir()
        if let children = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            for folder in children.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
                let cfgURL = folder.appendingPathComponent("config.json")
                guard let cfgData = try? Data(contentsOf: cfgURL),
                      let cfg = try? JSONDecoder().decode(PackConfig.self, from: cfgData) else { continue }
                let pid = cfg.id ?? folder.lastPathComponent
                if seen.insert(pid).inserted {
                    list.append(Effects.StickerMeta(
                        id: pid,
                        name: cfg.name ?? pid,
                        category: cfg.category ?? "face",
                        description: cfg.description ?? "",
                        archiveFormat: "",
                        archiveUrl: "",
                        archiveSha256: "",
                        archiveBytes: 0
                    ))
                }
            }
        }
        let remoteURL = (decoded.manifestUrl?.hasPrefix("https://") == true) ? decoded.manifestUrl! : Self.defaultManifestURL
        return (remoteURL, list)
    }

    private func applyCatalog(_ list: [Effects.StickerMeta], manifestURL: String, sha: String) {
        stateLock.locked {
            catalog = list
            manifestURLString = manifestURL
            manifestSha256 = sha
        }
        let faceItems = list.filter { $0.category != "gesture" }.map { EffectChoice(key: $0.id, name: $0.name) }
        let gestureItems = list.filter { $0.category == "gesture" }.map { EffectChoice(key: $0.id, name: $0.name) }
        let nextStickers = [EffectChoice(key: "", name: "关闭"), EffectChoice(key: "anchor_hud", name: "锚点 HUD")] + faceItems
        let nextGestures = [EffectChoice(key: "", name: "关闭"), EffectChoice(key: "anchor_hud", name: "手势 HUD")] + gestureItems
        if Thread.isMainThread {
            stickers = nextStickers
            gestures = nextGestures
        } else {
            DispatchQueue.main.async {
                self.stickers = nextStickers
                self.gestures = nextGestures
            }
        }
    }

    private func loadInitialManifest() {
        let cachedURL = manifestCacheURL()
        if let data = try? Data(contentsOf: cachedURL), !data.isEmpty, data.count <= 512 * 1024,
           let (url, list) = parseManifest(data: data) {
            applyCatalog(list, manifestURL: url, sha: sha256Hex(data))
            return
        }
        let bundledURL = bundledStickersDir().appendingPathComponent("manifest.json")
        if let data = try? Data(contentsOf: bundledURL), let (url, list) = parseManifest(data: data) {
            applyCatalog(list, manifestURL: url, sha: sha256Hex(data))
        }
    }

    func resolveLocalPath(for packId: String) -> String? {
        guard !packId.isEmpty else { return nil }
        let meta = stateLock.locked { catalog.first(where: { $0.id == packId }) }
        if let meta, !meta.archiveUrl.isEmpty {
            let fileURL = targetFileURL(for: meta)
            if let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
               let size = attrs[.size] as? Int64, size > 0,
               (meta.archiveBytes <= 0 || size == meta.archiveBytes) {
                return fileURL.path
            }
        }
        let bundledDir = bundledStickersDir().appendingPathComponent(packId)
        if FileManager.default.fileExists(atPath: bundledDir.appendingPathComponent("config.json").path) {
            return bundledDir.path
        }
        return nil
    }

    func isDownloaded(_ packId: String) -> Bool {
        resolveLocalPath(for: packId) != nil
    }

    func refreshManifest(force: Bool = false) {
        let now = Date()
        let urlString: String? = stateLock.locked {
            if isFetchingManifest { return nil }
            if !force && now.timeIntervalSince(lastFetchAt) < Self.refreshMinInterval { return nil }
            isFetchingManifest = true
            lastFetchAt = now
            return manifestURLString
        }
        guard let urlString, let url = URL(string: urlString) else { return }
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
        req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        URLSession.shared.dataTask(with: req) { [weak self] data, response, _ in
            guard let self else { return }
            defer { self.stateLock.locked { self.isFetchingManifest = false } }
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  let data, !data.isEmpty, data.count <= 512 * 1024 else { return }
            let sha = self.sha256Hex(data)
            let unchanged = self.stateLock.locked { sha == self.manifestSha256 }
            if unchanged { return }
            guard let (nextURL, list) = self.parseManifest(data: data) else { return }
            let target = self.manifestCacheURL()
            let tmp = target.appendingPathExtension("tmp")
            if (try? data.write(to: tmp, options: .atomic)) != nil {
                try? FileManager.default.removeItem(at: target)
                try? FileManager.default.moveItem(at: tmp, to: target)
            }
            self.applyCatalog(list, manifestURL: nextURL, sha: sha)
        }.resume()
    }

    func download(packId: String, completion: @escaping (Result<String, Error>) -> Void) {
        if let existing = resolveLocalPath(for: packId) {
            DispatchQueue.main.async { completion(.success(existing)) }
            return
        }
        guard let meta = stateLock.locked({ catalog.first(where: { $0.id == packId }) }),
              !meta.archiveUrl.isEmpty, let url = URL(string: meta.archiveUrl) else {
            DispatchQueue.main.async { completion(.failure(CocoaError(.fileNoSuchFile))) }
            return
        }
        let shouldStart: Bool = stateLock.locked {
            if inFlightCompletions[packId] != nil {
                inFlightCompletions[packId]?.append(completion)
                return false
            }
            inFlightCompletions[packId] = [completion]
            return true
        }
        guard shouldStart else { return }
        DispatchQueue.main.async { self.downloadProgress[packId] = 0 }

        var obs: NSKeyValueObservation?
        let task = URLSession.shared.downloadTask(with: url) { [weak self] tempURL, response, error in
            obs?.invalidate()
            guard let self else { return }
            let result: Result<String, Error> = {
                if let error { return .failure(error) }
                guard let http = response as? HTTPURLResponse, http.statusCode == 200, let tempURL else {
                    return .failure(CocoaError(.fileReadUnknown))
                }
                do {
                    let data = try Data(contentsOf: tempURL)
                    if meta.archiveBytes > 0 && Int64(data.count) != meta.archiveBytes {
                        return .failure(CocoaError(.fileReadCorruptFile))
                    }
                    if !meta.archiveSha256.isEmpty && self.sha256Hex(data).lowercased() != meta.archiveSha256.lowercased() {
                        return .failure(CocoaError(.fileReadCorruptFile))
                    }
                    let finalURL = self.targetFileURL(for: meta)
                    let dir = finalURL.deletingLastPathComponent()
                    let prefix = "\(meta.id)_"
                    if let olds = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
                        for old in olds where old.lastPathComponent.hasPrefix(prefix) && old != finalURL {
                            try? FileManager.default.removeItem(at: old)
                        }
                    }
                    try? FileManager.default.removeItem(at: finalURL)
                    try data.write(to: finalURL, options: .atomic)
                    return .success(finalURL.path)
                } catch {
                    return .failure(error)
                }
            }()
            let callbacks = self.stateLock.locked { self.inFlightCompletions.removeValue(forKey: packId) ?? [] }
            DispatchQueue.main.async {
                self.downloadProgress.removeValue(forKey: packId)
                callbacks.forEach { $0(result) }
            }
        }
        obs = task.progress.observe(\.fractionCompleted, options: [.new]) { [weak self] prog, _ in
            let pct = min(99, max(0, Int((prog.fractionCompleted * 100.0).rounded())))
            DispatchQueue.main.async {
                if self?.downloadProgress[packId] != pct { self?.downloadProgress[packId] = pct }
            }
        }
        task.resume()
    }
}

final class AvatarAssetStore: NSObject, ObservableObject {
    static let shared = AvatarAssetStore()

    private static let defaultManifestURL = "https://downloads.snapbeauty.cn/samples/avatar/v1/manifest.json"
    private static let refreshMinInterval: TimeInterval = 60

    @Published private(set) var avatars: [EffectChoice] = [.init(key: "", name: "关闭"), .init(key: "avatar_hud", name: "3D HUD")]
    @Published private(set) var downloadProgress: [String: Int] = [:]

    private let stateLock = NSLock()
    private var modelSpec: Effects.AvatarModelMeta? = nil
    private var catalog: [Effects.AvatarMeta] = []
    private var manifestURLString: String = AvatarAssetStore.defaultManifestURL
    private var manifestSha256: String = ""
    private var lastFetchAt: Date = .distantPast
    private var isFetchingManifest = false
    private var inFlightModelCompletions: [(Result<String, Error>) -> Void] = []
    private var isDownloadingModel = false
    private var modelPct: Int = 0
    private var modelProgressObservers: [String: (Int) -> Void] = [:]
    private var inFlightAvatarCompletions: [String: [(Result<String, Error>) -> Void]] = [:]

    private struct RawManifest: Decodable {
        struct ModelEntry: Decodable {
            let id: String
            let bundleUrl: String
            let bundleSha256: String?
            let bundleBytes: Int64?
        }
        struct AvatarEntry: Decodable {
            let id: String
            let name: String?
            let mode: String?
            let archiveFormat: String?
            let archiveUrl: String?
            let archiveSha256: String?
            let archiveBytes: Int64?
        }
        let schema: Int?
        let manifestUrl: String?
        let model: ModelEntry?
        let avatars: [AvatarEntry]
    }

    private override init() {
        super.init()
        loadInitialManifest()
    }

    private func bundledAvatarDir() -> URL {
        Bundle.main.bundleURL.appendingPathComponent("Assets/avatar")
    }

    private func cacheRoot(sub: String) -> URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let dir = base.appendingPathComponent(sub, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private func manifestCacheURL() -> URL {
        cacheRoot(sub: "avatar-manifest-v1").appendingPathComponent("manifest.json")
    }

    private func modelFileURL(for model: Effects.AvatarModelMeta) -> URL {
        let rev = model.bundleSha256.count >= 12 ? String(model.bundleSha256.prefix(12)) : "v1"
        return cacheRoot(sub: "avatar-dl-v1").appendingPathComponent("\(model.id)_\(rev).bundle")
    }

    private func avatarFileURL(for meta: Effects.AvatarMeta) -> URL {
        let ext = meta.archiveFormat == "bundle" ? "bundle" : "glb"
        let rev = meta.archiveSha256.count >= 12 ? String(meta.archiveSha256.prefix(12)) : "v1"
        return cacheRoot(sub: "avatar-dl-v1").appendingPathComponent("\(meta.id)_\(rev).\(ext)")
    }

    private func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func parseManifest(data: Data) -> (String, Effects.AvatarModelMeta?, [Effects.AvatarMeta])? {
        guard let decoded = try? JSONDecoder().decode(RawManifest.self, from: data) else { return nil }
        if let s = decoded.schema, s != 1 { return nil }
        guard !decoded.avatars.isEmpty else { return nil }
        let model: Effects.AvatarModelMeta? = decoded.model.flatMap { m in
            guard !m.id.isEmpty, !m.bundleUrl.isEmpty else { return nil }
            return Effects.AvatarModelMeta(
                id: m.id,
                bundleUrl: m.bundleUrl,
                bundleSha256: m.bundleSha256 ?? "",
                bundleBytes: m.bundleBytes ?? 0
            )
        }
        var list: [Effects.AvatarMeta] = []
        var seen = Set<String>()
        for a in decoded.avatars where !a.id.isEmpty && seen.insert(a.id).inserted {
            list.append(Effects.AvatarMeta(
                id: a.id,
                name: a.name ?? a.id,
                mode: a.mode ?? "replace_bg",
                archiveFormat: a.archiveFormat ?? "bundle",
                archiveUrl: a.archiveUrl ?? "",
                archiveSha256: a.archiveSha256 ?? "",
                archiveBytes: a.archiveBytes ?? 0
            ))
        }
        guard !list.isEmpty else { return nil }
        let remoteURL = (decoded.manifestUrl?.hasPrefix("https://") == true) ? decoded.manifestUrl! : Self.defaultManifestURL
        return (remoteURL, model, list)
    }

    private func applyCatalog(_ list: [Effects.AvatarMeta], model: Effects.AvatarModelMeta?, manifestURL: String, sha: String) {
        stateLock.locked {
            catalog = list
            modelSpec = model
            manifestURLString = manifestURL
            manifestSha256 = sha
        }
        let next = [EffectChoice(key: "", name: "关闭"), EffectChoice(key: "avatar_hud", name: "3D HUD")]
            + list.map { EffectChoice(key: $0.id, name: $0.name) }
        if Thread.isMainThread {
            avatars = next
        } else {
            DispatchQueue.main.async { self.avatars = next }
        }
    }

    private func loadInitialManifest() {
        let cachedURL = manifestCacheURL()
        if let data = try? Data(contentsOf: cachedURL), !data.isEmpty, data.count <= 512 * 1024,
           let (url, model, list) = parseManifest(data: data) {
            applyCatalog(list, model: model, manifestURL: url, sha: sha256Hex(data))
            return
        }
        let bundledURL = bundledAvatarDir().appendingPathComponent("manifest.json")
        if let data = try? Data(contentsOf: bundledURL), let (url, model, list) = parseManifest(data: data) {
            applyCatalog(list, model: model, manifestURL: url, sha: sha256Hex(data))
        }
    }

    func resolveLocalModelPath() -> String? {
        guard let model = stateLock.locked({ modelSpec }) else { return nil }
        let fileURL = modelFileURL(for: model)
        if let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
           let size = attrs[.size] as? Int64, size > 0,
           (model.bundleBytes <= 0 || size == model.bundleBytes) {
            return fileURL.path
        }
        return nil
    }

    func resolveLocalAvatarPath(for avatarId: String) -> String? {
        guard !avatarId.isEmpty else { return nil }
        guard let meta = stateLock.locked({ catalog.first(where: { $0.id == avatarId }) }), !meta.archiveUrl.isEmpty else {
            return nil
        }
        let fileURL = avatarFileURL(for: meta)
        if let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
           let size = attrs[.size] as? Int64, size > 0,
           (meta.archiveBytes <= 0 || size == meta.archiveBytes) {
            return fileURL.path
        }
        return nil
    }

    func isDownloaded(_ avatarId: String) -> Bool {
        guard resolveLocalAvatarPath(for: avatarId) != nil else { return false }
        let needsModel = stateLock.locked { modelSpec != nil }
        return !needsModel || resolveLocalModelPath() != nil
    }

    func refreshManifest(force: Bool = false) {
        let now = Date()
        let urlString: String? = stateLock.locked {
            if isFetchingManifest { return nil }
            if !force && now.timeIntervalSince(lastFetchAt) < Self.refreshMinInterval { return nil }
            isFetchingManifest = true
            lastFetchAt = now
            return manifestURLString
        }
        guard let urlString, let url = URL(string: urlString) else { return }
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
        req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        URLSession.shared.dataTask(with: req) { [weak self] data, response, _ in
            guard let self else { return }
            defer { self.stateLock.locked { self.isFetchingManifest = false } }
            guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                  let data, !data.isEmpty, data.count <= 512 * 1024 else { return }
            let sha = self.sha256Hex(data)
            let unchanged = self.stateLock.locked { sha == self.manifestSha256 }
            if unchanged { return }
            guard let (nextURL, model, list) = self.parseManifest(data: data) else { return }
            let target = self.manifestCacheURL()
            let tmp = target.appendingPathExtension("tmp")
            if (try? data.write(to: tmp, options: .atomic)) != nil {
                try? FileManager.default.removeItem(at: target)
                try? FileManager.default.moveItem(at: tmp, to: target)
            }
            self.applyCatalog(list, model: model, manifestURL: nextURL, sha: sha)
        }.resume()
    }

    private func ensureModelDownloaded(for avatarId: String, onProgress: @escaping (Int) -> Void, completion: @escaping (Result<String, Error>) -> Void) {
        if let existing = resolveLocalModelPath() {
            completion(.success(existing))
            return
        }
        guard let model = stateLock.locked({ modelSpec }), let url = URL(string: model.bundleUrl) else {
            completion(.success(""))
            return
        }
        let shouldStart: Bool = stateLock.locked {
            inFlightModelCompletions.append(completion)
            modelProgressObservers[avatarId] = onProgress
            if isDownloadingModel {
                onProgress(modelPct)
                return false
            }
            isDownloadingModel = true
            modelPct = 0
            return true
        }
        guard shouldStart else { return }

        var obs: NSKeyValueObservation?
        let task = URLSession.shared.downloadTask(with: url) { [weak self] tempURL, response, error in
            obs?.invalidate()
            guard let self else { return }
            let result: Result<String, Error> = {
                if let error { return .failure(error) }
                guard let http = response as? HTTPURLResponse, http.statusCode == 200, let tempURL else {
                    return .failure(CocoaError(.fileReadUnknown))
                }
                do {
                    let data = try Data(contentsOf: tempURL)
                    if model.bundleBytes > 0 && Int64(data.count) != model.bundleBytes {
                        return .failure(CocoaError(.fileReadCorruptFile))
                    }
                    if !model.bundleSha256.isEmpty && self.sha256Hex(data).lowercased() != model.bundleSha256.lowercased() {
                        return .failure(CocoaError(.fileReadCorruptFile))
                    }
                    let finalURL = self.modelFileURL(for: model)
                    let dir = finalURL.deletingLastPathComponent()
                    let prefix = "\(model.id)_"
                    if let olds = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
                        for old in olds where old.lastPathComponent.hasPrefix(prefix) && old != finalURL {
                            try? FileManager.default.removeItem(at: old)
                        }
                    }
                    try? FileManager.default.removeItem(at: finalURL)
                    try data.write(to: finalURL, options: .atomic)
                    return .success(finalURL.path)
                } catch {
                    return .failure(error)
                }
            }()
            let callbacks: [(Result<String, Error>) -> Void] = self.stateLock.locked {
                self.isDownloadingModel = false
                self.modelPct = 0
                self.modelProgressObservers.removeAll()
                let cbs = self.inFlightModelCompletions
                self.inFlightModelCompletions.removeAll()
                return cbs
            }
            callbacks.forEach { $0(result) }
        }
        obs = task.progress.observe(\.fractionCompleted, options: [.new]) { [weak self] prog, _ in
            guard let self else { return }
            let pct = min(99, max(0, Int((prog.fractionCompleted * 100.0).rounded())))
            let observers: [(Int) -> Void] = self.stateLock.locked {
                self.modelPct = pct
                return Array(self.modelProgressObservers.values)
            }
            observers.forEach { $0(pct) }
        }
        task.resume()
    }

    func download(avatarId: String, completion: @escaping (Result<String, Error>) -> Void) {
        if isDownloaded(avatarId), let existing = resolveLocalAvatarPath(for: avatarId) {
            DispatchQueue.main.async { completion(.success(existing)) }
            return
        }
        guard let meta = stateLock.locked({ catalog.first(where: { $0.id == avatarId }) }),
              !meta.archiveUrl.isEmpty, let url = URL(string: meta.archiveUrl) else {
            DispatchQueue.main.async { completion(.failure(CocoaError(.fileNoSuchFile))) }
            return
        }
        let shouldStart: Bool = stateLock.locked {
            if inFlightAvatarCompletions[avatarId] != nil {
                inFlightAvatarCompletions[avatarId]?.append(completion)
                return false
            }
            inFlightAvatarCompletions[avatarId] = [completion]
            return true
        }
        guard shouldStart else { return }
        DispatchQueue.main.async { self.downloadProgress[avatarId] = 0 }

        let finish: (Result<String, Error>) -> Void = { [weak self] result in
            guard let self else { return }
            let callbacks = self.stateLock.locked { self.inFlightAvatarCompletions.removeValue(forKey: avatarId) ?? [] }
            DispatchQueue.main.async {
                self.downloadProgress.removeValue(forKey: avatarId)
                callbacks.forEach { $0(result) }
            }
        }

        let needModel = stateLock.locked({ modelSpec != nil }) && resolveLocalModelPath() == nil
        let startAvatarDownload: () -> Void = { [weak self] in
            guard let self else { return }
            if let existing = self.resolveLocalAvatarPath(for: avatarId) {
                finish(.success(existing))
                return
            }
            var obs: NSKeyValueObservation?
            let task = URLSession.shared.downloadTask(with: url) { [weak self] tempURL, response, error in
                obs?.invalidate()
                guard let self else { return }
                let result: Result<String, Error> = {
                    if let error { return .failure(error) }
                    guard let http = response as? HTTPURLResponse, http.statusCode == 200, let tempURL else {
                        return .failure(CocoaError(.fileReadUnknown))
                    }
                    do {
                        let data = try Data(contentsOf: tempURL)
                        if meta.archiveBytes > 0 && Int64(data.count) != meta.archiveBytes {
                            return .failure(CocoaError(.fileReadCorruptFile))
                        }
                        if !meta.archiveSha256.isEmpty && self.sha256Hex(data).lowercased() != meta.archiveSha256.lowercased() {
                            return .failure(CocoaError(.fileReadCorruptFile))
                        }
                        let finalURL = self.avatarFileURL(for: meta)
                        let dir = finalURL.deletingLastPathComponent()
                        let prefix = "\(meta.id)_"
                        if let olds = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
                            for old in olds where old.lastPathComponent.hasPrefix(prefix) && old != finalURL {
                                try? FileManager.default.removeItem(at: old)
                            }
                        }
                        try? FileManager.default.removeItem(at: finalURL)
                        try data.write(to: finalURL, options: .atomic)
                        return .success(finalURL.path)
                    } catch {
                        return .failure(error)
                    }
                }()
                finish(result)
            }
            obs = task.progress.observe(\.fractionCompleted, options: [.new]) { [weak self] prog, _ in
                let raw = prog.fractionCompleted
                let pct = needModel
                    ? min(99, max(30, Int((30.0 + raw * 70.0).rounded())))
                    : min(99, max(0, Int((raw * 100.0).rounded())))
                DispatchQueue.main.async {
                    if self?.downloadProgress[avatarId] != pct { self?.downloadProgress[avatarId] = pct }
                }
            }
            task.resume()
        }

        if needModel {
            ensureModelDownloaded(for: avatarId, onProgress: { [weak self] mp in
                let pct = min(30, max(0, Int((Double(mp) * 0.30).rounded())))
                DispatchQueue.main.async {
                    if self?.downloadProgress[avatarId] != pct { self?.downloadProgress[avatarId] = pct }
                }
            }, completion: { result in
                switch result {
                case .success: startAvatarDownload()
                case .failure(let err): finish(.failure(err))
                }
            })
        } else {
            startAvatarDownload()
        }
    }
}
