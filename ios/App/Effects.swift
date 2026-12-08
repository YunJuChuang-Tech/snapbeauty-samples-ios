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
    }
    static let stickerCatalog: [StickerMeta] = {
        struct Manifest: Decodable {
            struct Entry: Decodable {
                let id: String
                let name: String?
                let category: String?
                let description: String?
            }
            let packs: [Entry]
        }
        struct PackConfig: Decodable {
            let id: String?
            let name: String?
            let category: String?
            let description: String?
        }
        let dir = Bundle.main.bundleURL.appendingPathComponent("Assets/stickers")
        var list: [StickerMeta] = []
        var seen = Set<String>()
        if let data = try? Data(contentsOf: dir.appendingPathComponent("manifest.json")),
           let manifest = try? JSONDecoder().decode(Manifest.self, from: data) {
            for p in manifest.packs where seen.insert(p.id).inserted {
                list.append(StickerMeta(
                    id: p.id,
                    name: p.name ?? p.id,
                    category: p.category ?? "face",
                    description: p.description ?? ""
                ))
            }
        }
        // Also auto-discover any custom user-dropped `<pack_id>/config.json` not listed in manifest.json.
        if let children = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) {
            for folder in children.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
                let cfgURL = folder.appendingPathComponent("config.json")
                guard let data = try? Data(contentsOf: cfgURL),
                      let cfg = try? JSONDecoder().decode(PackConfig.self, from: data) else { continue }
                let pid = cfg.id ?? folder.lastPathComponent
                if seen.insert(pid).inserted {
                    list.append(StickerMeta(
                        id: pid,
                        name: cfg.name ?? pid,
                        category: cfg.category ?? "face",
                        description: cfg.description ?? ""
                    ))
                }
            }
        }
        return list
    }()
    static let stickers: [EffectChoice] = {
        let items = stickerCatalog.filter { $0.category != "gesture" }.map { EffectChoice(key: $0.id, name: $0.name) }
        return [.init(key: "", name: "关闭"), .init(key: "anchor_hud", name: "锚点 HUD")] + items
    }()
    static let gestures: [EffectChoice] = {
        let items = stickerCatalog.filter { $0.category == "gesture" }.map { EffectChoice(key: $0.id, name: $0.name) }
        return [.init(key: "", name: "关闭"), .init(key: "anchor_hud", name: "手势 HUD")] + items
    }()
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

    static func filters(at assets: URL) -> [EffectChoice] {
        let families = ["bright": "明亮", "rose": "玫瑰", "stylized": "个性", "mono": "黑白", "cool": "冷调",
                        "peach": "蜜桃", "warm": "暖调", "fresh": "清新", "muted": "柔灰", "natural": "自然"]
        // SDK built-in LUTs plus the CC BY-SA host filters this app registers itself (host-filters/luts).
        let files = ["snapbeauty/luts", "host-filters/luts"].flatMap {
            (try? FileManager.default.contentsOfDirectory(at: assets.appendingPathComponent($0), includingPropertiesForKeys: nil)) ?? []
        }
        return [.init(key: "", name: "原色")] + files.filter { $0.pathExtension == "png" }.sorted { $0.lastPathComponent < $1.lastPathComponent }.map {
            let key = $0.deletingPathExtension().lastPathComponent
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
    var blush = ""
    var blushStrength: Float = 0.50
    var eyebrow = ""
    var eyebrowStrength: Float = 0.58
    var eyeMakeup = ""
    var eyeMakeupStrength: Float = 0.75
    var sticker = ""
    var anchorHud = false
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
