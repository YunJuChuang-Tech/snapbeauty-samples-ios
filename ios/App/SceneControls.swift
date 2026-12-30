import SwiftUI

struct SceneView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var effects = EffectsStore()
    @StateObject private var session: SceneSession
    @State private var roomPresented = false
    @State private var morePresented = false
    @State private var aboutPresented = false
    @State private var panelCollapsed = false
    @State private var visible = false
    init(scene: SampleScene) { _session = StateObject(wrappedValue: SceneSession(scene: scene)) }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                #if !SB_CAMERA_ONLY
                Button { dismiss() } label: { Text("‹").font(.system(size: 26)).frame(width: 24, height: 34) }
                    .accessibilityLabel("返回场景列表").accessibilityIdentifier("scene-back")
                #endif
                SampleMark().stroke(accent, style: StrokeStyle(lineWidth: 2, lineCap: .round)).frame(width: 24, height: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text("SNAPBEAUTY").font(.system(size: 12, weight: .bold)).tracking(1.3)
                    Text("SAMPLES  /  \(session.scene.name)").font(.system(size: 9)).foregroundColor(.secondary)
                }
                Spacer()
                Button("关于·试用") { aboutPresented = true }
                    .font(.system(size: 10)).foregroundColor(accent)
                    .padding(.horizontal, 9).padding(.vertical, 4)
                    .background(Color(red: 0.17, green: 0.20, blue: 0.18).opacity(0.65)).cornerRadius(12)
                    .accessibilityIdentifier("demo-about")
                Text(String(format: "%02d", session.scene.rawValue + 1)).font(.system(size: 11, design: .monospaced)).foregroundColor(accent)
            }.padding(.horizontal, 14).padding(.vertical, 5).background(ink)
            ZStack(alignment: .bottom) {
                VideoPreview(session: session)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        guard session.scene != .trtc else { return }
                        effects.snapshot.original = false
                        withAnimation(.timingCurve(0.2, 0, 0, 1, duration: 0.24)) { panelCollapsed.toggle() }
                    }
                VStack {
                    HStack(spacing: 8) {
                        HStack(spacing: 6) {
                            Text(session.status).font(.system(size: 10)).lineLimit(2)
                            if session.effectUnavailable {
                                Button("重试美颜") { session.retryEffects() }.font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(accent).accessibilityIdentifier("retry-effects")
                            }
                        }.padding(.horizontal, 10).padding(.vertical, 6).background(ink.opacity(0.55)).cornerRadius(14)
                        Spacer(minLength: 4)
                        HStack(spacing: 2) {
                            Button { effects.applyGenderPreset(false) } label: {
                                Text("女生").font(.system(size: 11, weight: effects.malePreset ? .regular : .bold))
                                    .foregroundColor(effects.malePreset ? .white : ink)
                                    .padding(.horizontal, 10).padding(.vertical, 4)
                                    .background(effects.malePreset ? Color.clear : accent).cornerRadius(12)
                            }.accessibilityIdentifier("preset-female")
                            Button { effects.applyGenderPreset(true) } label: {
                                Text("男生").font(.system(size: 11, weight: effects.malePreset ? .bold : .regular))
                                    .foregroundColor(effects.malePreset ? ink : .white)
                                    .padding(.horizontal, 10).padding(.vertical, 4)
                                    .background(effects.malePreset ? accent : Color.clear).cornerRadius(12)
                            }.accessibilityIdentifier("preset-male")
                        }.padding(3).background(ink.opacity(0.62)).cornerRadius(15)
                        Button { session.flip() } label: {
                            Text("翻转").font(.system(size: 11)).padding(.horizontal, 11).padding(.vertical, 6)
                                .background(ink.opacity(0.62)).cornerRadius(15)
                        }.accessibilityLabel("切换前后摄像头").disabled(!session.running)
                    }
                    HStack { Spacer(); if session.joined { RemotePreview(view: session.remoteView).frame(width: 108, height: 144).cornerRadius(16) } }
                    Spacer()
                }.padding(.horizontal, 12).padding(.top, 10)
                if session.cameraDenied || session.cameraUnavailable {
                    VStack(spacing: 14) {
                        Text(session.cameraDenied ? "让美好进入画面" : "暂时无法预览").font(.title2.bold())
                        Text(session.status).font(.subheadline).foregroundColor(.secondary).multilineTextAlignment(.center)
                        Button(session.cameraDenied ? "开启相机权限" : "重试") {
                            if session.cameraDenied { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
                            else { session.start() }
                        }.padding(.horizontal, 24).padding(.vertical, 12).background(accent).foregroundColor(ink).cornerRadius(24)
                    }.padding(28).background(ink.opacity(0.94)).cornerRadius(24).padding(.bottom, session.scene == .trtc ? 220 : 180)
                }
                VStack(spacing: 0) {
                    if session.scene == .trtc { trtcControls }
                    else {
                        if session.scene != .camera { roomControls }
                        HStack(spacing: 8) {
                            Spacer()
                            Button { effects.reset() } label: {
                                Text("重置").font(.system(size: 11)).foregroundColor(.white)
                                    .padding(.horizontal, 11).frame(height: 28).background(ink.opacity(0.62)).cornerRadius(14)
                            }.accessibilityLabel("重置全部效果").accessibilityIdentifier("reset-effects")
                            CompareControl(effects: effects).frame(width: 98, height: 28)
                        }.padding(.horizontal, 12).padding(.bottom, 6)
                        EffectsPanel(effects: effects, collapsed: $panelCollapsed)
                    }
                }
            }.clipped()
        }.background(ink).navigationBarHidden(true).buttonStyle(SceneButtonStyle())
            .accessibilityHidden(roomPresented || morePresented)
            .onReceive(effects.$snapshot) { session.update($0) }
            .onAppear { visible = true; session.update(effects.snapshot); session.start() }
            .onDisappear { visible = false; effects.snapshot.original = false; session.stop() }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { _ in
                effects.snapshot.original = false; session.stop()
                DemoAnalytics.shared.trackSessionDepth()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.willTerminateNotification)) { _ in
                DemoAnalytics.shared.trackSessionDepth()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in if visible { session.start() } }
            .sheet(isPresented: $aboutPresented) { DemoAboutSheet() }
            .sheet(isPresented: $roomPresented) { RoomForm(scene: session.scene, microphone: session.microphoneEnabled) { fields in session.join(fields) } }
            .sheet(isPresented: $morePresented, onDismiss: { effects.snapshot.original = false }) {
                NavigationView {
                    VStack { EffectControls(effects: effects); Spacer() }.padding(20).background(panel)
                        .navigationTitle("美肤 · 美型 · 妆容 · 滤镜").navigationBarTitleDisplayMode(.inline)
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("完成") { morePresented = false } } }
                }
            }
    }
    private var mic: some View {
        Toggle("麦克风", isOn: Binding(get: { session.microphoneEnabled }, set: { session.setMicrophone($0) }))
            .font(.system(size: 12)).fixedSize().disabled(session.joining).accessibilityIdentifier("microphone")
    }
    private var roomControls: some View {
        VStack(spacing: 7) {
            HStack { Text(session.roomStatus).font(.system(size: 11)); Spacer(minLength: 8); mic }
            HStack(spacing: 8) {
                sceneButton(session.scene == .agora ? "加入频道" : "加入房间", highlighted: true) { roomPresented = true }
                    .disabled(session.joined || session.joining).accessibilityIdentifier("join-room")
                sceneButton(session.scene == .agora ? "退出频道" : "退出房间") { session.leave() }
                    .disabled(!session.joined && !session.joining).accessibilityIdentifier("leave-room")
            }
            Text("只在加入后发送画面 · 切到后台自动退出").font(.system(size: 10)).foregroundColor(.secondary).frame(maxWidth: .infinity, alignment: .leading)
        }.padding(.horizontal, 20).padding(.vertical, 10).background(ink)
    }
    private var trtcControls: some View {
        VStack(spacing: 10) {
            Text(session.roomStatus).font(.system(size: 12)).frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 6) {
                sceneButton("仅预览") { session.start() }.disabled(session.running || session.joining || session.joined).accessibilityIdentifier("start-preview")
                sceneButton("加入房间", highlighted: true) { roomPresented = true }.disabled(session.joining || session.joined).accessibilityIdentifier("join-room")
                sceneButton("停止") { effects.snapshot.original = false; session.stop() }.disabled(!session.running && !session.joining && !session.joined).accessibilityIdentifier("stop-preview")
            }
            HStack(spacing: 10) {
                Text("磨皮").font(.system(size: 13))
                Slider(value: Binding(get: { Double(effects.snapshot.values[0]) }, set: { effects.snapshot.values[0] = Float($0) }), in: 0...1, step: 0.01).accessibilityLabel("磨皮强度")
                Button("更多效果") { morePresented = true }.font(.system(size: 12)).padding(12).background(ink).cornerRadius(18).accessibilityIdentifier("more-effects")
            }
            HStack { mic; Spacer(); CompareControl(effects: effects, identifier: "trtc-compare-original").frame(width: 172, height: 48) }
            Text("麦克风默认关闭 · 切到后台自动退出房间").font(.system(size: 10)).foregroundColor(.secondary).frame(maxWidth: .infinity, alignment: .leading)
        }.padding(.horizontal, 20).padding(.vertical, 14).background(panel).cornerRadius(24)
    }
    private func sceneButton(_ title: String, highlighted: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(title).font(.system(size: 12)).frame(maxWidth: .infinity).frame(height: 44)
            .foregroundColor(highlighted ? ink : .white).background(highlighted ? accent : Color(red: 0.19, green: 0.23, blue: 0.19)).cornerRadius(18) }
    }
}

private struct SceneButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
    }
}

struct EffectsPanel: View {
    @ObservedObject var effects: EffectsStore
    @Binding var collapsed: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drag: CGFloat = 0
    @State private var dragging = false
    @State private var top: CGFloat = 0
    private let contentHeight: CGFloat = 108
    private var revealed: CGFloat { max(0, min(contentHeight, (collapsed ? 0 : contentHeight) - drag)) }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Capsule().fill(Color.white.opacity(0.45)).frame(width: 26, height: 3)
                Text(collapsed ? "展开效果面板  ↑" : "收起面板  ↓").font(.system(size: 10)).foregroundColor(accent)
            }.frame(maxWidth: .infinity).frame(height: 28).contentShape(Rectangle())
                .onTapGesture { settle(!collapsed) }.accessibilityAddTraits(.isButton).accessibilityAction { settle(!collapsed) }
                .accessibilityLabel("效果面板").accessibilityValue(collapsed ? "已收起" : "已展开").accessibilityIdentifier("effect-panel-handle")
            EffectControls(effects: effects).padding(.bottom, 6).frame(height: contentHeight, alignment: .top)
                .frame(height: revealed, alignment: .top).clipped().accessibilityHidden(collapsed && !dragging)
        }.padding(.horizontal, 14)
            .background(GeometryReader { geometry in Color.clear.preference(key: PanelTop.self, value: geometry.frame(in: .global).minY) })
            .onPreferenceChange(PanelTop.self) { top = $0 }
            .background(LinearGradient(colors: [ink.opacity(0.54), ink.opacity(0.76)], startPoint: .top, endPoint: .bottom))
            .cornerRadius(20)
            .simultaneousGesture(DragGesture(minimumDistance: 10, coordinateSpace: .global).onChanged { value in
                // Horizontal option swipes and slider gestures retain their own interaction.
                let dy = value.translation.height, dx = value.translation.width
                guard dragging || abs(dy) > abs(dx) else { return }
                let localStartY = value.startLocation.y - top
                guard dragging || collapsed || !(26...64).contains(localStartY) else { return }
                if !dragging {
                    guard (collapsed && dy < 0) || (!collapsed && dy > 0) else { return }
                    dragging = true; effects.snapshot.original = false
                }
                drag = dy
            }.onEnded { value in
                guard dragging else { return }
                let predicted = (collapsed ? 0 : contentHeight) - value.predictedEndTranslation.height
                settle(predicted < contentHeight / 2)
            })
    }
    private func settle(_ value: Bool) {
        effects.snapshot.original = false
        withAnimation(reduceMotion ? nil : .timingCurve(0.2, 0, 0, 1, duration: 0.24)) { collapsed = value; drag = 0; dragging = false }
    }
}

private struct PanelTop: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

struct EffectControls: View {
    @ObservedObject var effects: EffectsStore
    @ObservedObject private var stickerStore = StickerAssetStore.shared
    @ObservedObject private var avatarStore = AvatarAssetStore.shared
    @State private var settingsPresented = false
    @State private var pendingDownloadId: String? = nil
    @State private var pendingAvatarDownloadId: String? = nil
    private let categories = ["美肤", "美型", "妆容", "滤镜", "口红", "腮红", "眉毛", "眼妆", "贴纸", "手势", "暗光", "背景", "追光", "绿幕", "3D头像"]
    private var selectedID: String {
        switch effects.category {
        case 0, 1: return "parameter-\(effects.selectedIndex)"
        case 2: return "style-\(effects.snapshot.style)"
        case 3: return "filter-\(effects.snapshot.filter)"
        case 4: return "lipstick-\(effects.snapshot.lipstick)"
        case 5: return "blush-\(effects.snapshot.blush)"
        case 6: return "eyebrow-\(effects.snapshot.eyebrow)"
        case 7: return "eyemakeup-\(effects.snapshot.eyeMakeup)"
        case 8:
            let key = Effects.stickers.contains(where: { !$0.key.isEmpty && $0.key != "anchor_hud" && $0.key == effects.snapshot.sticker }) ? effects.snapshot.sticker : ""
            return "sticker-\(key)"
        case 9:
            let key = Effects.gestures.contains(where: { !$0.key.isEmpty && $0.key != "anchor_hud" && $0.key == effects.snapshot.sticker }) ? effects.snapshot.sticker : ""
            return "gesture-\(key)"
        case 10: return "lowlight-\(effects.snapshot.lowLight)"
        case 11: return "bg-\(effects.snapshot.background)"
        case 12: return "studio-\(effects.snapshot.studioLighting)"
        case 13:
            let key = Effects.chromaKeys.indices.contains(effects.chromaSubTab) ? Effects.chromaKeys[effects.chromaSubTab].key : ""
            return "chroma-\(key)"
        case 14: return "avatar-\(effects.snapshot.avatar)"
        default: return "parameter-0"
        }
    }
    var body: some View {
        VStack(spacing: 0) {
            if effects.category == 14 {
                HStack(spacing: 8) {
                    Text("显示模式").font(.system(size: 11)).foregroundColor(.secondary).accessibilityIdentifier("effect-current-name")
                    HStack(spacing: 2) {
                        Button { effects.snapshot.avatarMode = "replace_bg" } label: {
                            Text("头像").font(.system(size: 11, weight: effects.snapshot.avatarMode != "head_overlay" ? .bold : .regular))
                                .foregroundColor(effects.snapshot.avatarMode != "head_overlay" ? ink : .white)
                                .padding(.horizontal, 14).padding(.vertical, 4)
                                .background(effects.snapshot.avatarMode != "head_overlay" ? accent : Color.clear).cornerRadius(12)
                        }.accessibilityIdentifier("avatar-mode-bg")
                        Button { effects.snapshot.avatarMode = "head_overlay" } label: {
                            Text("AR头套").font(.system(size: 11, weight: effects.snapshot.avatarMode == "head_overlay" ? .bold : .regular))
                                .foregroundColor(effects.snapshot.avatarMode == "head_overlay" ? ink : .white)
                                .padding(.horizontal, 14).padding(.vertical, 4)
                                .background(effects.snapshot.avatarMode == "head_overlay" ? accent : Color.clear).cornerRadius(12)
                        }.accessibilityIdentifier("avatar-mode-ar")
                    }.padding(2).background(Color(red: 0.17, green: 0.20, blue: 0.18).opacity(0.75)).cornerRadius(14)
                    Spacer()
                }.frame(height: 32)
            } else {
                HStack(spacing: 6) {
                    Text(effects.currentTitle).font(.system(size: 11)).lineLimit(1).accessibilityIdentifier("effect-current-name")
                    Slider(value: Binding(get: { Double(effects.currentSliderValue) }, set: { effects.currentSliderValue = Float($0) }), in: 0...1, step: 0.01, onEditingChanged: { editing in
                        if !editing { trackSliderFeature() }
                    })
                        .accessibilityLabel("\(effects.currentTitle)强度").accessibilityIdentifier("effect-slider").disabled(!effects.amountEnabled)
                    Text(effects.displayValue()).font(.system(size: 12, design: .monospaced)).foregroundColor(accent).frame(width: 30, alignment: .trailing).accessibilityIdentifier("effect-amount")
                    if effects.canRestoreCurrent {
                        Button("恢复默认") { effects.restoreCurrent() }.font(.system(size: 10)).foregroundColor(.secondary)
                            .accessibilityLabel("\(effects.currentTitle)恢复默认").accessibilityIdentifier("restore-current")
                    }
                }.frame(height: 32)
            }
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        switch effects.category {
                        case 0, 1:
                            ForEach(effects.category == 0 ? Effects.skin : Effects.shape) { item in
                                choice(item.name, id: "parameter-\(item.index)", selected: effects.selectedIndex == item.index, adjusted: effects.adjusted(item.index)) {
                                    if effects.category == 0 { effects.selectedSkin = item.index } else { effects.selectedShape = item.index }
                                }
                            }
                        case 2:
                            ForEach(Effects.styles) { item in
                                choice(item.name, id: "style-" + item.key, selected: effects.snapshot.style == item.key) {
                                    effects.snapshot.selectStyle(item.key)
                                    if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "makeup", preset: item.key) }
                                }
                            }
                        case 3:
                            ForEach(effects.filters) { item in
                                choice(item.name, id: "filter-" + item.key, selected: effects.snapshot.filter == item.key) {
                                    effects.snapshot.selectFilter(item.key)
                                    if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "filter", preset: item.key) }
                                }
                            }
                        case 4:
                            ForEach([EffectChoice(key: "", name: "无")] + Effects.lipsticks.map(\.choice)) { item in
                                choice(item.name, id: "lipstick-" + item.key, selected: effects.snapshot.lipstick == item.key) {
                                    effects.snapshot.lipstick = item.key
                                    if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "makeup", preset: "lipstick_\(item.key)") }
                                }
                            }
                        case 5:
                            ForEach(Effects.blushes) { item in
                                choice(item.name, id: "blush-" + item.key, selected: effects.snapshot.blush == item.key) {
                                    effects.snapshot.blush = item.key
                                    if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "makeup", preset: "blush_\(item.key)") }
                                }
                            }
                        case 6:
                            ForEach(Effects.eyebrows) { item in
                                choice(item.name, id: "eyebrow-" + item.key, selected: effects.snapshot.eyebrow == item.key) {
                                    effects.snapshot.eyebrow = item.key
                                    if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "makeup", preset: "eyebrow_\(item.key)") }
                                }
                            }
                        case 7:
                            ForEach(Effects.eyeMakeups) { item in
                                choice(item.name, id: "eyemakeup-" + item.key, selected: effects.snapshot.eyeMakeup == item.key) {
                                    effects.snapshot.eyeMakeup = item.key
                                    if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "makeup", preset: item.key) }
                                }
                            }
                        case 8:
                            let faceItems = stickerStore.stickers
                            let hasFaceSticker = faceItems.contains(where: { !$0.key.isEmpty && $0.key != "anchor_hud" && $0.key == effects.snapshot.sticker })
                            ForEach(faceItems) { item in
                                let isAnchor = item.key == "anchor_hud"
                                let picked = isAnchor ? effects.snapshot.anchorHud : (item.key.isEmpty ? !hasFaceSticker : effects.snapshot.sticker == item.key)
                                let pct = (!isAnchor && !item.key.isEmpty) ? stickerStore.downloadProgress[item.key] : nil
                                let ready = isAnchor || item.key.isEmpty || stickerStore.isDownloaded(item.key)
                                let title = pct != nil ? "\(item.name) \(pct!)%" : (ready ? item.name : "\(item.name) ↓")
                                choice(title, id: "sticker-" + item.key, selected: picked, adjusted: pct != nil && !picked) {
                                    if isAnchor {
                                        effects.snapshot.anchorHud.toggle()
                                    } else if item.key.isEmpty || stickerStore.isDownloaded(item.key) {
                                        pendingDownloadId = nil
                                        effects.snapshot.sticker = item.key
                                        if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "sticker", preset: item.key) }
                                    } else {
                                        pendingDownloadId = item.key
                                        stickerStore.download(packId: item.key) { result in
                                            if case .success = result, pendingDownloadId == item.key {
                                                pendingDownloadId = nil
                                                effects.snapshot.sticker = item.key
                                                DemoAnalytics.shared.trackFeatureTry(module: "sticker", preset: item.key)
                                            } else if pendingDownloadId == item.key {
                                                pendingDownloadId = nil
                                            }
                                        }
                                    }
                                }
                            }
                        case 9:
                            let gestureItems = stickerStore.gestures
                            let hasGesture = gestureItems.contains(where: { !$0.key.isEmpty && $0.key != "anchor_hud" && $0.key == effects.snapshot.sticker })
                            ForEach(gestureItems) { item in
                                let isAnchor = item.key == "anchor_hud"
                                let picked = isAnchor ? effects.snapshot.anchorHud : (item.key.isEmpty ? !hasGesture : effects.snapshot.sticker == item.key)
                                let pct = (!isAnchor && !item.key.isEmpty) ? stickerStore.downloadProgress[item.key] : nil
                                let ready = isAnchor || item.key.isEmpty || stickerStore.isDownloaded(item.key)
                                let title = pct != nil ? "\(item.name) \(pct!)%" : (ready ? item.name : "\(item.name) ↓")
                                choice(title, id: "gesture-" + item.key, selected: picked, adjusted: pct != nil && !picked) {
                                    if isAnchor {
                                        effects.snapshot.anchorHud.toggle()
                                    } else if item.key.isEmpty || stickerStore.isDownloaded(item.key) {
                                        pendingDownloadId = nil
                                        effects.snapshot.sticker = item.key
                                        if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "gesture", preset: item.key) }
                                    } else {
                                        pendingDownloadId = item.key
                                        stickerStore.download(packId: item.key) { result in
                                            if case .success = result, pendingDownloadId == item.key {
                                                pendingDownloadId = nil
                                                effects.snapshot.sticker = item.key
                                                DemoAnalytics.shared.trackFeatureTry(module: "gesture", preset: item.key)
                                            } else if pendingDownloadId == item.key {
                                                pendingDownloadId = nil
                                            }
                                        }
                                    }
                                }
                            }
                        case 10:
                            ForEach(Effects.lowLights) { item in
                                choice(item.name, id: "lowlight-" + item.key, selected: effects.snapshot.lowLight == item.key) {
                                    effects.snapshot.lowLight = item.key
                                    if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "retouch", preset: "lowlight_\(item.key)") }
                                }
                            }
                        case 11:
                            ForEach(Effects.backgrounds) { item in
                                choice(item.name, id: "bg-" + item.key, selected: effects.snapshot.background == item.key) {
                                    effects.snapshot.background = item.key
                                    if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "segmentation", preset: item.key) }
                                }
                            }
                        case 12:
                            ForEach(Effects.studioLights) { item in
                                choice(item.name, id: "studio-" + item.key, selected: effects.snapshot.studioLighting == item.key) {
                                    effects.snapshot.studioLighting = item.key
                                    if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "retouch", preset: "studio_\(item.key)") }
                                }
                            }
                        case 13:
                            ForEach(Array(Effects.chromaKeys.enumerated()), id: \.offset) { idx, item in
                                let picked = idx == effects.chromaSubTab
                                let activeMode = !effects.snapshot.chromaMode.isEmpty && item.key == effects.snapshot.chromaMode && !picked
                                choice(item.name, id: "chroma-" + item.key, selected: picked, adjusted: activeMode) {
                                    effects.selectChroma(item.key)
                                    if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "segmentation", preset: "chroma_\(item.key)") }
                                }
                            }
                        default:
                            let avatarItems = avatarStore.avatars
                            ForEach(avatarItems) { item in
                                let isHud = item.key == "avatar_hud"
                                let picked = isHud ? effects.snapshot.avatarHud : effects.snapshot.avatar == item.key
                                let pct = (!isHud && !item.key.isEmpty) ? avatarStore.downloadProgress[item.key] : nil
                                let ready = isHud || item.key.isEmpty || avatarStore.isDownloaded(item.key)
                                let title = pct != nil ? "\(item.name) \(pct!)%" : (ready ? item.name : "\(item.name) ↓")
                                choice(title, id: "avatar-" + item.key, selected: picked, adjusted: pct != nil && !picked) {
                                    if isHud {
                                        effects.snapshot.avatarHud.toggle()
                                    } else if item.key.isEmpty || avatarStore.isDownloaded(item.key) {
                                        pendingAvatarDownloadId = nil
                                        effects.snapshot.avatar = item.key
                                        if !item.key.isEmpty { DemoAnalytics.shared.trackFeatureTry(module: "avatar_3d", preset: item.key) }
                                    } else {
                                        pendingAvatarDownloadId = item.key
                                        avatarStore.download(avatarId: item.key) { result in
                                            if case .success = result, pendingAvatarDownloadId == item.key {
                                                pendingAvatarDownloadId = nil
                                                effects.snapshot.avatar = item.key
                                                DemoAnalytics.shared.trackFeatureTry(module: "avatar_3d", preset: item.key)
                                            } else if pendingAvatarDownloadId == item.key {
                                                pendingAvatarDownloadId = nil
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }.padding(.horizontal, 2).frame(height: 34)
                }.accessibilityIdentifier("effect-options")
                    .onChange(of: selectedID) { id in withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo(id, anchor: .center) } }
                    .onAppear {
                        proxy.scrollTo(selectedID, anchor: .center)
                        stickerStore.refreshManifest()
                        avatarStore.refreshManifest()
                    }
            }.frame(height: 36)
            HStack(spacing: 4) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 2) {
                        ForEach(Array(categories.enumerated()), id: \.offset) { index, name in
                            Button {
                                if index == 8 || index == 9 { stickerStore.refreshManifest() }
                                if index == 14 { avatarStore.refreshManifest() }
                                effects.category = index
                            } label: {
                                Text(name).font(.system(size: 12, weight: effects.category == index ? .bold : .regular))
                                    .lineLimit(1).fixedSize()
                                    .foregroundColor(effects.category == index ? accent : .secondary)
                                    .padding(.horizontal, 8).frame(height: 32)
                            }.accessibilityIdentifier("effect-category-\(index)").accessibilityAddTraits(effects.category == index ? .isSelected : [])
                        }
                    }
                }
                Button("人脸设置") { settingsPresented = true }.font(.system(size: 10)).foregroundColor(accent)
                    .padding(.horizontal, 8).frame(height: 24).background(Color(red: 0.17, green: 0.20, blue: 0.18).opacity(0.65)).cornerRadius(12)
                    .accessibilityIdentifier("face-settings")
            }.frame(height: 34)
        }.sheet(isPresented: $settingsPresented) { FaceSettings(effects: effects) }
    }
    private func trackSliderFeature() {
        switch effects.category {
        case 0:
            let idx = effects.selectedSkin
            let isRetouch = (idx == 30 || idx == 31 || idx == 32 || idx == 33 || idx == 34 || idx == 35 || idx == 38)
            DemoAnalytics.shared.trackFeatureTry(module: isRetouch ? "retouch" : "skin_beauty", preset: "param_\(idx)")
        case 1:
            DemoAnalytics.shared.trackFeatureTry(module: "face_reshape", preset: "param_\(effects.selectedShape)")
        case 2, 4, 5, 6, 7:
            DemoAnalytics.shared.trackFeatureTry(module: "makeup", preset: "slider")
        case 3:
            DemoAnalytics.shared.trackFeatureTry(module: "filter", preset: effects.snapshot.filter.isEmpty ? "default" : effects.snapshot.filter)
        case 10, 12:
            DemoAnalytics.shared.trackFeatureTry(module: "retouch", preset: "slider")
        case 11, 13:
            DemoAnalytics.shared.trackFeatureTry(module: "segmentation", preset: "slider")
        default:
            break
        }
    }
    private func choice(_ name: String, id: String, selected: Bool, adjusted: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(name).font(.system(size: 11)).lineLimit(1).fixedSize().padding(.horizontal, 11).frame(minWidth: 46).frame(height: 28)
                .foregroundColor(selected ? ink : .white).background(selected ? accent : Color(red: 0.17, green: 0.20, blue: 0.18).opacity(0.55)).cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(adjusted && !selected ? accent : .clear, lineWidth: 1))
        }.id(id).accessibilityIdentifier(id).accessibilityLabel(adjusted ? "\(name)，已调整" : name)
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct CompareControl: View {
    @ObservedObject var effects: EffectsStore
    var identifier = "compare-original"
    var body: some View {
        Text(effects.snapshot.original ? "正在查看原图" : "按住对比原图").font(.system(size: 11, weight: .bold))
            .foregroundColor(ink).frame(maxWidth: .infinity, maxHeight: .infinity).background(accent.opacity(0.88)).cornerRadius(14).contentShape(Rectangle())
            // Set the flag on touch down / up directly; onChange of a GestureState is not delivered reliably.
            .highPriorityGesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in if !effects.snapshot.original { effects.snapshot.original = true } }
                .onEnded { _ in effects.snapshot.original = false })
            .onDisappear { effects.snapshot.original = false }
            .accessibilityAddTraits(.isButton).accessibilityLabel("按住查看原图，松开恢复效果").accessibilityIdentifier(identifier)
            .accessibilityValue(effects.snapshot.original ? "原图" : "效果")
            .accessibilityAction { effects.snapshot.original.toggle() }
    }
}

struct FaceSettings: View {
    @ObservedObject var effects: EffectsStore
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("多人脸处理"), footer: Text("支持同时追踪与美颜 1–4 张人脸，需授权包含 multiface。")) {
                    Picker("最大人脸数", selection: $effects.snapshot.maxFaces) {
                        ForEach(1...4, id: \.self) { count in
                            Text("\(count) 人").tag(count)
                        }
                    }.pickerStyle(.segmented).accessibilityIdentifier("max-faces-picker")
                        .onChange(of: effects.snapshot.maxFaces) { count in
                            if count > 1 { DemoAnalytics.shared.trackFeatureTry(module: "multi_face", preset: "faces_\(count)") }
                        }
                }
                Section(header: Text("自适应帧预算"), footer: Text("设为「不限」时始终按最大人脸数处理；设定毫秒上限后超时将自动降级人数。")) {
                    Picker("帧预算", selection: $effects.snapshot.frameBudgetMs) {
                        Text("不限").tag(Float(0))
                        Text("33 ms").tag(Float(33.3))
                        Text("50 ms").tag(Float(50.0))
                    }.pickerStyle(.segmented).accessibilityIdentifier("frame-budget-picker")
                }
            }.navigationTitle("人脸设置").navigationBarTitleDisplayMode(.inline).toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("完成") { dismiss() } }
            }
        }
    }
}

struct ActionGlyph: Shape {
    enum Kind { case flip, reset }
    let kind: Kind
    func path(in rect: CGRect) -> Path {
        var path = Path()
        if kind == .flip {
            path.addRoundedRect(in: CGRect(x: 6, y: 9, width: 20, height: 15), cornerSize: CGSize(width: 3, height: 3))
            path.addEllipse(in: CGRect(x: 12.5, y: 12.5, width: 7, height: 7))
            path.move(to: CGPoint(x: 9, y: 5)); path.addLine(to: CGPoint(x: 23, y: 5)); path.addLine(to: CGPoint(x: 20, y: 2))
            path.move(to: CGPoint(x: 23, y: 28)); path.addLine(to: CGPoint(x: 9, y: 28)); path.addLine(to: CGPoint(x: 12, y: 31))
        } else {
            path.addArc(center: CGPoint(x: 16, y: 16), radius: 9, startAngle: .degrees(-60), endAngle: .degrees(230), clockwise: false)
            path.move(to: CGPoint(x: 6, y: 7)); path.addLine(to: CGPoint(x: 7, y: 14)); path.addLine(to: CGPoint(x: 13, y: 11))
        }
        // Normalize our own 32-unit geometric icon to the requested bounds.
        return path.applying(CGAffineTransform(scaleX: rect.width / 32, y: rect.height / 32))
    }
}
