// MARK: - Driver: Parallel Lines game layer
// Modified BCD Material (GPL-3.0 section 5): this block is appended to BCDAddGameLive.swift by the build workflow (December 2026).
// The touch layouts, the settings written onto the game's entry, the start screen and the pause screen that replace BCD's own.
// Includes work from BCD by thebcd69 (https://github.com/thebcd69/bcd-games), GPL-3.0 with BCD's section 7 terms.

// MARK: - The layouts

enum DPLMode: Equatable { case menu, film, map, foot, car }

/// Keys are the PC game's defaults (its UK manual, pages 6 and 7). A button's face name goes to DPLFace.
enum DPLControls {
    /// Not real keys: DPLModes.map catches them.
    static let gear: Int32 = 1003, pause: Int32 = 1004, openMap: Int32 = 1005, closeMap: Int32 = 1006, keyboard: Int32 = 1007, mouse: Int32 = 1008, back: Int32 = 1009

    private static func button(_ action: ControlAction, _ x: Double, _ y: Double, _ scale: Double, _ face: String) -> TouchControl {
        var c = TouchControl()
        c.nx = x
        c.ny = y
        c.scale = scale
        c.action = action
        c.face = TouchControl.Face(text: "pl:" + face)
        return c
    }

    private static func key(_ vk: Int32, _ x: Double, _ y: Double, _ scale: Double, _ face: String) -> TouchControl {
        button(.key(vk), x, y, scale, face)
    }

    /// The game's own display: speedometer bottom left, minimap bottom right, health, weapon and messages down the right edge
    /// of a 16:9 picture. On a wider screen the bars beside the picture take the right-hand buttons.
    static func list(_ mode: DPLMode, stuck: Bool = false) -> [TouchControl] {
        switch mode {
        case .film:
            return [key(gear, 0.10, 0.10, 0.7, "gear"), key(0x0D, 0.95, 0.62, 1.0, "ok"), key(0x1B, 0.95, 0.84, 0.9, "skip")]
        case .menu:
            var all = [
                key(gear, 0.10, 0.10, 0.7, "gear"), key(keyboard, 0.165, 0.10, 0.7, "keyboard"), key(mouse, 0.23, 0.10, 0.7, "mouse"),
                key(0x26, 0.16, 0.52, 0.95, "up"), key(0x28, 0.16, 0.84, 0.95, "down"),
                key(0x25, 0.09, 0.68, 0.95, "left"), key(0x27, 0.23, 0.68, 0.95, "right"),
                key(0x0D, 0.92, 0.62, 1.15, "ok"), key(0x1B, 0.92, 0.86, 0.95, "back"),
            ]
            if stuck { all.append(key(back, 0.295, 0.10, 0.7, "play")) }
            return all
        case .map:
            var all = [
                key(closeMap, 0.10, 0.10, 0.75, "back"),
                key(0x53, 0.09, 0.84, 0.9, "left"), key(0x57, 0.17, 0.84, 0.9, "right"),       // previous / next place
                button(.wheelUp, 0.95, 0.40, 0.85, "plus"), button(.wheelDown, 0.95, 0.60, 0.85, "minus"),
                key(0x20, 0.86, 0.86, 0.85, "info"), key(0x54, 0.95, 0.84, 0.95, "travel"),    // T: go to the chosen job
                button(.mouseLeft, 0.95, 0.20, 0.8, "pin"),                                     // waypoint
            ]
            if stuck { all.append(key(back, 0.17, 0.10, 0.7, "play")) }
            return all
        case .foot:
            var stick = TouchControl()
            stick.nx = 0.125
            stick.ny = 0.73
            stick.scale = 1.8
            stick.action = .joystickWASD
            stick.zone = TouchControl.DynamicZone(w: 0.30, h: 0.55, ox: 0, oy: 0, follow: true, hideIdle: nil)
            return [stick] + top + [
                key(0x20, 0.255, 0.90, 0.8, "crouch"),
                key(0x51, 0.095, 0.36, 0.75, "action"),
                button(.mouseLeft, 0.94, 0.50, 1.2, "shoot"),
                button(.mouseRight, 0.95, 0.74, 0.95, "lock"),
                key(0x52, 0.95, 0.92, 0.75, "reload"),
                button(.wheelUp, 0.70, 0.90, 0.8, "weapon"),
                key(0x46, 0.625, 0.90, 0.75, "holster"),
                key(0x45, 0.70, 0.70, 0.95, "car"),
            ]
        case .car:
            return top + [
                key(0x41, 0.095, 0.49, 1.2, "left"),
                key(0x44, 0.20, 0.49, 1.2, "right"),
                key(0x53, 0.95, 0.80, 1.1, "brake"),
                key(0x57, 0.94, 0.53, 1.3, "gas"),
                key(0x20, 0.70, 0.88, 0.95, "handbrake"),
                key(0x33, 0.70, 0.67, 0.85, "nitro"),
                key(0x32, 0.62, 0.90, 0.75, "burnout"),
                button(.mouseMiddle, 0.30, 0.90, 0.75, "lookback"),   // hold, and drag to look round
                key(0xA2, 0.095, 0.29, 0.75, "horn"),
                key(0x43, 0.175, 0.29, 0.75, "camera"),
                button(.mouseLeft, 0.95, 0.30, 0.85, "shoot"),
                key(0x45, 0.95, 0.11, 0.8, "car"),
            ]
        }
    }

    private static var top: [TouchControl] {
        [key(pause, 0.10, 0.10, 0.7, "pause"), key(openMap, 0.165, 0.10, 0.7, "map"), key(gear, 0.23, 0.10, 0.7, "gear"),
         key(0x08, 0.295, 0.10, 0.7, "retry")]                         // Backspace: take the failed job again
    }
}

// MARK: - Which layout is up

/// The layout follows the game. dpl_state.asi writes one byte to C:\dpl_state.bin: low bits 0 no player, 1 on foot, 2 in a vehicle;
/// 0x10 the game's clock is stopped; 0x20 a film is playing. Entering a car never switches by the button, only by that byte.
@MainActor enum DPLModes {
    private(set) static var current = DPLMode.menu
    static var windowsPath = ""
    static var mouseOn = false                       // menus only
    nonisolated(unsafe) static var openMenu: (() -> Void)?
    private static var byte = -1
    private static var asked: DPLMode?               // .menu or .map: the player pressed Pause or Map
    private static var askedAt = 0.0
    private static var stuck = false
    private static var clockSeen = false             // the stopped clock has been read at least once: it can be trusted
    private static var timer: Timer?
    private static var file: URL { LibraryModel.drive.appendingPathComponent("dpl_state.bin") }

    static func start(path: String) {
        windowsPath = path
        byte = -1; asked = nil; stuck = false; mouseOn = false
        show(.menu, always: true)
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in MainActor.assumeIsolated { tick() } }
    }

    /// The layout for a state byte, with what the player last asked for.
    nonisolated static func layout(_ byte: Int, asked: DPLMode?) -> DPLMode {
        if byte & 0x20 != 0 { return .film }
        let world = byte & 0x0F
        if world == 0 { return .menu }
        if byte & 0x10 != 0 { return asked == .map ? .map : .menu }
        return world == 2 ? .car : .foot
    }

    private static func tick() {
        guard let b = (try? Data(contentsOf: file))?.first else { return }
        let now = ProcessInfo.processInfo.systemUptime
        if Int(b) != byte {
            byte = Int(b)
            stuck = false
            if byte & 0x10 != 0 { clockSeen = true } else { asked = nil }
            show(layout(byte, asked: asked))
        } else if asked != nil, !stuck, byte & 0x30 == 0, byte & 0x0F != 0, now - askedAt > 1.5 {
            stuck = true                             // the game did not report the pause: offer the way back by hand
            show(current, always: true)
        }
    }

    nonisolated static func map(_ event: BCDTouchEvent) -> BCDTouchEvent? {
        guard case .key(let code, let down) = event, code >= DPLControls.gear, code <= DPLControls.back else { return event }
        if !down {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { MainActor.assumeIsolated { lifted(code) } }
        }
        switch code {
        case DPLControls.pause: return .key(0x1B, down: down)
        case DPLControls.openMap, DPLControls.closeMap: return .key(0x09, down: down)
        default: return nil
        }
    }

    private static func lifted(_ code: Int32) {
        switch code {
        case DPLControls.gear: openMenu?()
        case DPLControls.keyboard: LibraryKeyboard.show()
        case DPLControls.mouse: mouseOn.toggle(); apply()
        case DPLControls.pause, DPLControls.openMap:
            asked = code == DPLControls.pause ? .menu : .map
            askedAt = ProcessInfo.processInfo.systemUptime
            stuck = false
            show(asked ?? .menu)
        case DPLControls.closeMap: if !clockSeen { toWorld() }
        case DPLControls.back: toWorld()
        default: break
        }
    }

    private static func toWorld() {
        asked = nil
        stuck = false
        show(layout(max(byte, 0) & 0x0F, asked: nil))
    }

    private static func show(_ mode: DPLMode, always: Bool = false) {
        guard always || mode != current else { return }
        current = mode
        if mode != .menu { mouseOn = false; LibraryKeyboard.hide() }
        TouchControlsModel.shared.controls = DPLControls.list(mode, stuck: stuck)
        apply()
    }

    /// Dragging moves the real mouse: the right half turns the camera in play, anywhere moves the map.
    static func apply() {
        let zone = current == .map ? "all" : (current == .foot || current == .car ? "right" : "")
        _ = BCDInputLive.shared.write(setting: "aim-zone", value: zone, windowsPath: windowsPath)
        _ = BCDInputLive.shared.write(setting: "aim-sens", value: "\(DPLSettings.look)", windowsPath: windowsPath)
        TouchMouseGate.override = current == .menu && mouseOn ? .on : .off
    }
}

// MARK: - Settings and what is written onto the game's entry

enum DPLSettings {
    private static let store = UserDefaults.standard
    /// Camera speed: 1 is two mouse counts for each point the finger moves.
    static var look: Double {
        get { let v = store.double(forKey: "dpl.look"); return v > 0 ? min(max(v, 0.5), 4) : 1.5 }
        set { store.set(newValue, forKey: "dpl.look") }
    }
    static var sharp: Bool {
        get { store.bool(forKey: "dpl.sharp") }
        set { store.set(newValue, forKey: "dpl.sharp") }
    }
    static var smooth: Bool {
        get { store.object(forKey: "dpl.smooth") == nil || store.bool(forKey: "dpl.smooth") }
        set { store.set(newValue, forKey: "dpl.smooth") }
    }
}

enum DPLDefaults {
    /// Runs before every start.
    @MainActor static func apply(_ entry: inout LibraryEntry) {
        entry.touchControls = true
        entry.controls = DPLControls.list(.menu)
        entry.controlLayout = nil
        entry.controlOpacity = 0.25
        entry.controlSize = 1.0
        entry.orientationLock = "landscape"
        entry.controllerMode = "dinput"
        entry.resolution = DPLSettings.sharp ? "1920x1080" : "1280x720"   // the game only knows 16:9
        entry.fpsMode = DPLSettings.smooth ? 1 : 3                          // 60 or 30
        entry.config = "# Driver: Parallel Lines defaults, written before every start\n"
            + "env.MADEIRA_TOUCH_MOUSE = 1\n"
            + "env.MADEIRA_DIRECT_CURSOR = 0\n"
            + "env.WINEDLLOVERRIDES = dinput8=n,b\n"   // the mod loader in the game's folder runs scripts\*.asi
        InputSettings.shared.directTouch = true
        InputSettings.shared.relative = false
        InputSettings.shared.touchMode = false
        writeFeel(for: entry)
        setenv("MADEIRA_DIRECT_CURSOR", "0", 1)
        prepare(entry.windowsPath)
        let path = entry.windowsPath
        DispatchQueue.main.async { MainActor.assumeIsolated { DPLModes.start(path: path) } }
    }

    /// Puts the loader and the plugin beside the game and skips the logo film. A dinput8.dll the player added is left alone.
    private static func prepare(_ windowsPath: String) {
        let fm = FileManager.default
        try? fm.removeItem(at: LibraryModel.drive.appendingPathComponent("dpl_state.bin"))
        let p = windowsPath.replacingOccurrences(of: "\\", with: "/")
        guard p.count > 3, p.lowercased().hasPrefix("c:/") else { return }
        let game = LibraryModel.drive.appendingPathComponent(String(p.dropFirst(3))).deletingLastPathComponent()
        guard let names = try? fm.contentsOfDirectory(atPath: game.path) else { return }
        if !names.contains(where: { $0.lowercased() == "dinput8.dll" }), let loader = DPLBundle.file("dinput8.dll") {
            try? fm.copyItem(at: loader, to: game.appendingPathComponent("dinput8.dll"))
        }
        let scripts = game.appendingPathComponent(names.first { $0.lowercased() == "scripts" } ?? "scripts", isDirectory: true)
        try? fm.createDirectory(at: scripts, withIntermediateDirectories: true)
        if let plugin = DPLBundle.file("dpl_state.asi"), let data = try? Data(contentsOf: plugin) {
            try? data.write(to: scripts.appendingPathComponent("dpl_state.asi"), options: .atomic)
        }
        for dir in names where dir.lowercased() == "fmv" {
            let films = game.appendingPathComponent(dir, isDirectory: true)
            for name in (try? fm.contentsOfDirectory(atPath: films.path)) ?? [] where name.lowercased() == "logo.xmv" {
                try? fm.moveItem(at: films.appendingPathComponent(name), to: films.appendingPathComponent(name + ".skipped"))
            }
        }
    }

    private static func writeFeel(for entry: LibraryEntry) {
        guard let url = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent(BCDSessionFeelFile.name) else { return }
        var all = BCDSessionFeelFile.decode(try? Data(contentsOf: url))
        let key = BCDSessionFeelFile.key(forWindowsPath: entry.windowsPath)
        var feel = all[key] ?? BCDSessionFeel()
        feel.floatingSticks = true
        feel.touchMouse = "1"
        feel.controlColor = "white"
        feel.hideAfter = nil
        all[key] = feel
        guard let data = BCDSessionFeelFile.encode(all) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)
    }
}

// MARK: - Start screen

struct DPLStartingScreen: View {
    @ObservedObject var feed: BCDStartingFeed
    let insets: EdgeInsets
    let act: (BCDStartingAction) -> Void

    var body: some View {
        let info = feed.info
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 18) {
                DPLTitle(size: 46)
                if let failure = info.failure {
                    Text(failure)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 520)
                    if info.canClose {
                        Button("Close") { act(.close) }.buttonStyle(.borderedProminent).tint(DPLBundle.red)
                    }
                } else {
                    ProgressView().tint(.white)
                    Text("Starting").font(.system(size: 15, weight: .medium)).foregroundStyle(.white.opacity(0.75))
                }
            }
            .padding(.horizontal, 24)
        }
    }
}

// MARK: - Pause screen

/// Draws nothing: the gear in our own layouts opens the menu.
struct DPLMenuButton: View {
    let dragging: Bool
    let open: () -> Void
    var body: some View {
        Color.clear.frame(width: 1, height: 1).allowsHitTesting(false).onAppear { DPLModes.openMenu = open }
    }
}

struct DPLPauseMenu: View {
    let insets: EdgeInsets
    let close: () -> Void
    @State private var sharp = DPLSettings.sharp
    @State private var smooth = DPLSettings.smooth
    @State private var look = DPLSettings.look
    @State private var showLicences = false
    @State private var confirmQuit = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.85).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    DPLTitle(size: 34)
                    if showLicences { licences } else { main }
                }
                .frame(maxWidth: 440)
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity)
            }
        }
        .foregroundStyle(.white)
        .onAppear { BCDPauseLive.pause() }
        .onDisappear {
            BCDPauseLive.resume()
            DPLModes.apply()
        }
        .confirmationDialog("Quit the game? Anything since the last save is lost.", isPresented: $confirmQuit, titleVisibility: .visible) {
            Button("Quit game", role: .destructive) {
                BCDSessionRecorder.closingOnPurpose()
                exit(0)
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var main: some View {
        VStack(spacing: 14) {
            Button { close() } label: {
                Text("Resume").font(.system(size: 17, weight: .semibold)).frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent).tint(DPLBundle.red)

            VStack(alignment: .leading, spacing: 4) {
                Text("Camera speed").font(.system(size: 15, weight: .semibold))
                Slider(value: $look, in: 0.5...4, step: 0.25)
                    .tint(DPLBundle.red)
                    .onChange(of: look) { _, new in DPLSettings.look = new }
                    .accessibilityLabel("Camera speed")
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Graphics").font(.system(size: 15, weight: .semibold))
                Picker("Picture", selection: $sharp) { Text("720p").tag(false); Text("1080p").tag(true) }
                    .pickerStyle(.segmented)
                    .onChange(of: sharp) { _, new in DPLSettings.sharp = new }
                Picker("Frame rate", selection: $smooth) { Text("30 FPS").tag(false); Text("60 FPS").tag(true) }
                    .pickerStyle(.segmented)
                    .onChange(of: smooth) { _, new in DPLSettings.smooth = new }
                Text("Applies the next time the game starts. Choose the same size in the game's video options.")
                    .font(.system(size: 12)).foregroundStyle(.white.opacity(0.6))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button { showLicences = true } label: { Text("Licences").frame(maxWidth: .infinity, minHeight: 40) }
                .buttonStyle(.bordered).tint(.white)
            Button(role: .destructive) { confirmQuit = true } label: { Text("Quit game").frame(maxWidth: .infinity, minHeight: 40) }
                .buttonStyle(.bordered)
        }
    }

    private var licences: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Licences").font(.system(size: 17, weight: .semibold))
            Text(verbatim: "Includes work from BCD by thebcd69 (https://github.com/thebcd69/bcd-games).").font(.system(size: 13))
            Text(verbatim: "This app is free software under the GNU General Public License version 3, with the additional terms of BCD's section 7. "
                 + "It also uses innoextract by Daniel Scharrer, Boost, Ultimate ASI Loader by ThirteenAG (MIT), and game information from ThirteenAG's "
                 + "WidescreenFixesPack (GPL-3.0). Source and build recipe: https://github.com/b4ttycre4se")
                .font(.system(size: 13)).foregroundStyle(.white.opacity(0.8))
            Text(verbatim: "Not made or endorsed by Ubisoft. No game files are included.")
                .font(.system(size: 13)).foregroundStyle(.white.opacity(0.8))
            Button { showLicences = false } label: { Text("Back").frame(maxWidth: .infinity, minHeight: 40) }
                .buttonStyle(.bordered).tint(.white)
        }
    }
}

// MARK: - Button faces

/// A see-through circle with a white symbol; the name in letters if this iOS lacks the symbol.
struct DPLFace: View {
    let name: String
    let diameter: CGFloat
    let down: Bool

    private static let symbols: [String: String] = [
        "gear": "gearshape.fill", "pause": "pause.fill", "map": "map.fill", "keyboard": "keyboard", "mouse": "cursorarrow",
        "up": "arrowtriangle.up.fill", "down": "arrowtriangle.down.fill", "left": "arrowtriangle.left.fill", "right": "arrowtriangle.right.fill",
        "ok": "checkmark", "back": "arrow.uturn.backward", "skip": "forward.end.fill", "play": "gamecontroller.fill", "retry": "arrow.counterclockwise",
        "plus": "plus.magnifyingglass", "minus": "minus.magnifyingglass", "info": "info", "travel": "location.fill", "pin": "mappin",
        "crouch": "arrow.down.to.line", "action": "hand.tap.fill", "shoot": "scope", "lock": "viewfinder", "reload": "arrow.triangle.2.circlepath",
        "weapon": "arrow.left.arrow.right", "holster": "xmark", "car": "car.fill", "brake": "pedal.brake.fill", "gas": "pedal.accelerator.fill",
        "handbrake": "parkingsign.circle", "nitro": "bolt.fill", "burnout": "smoke.fill", "lookback": "eye.fill", "horn": "horn.fill", "camera": "camera.fill",
    ]

    var body: some View {
        ZStack {
            Circle().fill(Color.white.opacity(down ? 0.2 : 0))
            Circle().strokeBorder(Color.white, lineWidth: 2)
            if let symbol = Self.symbols[name], UIImage(systemName: symbol) != nil {
                Image(systemName: symbol).resizable().scaledToFit().fontWeight(.semibold).foregroundStyle(.white)
                    .frame(width: diameter * 0.46, height: diameter * 0.46)
            } else {
                Text(verbatim: name.uppercased()).font(.system(size: diameter * 0.2, weight: .bold)).foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.4).padding(4)
            }
        }
        .frame(width: diameter, height: diameter)
        .compositingGroup()
        .shadow(color: .black.opacity(0.8), radius: 2)
        .opacity(down ? 0.9 : 0.6)
        .allowsHitTesting(false)
    }
}

/// The walking stick: a ring and a knob.
struct DPLStickFace: View {
    let diameter: CGFloat
    let down: Bool
    var knob = CGSize.zero

    var body: some View {
        ZStack {
            Circle().strokeBorder(Color.white, lineWidth: 2)
            Circle().strokeBorder(Color.white, lineWidth: 1.5).frame(width: diameter * 0.45, height: diameter * 0.45).offset(knob)
        }
        .compositingGroup()
        .shadow(color: .black.opacity(0.8), radius: 2)
        .opacity(down ? 0.9 : 0.6)
        .allowsHitTesting(false)
    }
}

/// Typed keys are held for a moment, one at a time: the game reads the keyboard once a frame.
enum DPLKeys {
    static let queue = DispatchQueue(label: "dpl.keys", qos: .userInitiated)
    static func tap(_ vk: Int32) {
        winios_post_key(vk, 1); usleep(55_000)
        winios_post_key(vk, 0); usleep(25_000)
    }
}
