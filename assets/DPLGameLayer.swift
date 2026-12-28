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

    static func button(_ action: ControlAction, _ x: Double, _ y: Double, _ scale: Double, _ face: String) -> TouchControl {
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

    /// The owner's DRIV3R layout: the same places, sizes and pictures. Where this game needs something DRIV3R did not have,
    /// a new button sits in a free place beside the others (lock-on, aim, shoot from the car, nitro, pause).
    static func list(_ mode: DPLMode, stuck: Bool = false) -> [TouchControl] {
        DPLTweaks.apply(DPLTweaks.current, to: standard(mode, stuck: stuck), mode: mode)
    }

    private static func standard(_ mode: DPLMode, stuck: Bool) -> [TouchControl] {
        let options = key(gear, 0.14, 0.10, 0.75, "gear")
        let release = stuck ? [key(back, mode == .menu ? 0.49 : 0.35, mode == .menu ? 0.09 : 0.10, 0.75, "play")] : []
        switch mode {
        case .film:
            return [options, key(0x20, 0.90, 0.50, 1.1, "ok"), key(0x0D, 0.81, 0.50, 0.95, "back"), key(0x1B, 0.775, 0.830, 0.95, "skip")]   // Esc skips a cutscene, Space closes "Press Space"
        case .menu:
            return [
                key(gear, 0.28, 0.09, 0.75, "gear"), key(keyboard, 0.35, 0.09, 0.75, "keyboard"), key(mouse, 0.42, 0.09, 0.75, "mouse"),   // clear of the menu's title, top left
                key(0x26, 0.19, 0.50, 0.95, "up"), key(0x28, 0.19, 0.80, 0.95, "down"),
                key(0x25, 0.12, 0.65, 0.95, "left"), key(0x27, 0.26, 0.65, 0.95, "right"),
                key(0x0D, 0.90, 0.50, 1.1, "ok"), key(0x1B, 0.81, 0.50, 0.95, "back"),
            ] + release
        case .map:
            return [
                key(closeMap, 0.07, 0.10, 0.75, "back"),
                key(0x53, 0.12, 0.65, 0.95, "left"), key(0x57, 0.26, 0.65, 0.95, "right"),     // previous / next place
                key(0x54, 0.90, 0.50, 1.1, "travel"), key(0x20, 0.81, 0.50, 0.95, "info"),      // T: go to the chosen job
                button(.wheelUp, 0.905, 0.130, 0.85, "plus"), button(.wheelDown, 0.905, 0.310, 0.85, "minus"),
                button(.mouseLeft, 0.775, 0.830, 0.95, "pin"),                                  // waypoint
            ] + release
        case .foot:
            var stick = TouchControl()
            stick.nx = 0.115
            stick.ny = 0.79
            stick.scale = 1.8
            stick.action = .joystickWASD
            stick.zone = TouchControl.DynamicZone(w: 0.30, h: 0.55, ox: 0, oy: 0, follow: true, hideIdle: nil)
            return [stick, options, key(openMap, 0.07, 0.10, 0.75, "map"), key(pause, 0.21, 0.10, 0.75, "pause"),
                key(0x20, 0.215, 0.860, 0.85, "crouch"),
                button(.mouseRight, 0.775, 0.830, 0.95, "lock"),        // where DRIV3R has jump; this game has no jump
                button(.mouseLeft, 0.895, 0.560, 1.25, "shoot"),
                key(0x52, 0.905, 0.320, 0.85, "reload"),
                button(.wheelUp, 0.905, 0.130, 0.85, "cycle"),
                key(0x46, 0.815, 0.300, 0.85, "draw"),
                key(0x45, 0.815, 0.480, 0.85, "car"),
                key(0x51, 0.095, 0.560, 0.75, "action"),
                button(.mouseMiddle, 0.095, 0.380, 0.75, "aim"),        // where DRIV3R has the view button; free aim on or off
            ]
        case .car:
            return [options, key(openMap, 0.07, 0.10, 0.75, "map"), key(pause, 0.21, 0.10, 0.75, "pause"),
                key(0x41, 0.090, 0.820, 1.2, "left"),
                key(0x44, 0.200, 0.820, 1.2, "right"),
                key(0xA2, 0.095, 0.600, 0.8, "horn"),
                key(0x57, 0.895, 0.575, 1.25, "gas"),
                key(0x53, 0.775, 0.830, 1.1, "brake"),
                key(0x20, 0.815, 0.430, 0.9, "handbrake"),
                key(0x45, 0.905, 0.310, 0.85, "car"),
                key(0x43, 0.905, 0.130, 0.75, "camera"),
                button(.mouseLeft, 0.815, 0.240, 0.85, "shoot"),
                key(0x33, 0.680, 0.850, 0.85, "nitro"),
            ]
        }
    }
}

/// Changes to the buttons without a new build: a text file, layout.txt in the app's compat/dpl folder or dpl_layout.txt in drive_c
/// (that one wins). One change a line, # for a remark:
///     opacity 0.6
///     car nitro 0.68 0.85 0.85          moves or resizes a button (across, down, size); size 0 removes it
///     foot jump 0.70 0.60 0.95 0x20     a key, lmb, rmb, mmb, wheelup or wheeldown at the end: changes what it sends, or adds it
/// Lines that make no sense are skipped. Layout names: menu, film, map, foot, car. The walking stick is called stick.
struct DPLTweaks {
    struct Line { var mode: DPLMode; var face: String; var x: Double; var y: Double; var scale: Double; var action: ControlAction? }
    var lines: [Line] = []
    var opacity = 0.6
    nonisolated(unsafe) static var current = DPLTweaks()

    static func load() {
        let files = [LibraryModel.drive.appendingPathComponent("dpl_layout.txt"), DPLBundle.file("layout.txt")].compactMap { $0 }
        current = files.lazy.compactMap { try? String(contentsOf: $0, encoding: .utf8) }.first.map(read) ?? DPLTweaks()
    }

    static func read(_ text: String) -> DPLTweaks {
        let modes: [String: DPLMode] = ["menu": .menu, "film": .film, "map": .map, "foot": .foot, "car": .car]
        var tweaks = DPLTweaks()
        for raw in text.lowercased().split(whereSeparator: \.isNewline) {
            let w = raw.prefix { $0 != "#" }.split(whereSeparator: \.isWhitespace).map(String.init)
            if w.count == 2, w[0] == "opacity", let v = Double(w[1]), v >= 0.1, v <= 1 { tweaks.opacity = v }
            guard w.count == 5 || w.count == 6, let mode = modes[w[0]], let x = Double(w[2]), let y = Double(w[3]), let scale = Double(w[4]),
                  (0...1).contains(x), (0...1).contains(y), (0...4).contains(scale) else { continue }
            var action: ControlAction?
            if w.count == 6 {
                action = self.action(w[5])
                if action == nil { continue }
            }
            tweaks.lines.append(Line(mode: mode, face: w[1], x: x, y: y, scale: scale, action: action))
        }
        return tweaks
    }

    private static func action(_ word: String) -> ControlAction? {
        switch word {
        case "lmb": return .mouseLeft
        case "rmb": return .mouseRight
        case "mmb": return .mouseMiddle
        case "wheelup": return .wheelUp
        case "wheeldown": return .wheelDown
        default:
            let code = word.hasPrefix("0x") ? Int32(word.dropFirst(2), radix: 16) : Int32(word)
            return code.flatMap { $0 > 0 && ($0 < 256 || (DPLControls.gear...DPLControls.back).contains($0)) ? ControlAction.key($0) : nil }
        }
    }

    static func apply(_ tweaks: DPLTweaks, to standard: [TouchControl], mode: DPLMode) -> [TouchControl] {
        var all = standard
        for line in tweaks.lines where line.mode == mode {
            let at = all.firstIndex { line.face == "stick" ? $0.face == nil : $0.face?.text == "pl:" + line.face }
            if line.scale == 0 {
                if let at { all.remove(at: at) }
            } else if let at {
                all[at].nx = line.x
                all[at].ny = line.y
                all[at].scale = line.scale
                if let action = line.action, line.face != "stick" { all[at].action = action }
            } else if let action = line.action, line.face != "stick" {
                all.append(DPLControls.button(action, line.x, line.y, line.scale, line.face))
            }
        }
        return all
    }
}

// MARK: - Which layout is up

/// The layout follows the game. dpl_state.asi writes one byte to C:\dpl_state.bin: low bits 0 no player, 1 on foot, 2 in a vehicle;
/// 0x10 the game's clock is stopped; 0x20 a film or a cutscene; 0x40 one of the game's menus is open; 0x80 it is the map. Entering a car never switches by the button, only by that byte.
@MainActor enum DPLModes {
    private(set) static var current = DPLMode.menu
    static var windowsPath = ""
    static var mouseOn = false                       // menus only
    nonisolated(unsafe) static var openMenu: (() -> Void)?
    private static var byte = -1
    private static var asked: DPLMode?               // .menu or .map: the player pressed Pause or Map
    private static var askedAt = 0.0
    private static var stuck = false
    private static var changedAt = 0.0
    private static var reports = false               // the game has reported one of its menus since it started: its word is enough
    private static var distrust = false              // the player left a menu that was never there: ignore that bit until it clears
    private static var timer: Timer?
    private static var file: URL { LibraryModel.drive.appendingPathComponent("dpl_state.bin") }

    static func start(path: String) {
        windowsPath = path
        DPLTweaks.load()
        byte = -1; asked = nil; stuck = false; mouseOn = false; distrust = false; reports = false
        show(.menu, always: true)
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.033, repeats: true) { _ in MainActor.assumeIsolated { tick() } }
    }

    /// The layout for a state byte, with what the player last asked for.
    nonisolated static func layout(_ byte: Int, asked: DPLMode?) -> DPLMode {
        let world = byte & 0x0F
        if world == 0 { return .menu }               // main menu and loading; the plugin reports a story film as world 1 with 0x20
        if byte & 0x80 != 0 || (asked == .map && byte & 0x50 != 0) { return .map }
        if byte & 0x40 != 0 { return .menu }
        if byte & 0x20 != 0 { return .film }
        if byte & 0x10 != 0 { return .menu }
        return world == 2 ? .car : .foot
    }

    private static func tick() {
        guard let b = (try? Data(contentsOf: file))?.first else { return }
        let now = ProcessInfo.processInfo.systemUptime
        DPLWide.ran()
        if Int(b) != byte {
            byte = Int(b)
            if byte & 0x40 != 0 { reports = true }
            if byte & 0x40 == 0 { distrust = false }
            changedAt = now
            if byte & 0x50 == 0 { asked = nil }
            let hadWayOut = stuck
            stuck = false
            show(layout(distrust ? byte & ~0x40 : byte, asked: asked), always: hadWayOut)   // the same layout is left alone: a held button stays held
        } else if asked != nil, !stuck, byte & 0x70 == 0, byte & 0x0F != 0, now - askedAt > 1.5 {
            if reports { toWorld(); return }         // the game did not take the button: nothing is paused
            stuck = true                             // another version of the game, whose menus cannot be read: a way back by hand
            show(current, always: true)
        } else if current == .menu, !stuck, byte & 0x50 == 0x40, byte & 0x0F != 0, now - changedAt > 4 {
            stuck = true                             // a menu is reported but the game is running: never trap the player in it
            show(current, always: true)
        }
    }

    nonisolated static func map(_ event: BCDTouchEvent) -> BCDTouchEvent? {
        guard case .key(let code, let down) = event, code >= DPLControls.gear, code <= DPLControls.back else { return event }
        if !down {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { MainActor.assumeIsolated { lifted(code) } }
        } else if code == DPLControls.pause || code == DPLControls.openMap {
            // The game can report its pause before the finger lifts: know already which of the two was asked for.
            DispatchQueue.main.async { MainActor.assumeIsolated { ask(code) } }
        }
        switch code {
        case DPLControls.pause: return .key(0x1B, down: down)
        case DPLControls.openMap, DPLControls.closeMap: return .key(0x09, down: down)
        default: return nil
        }
    }

    private static func ask(_ code: Int32) {
        asked = code == DPLControls.pause ? .menu : .map
        askedAt = ProcessInfo.processInfo.systemUptime
    }

    private static func lifted(_ code: Int32) {
        switch code {
        case DPLControls.gear: openMenu?()
        case DPLControls.keyboard: LibraryKeyboard.show()
        case DPLControls.mouse: mouseOn.toggle(); apply()
        case DPLControls.pause, DPLControls.openMap:
            ask(code)
            stuck = false
            if !reports { show(asked ?? .menu) }                                    // otherwise the game says so itself, a moment later
        case DPLControls.closeMap: if byte & 0x50 == 0 { toWorld() }                // the game never reported the map as a pause
        case DPLControls.back:
            distrust = byte & 0x40 != 0
            toWorld()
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
        DPLTweaks.load()                             // before the first buttons are made, or the first menu shows the old places
        entry.controls = DPLControls.list(.menu)
        entry.controlLayout = nil
        entry.controlOpacity = 0.25
        entry.controlSize = 1.0
        entry.orientationLock = "landscape"
        entry.controllerMode = "dinput"
        // This screen's own shape. The widescreen fix makes the game draw it; "stretch" fills the screen even if the fix is off.
        let size = DPLSettings.sharp ? ResolutionChoices.shape(ResolutionChoices.screen, pixels: 1920 * 1080)
            : ResolutionChoices.lines(ResolutionChoices.screen, 720)
        entry.resolution = "\(size.w)x\(size.h)"
        entry.display = DisplayMode.stretch.rawValue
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
    @MainActor private static func prepare(_ windowsPath: String) {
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
        DPLWide.install(scripts)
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

/// ThirteenAG's widescreen fix: the wide picture, the game's display in proportion, and a camera that follows the finger while driving.
/// If the game three times in a row never got going with it, the next start goes without it, once.
@MainActor enum DPLWide {
    static let file = "DriverParallelLines.WidescreenFix.asi"
    private static let failsKey = "dpl.wide.fails"
    private static var since = 0.0

    /// Pure, for the test: whether to use the fix after this many starts that never got going, and the count to keep.
    nonisolated static func next(fails: Int) -> (use: Bool, fails: Int) { fails >= 3 ? (false, 0) : (true, fails + 1) }

    static func install(_ scripts: URL) {
        let fm = FileManager.default, asi = scripts.appendingPathComponent(file)
        since = 0
        try? fm.removeItem(at: asi)
        // The player's own newer version, under its new name, is used instead.
        let own = ((try? fm.contentsOfDirectory(atPath: scripts.path)) ?? []).contains { $0.lowercased() == "driverparallellines.fusionfix.asi" }
        let plan = next(fails: UserDefaults.standard.integer(forKey: failsKey))
        UserDefaults.standard.set(plan.fails, forKey: failsKey)
        guard !own, plan.use, let fix = DPLBundle.file(file) else { return }
        try? fm.copyItem(at: fix, to: asi)
        let options = "[MAIN]\r\nMinResX = 0\r\nMinResY = 0\r\nMaxResX = 0\r\nMaxResY = 0\r\nForceMaxRefreshRate = 1\r\nSkipIntro = 1\r\nFOVFactor = 1.0\r\nClipCursor = 0\r\n"
            + "[GRAPHICS]\r\nSMAA = 0\r\nConsoleGamma = 0\r\n"
            + "[CAMERA]\r\nEnable = 1\r\nCameraReturnTimeout = 3.0\r\nCameraReturnSpeed = 2.0\r\n"
            + "[TURNINDICATORS]\r\nTurnIndicators = 0\r\nManualTurnIndicators = 0\r\n"
        try? Data(options.utf8).write(to: scripts.appendingPathComponent("DriverParallelLines.WidescreenFix.ini"), options: .atomic)
    }

    /// Called while the game reports its state: after 10 seconds of that, this start counts as good.
    static func ran() {
        let now = ProcessInfo.processInfo.systemUptime
        if since == 0 { since = now }
        if since > 0, now - since > 10 {
            since = -1
            UserDefaults.standard.set(0, forKey: failsKey)
        }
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
                Picker("Picture", selection: $sharp) { Text("Standard").tag(false); Text("Sharp").tag(true) }
                    .pickerStyle(.segmented)
                    .onChange(of: sharp) { _, new in DPLSettings.sharp = new }
                Picker("Frame rate", selection: $smooth) { Text("30 FPS").tag(false); Text("60 FPS").tag(true) }
                    .pickerStyle(.segmented)
                    .onChange(of: smooth) { _, new in DPLSettings.smooth = new }
                Text("Applies the next time the game starts.")
                    .font(.system(size: 12)).foregroundStyle(.white.opacity(0.6))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                close()
                DPLKeys.queue.asyncAfter(deadline: .now() + 0.4) { DPLKeys.tap(0x08) }   // Backspace: the game listens for 8 seconds
            } label: { Text("Retry failed job").frame(maxWidth: .infinity, minHeight: 40) }
                .buttonStyle(.bordered).tint(.white)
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
                 + "It also uses innoextract by Daniel Scharrer, Boost, Ultimate ASI Loader by ThirteenAG (MIT), and the Driver: Parallel Lines "
                 + "widescreen fix by ThirteenAG (GPL-3.0, https://github.com/ThirteenAG/WidescreenFixesPack). Source and build recipe: https://github.com/b4ttycre4se")
                .font(.system(size: 13)).foregroundStyle(.white.opacity(0.8))
            Text(verbatim: "Not made or endorsed by Ubisoft. No game files are included.")
                .font(.system(size: 13)).foregroundStyle(.white.opacity(0.8))
            Button { showLicences = false } label: { Text("Back").frame(maxWidth: .infinity, minHeight: 40) }
                .buttonStyle(.bordered).tint(.white)
        }
    }
}

// MARK: - Button faces

/// A see-through circle with DRIV3R's own white picture; the buttons DRIV3R did not have use a symbol in the same style.
struct DPLFace: View {
    let name: String
    let diameter: CGFloat
    let down: Bool

    private static let symbols: [String: String] = [
        "skip": "forward.end.fill", "play": "gamecontroller.fill", "plus": "plus.magnifyingglass", "minus": "minus.magnifyingglass",
        "info": "info", "travel": "location.fill", "pin": "mappin", "lock": "viewfinder", "aim": "scope", "nitro": "bolt.fill",
    ]

    var body: some View {
        ZStack {
            Circle().fill(Color.white.opacity(down ? 0.2 : 0))
            Circle().strokeBorder(Color.white, lineWidth: 2)
            if let image = DPLGlyphs.image(name) {
                Image(uiImage: image).resizable().scaledToFit().frame(width: diameter * 0.6, height: diameter * 0.6)
            } else if let symbol = Self.symbols[name], UIImage(systemName: symbol) != nil {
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
        .opacity(down ? 0.9 : DPLTweaks.current.opacity)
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
        .opacity(down ? 0.9 : DPLTweaks.current.opacity)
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

/// The pictures of the owner's DRIV3R port.
enum DPLGlyphs {
    static func image(_ name: String) -> UIImage? {
        guard let text = png[name], let data = Data(base64Encoded: text) else { return nil }
        return UIImage(data: data)
    }
    private static let png: [String: String] = [
        "left": "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAE10lEQVR42u2dv6sUVxTHP7M7KlbpHmInhheJRowgNmpAJfD+g9cE0YDaxEqs0gS1ERt/NJJgsAiWdnaviZUhsZFALBQhkBB/EIiGaNydsdhzeddxH29Wd849s3MObLG7w76553vP93vOvWfuy8qyxC2d9dwFDoAD4OYAOABuDoAD4OYAOABuDoAD4OYAOABuDoAD4OYAOAAds0zbJw7AsuVACRTAOgdAdxJmwADYAFwENmn5p8sAZEBfZnwJHALuAjuB38Q3hUbYddH6wFBeu4GzwAH57osIoOZnQce6IkLEF8AHwGngOLBGKOghsB14IdeVWjfUJbopgEXgJ+Arcf7/wgY/AP/JtaVHwHTpBmAbcA5YkPcD+R6Z9Z8ADwSwQuPm8g7QzVDo5iRwClgbOTeX7/vAEnBfS3xnGYBQTIVZvwh8A8xHgPQr1wNc0RTfWaWgOnQTO7iU938CHwHP5H3pEfBuxdRqdFO1oXx+XZyfC1AeARNmN4OadFO1Uq7ZAfyqzf9tT0NDqjgQh1+X17x8Vq7i/KEAeCuV89tKQXF2s1ao5qRQT3DqJOP6NvpddQDaREFVulkQkd1Wk25YQXzngX+1Kt+2UtA4urkpzh/WoJtx9IP8znPNyrdtERCv3VTppniPSZRcfNugAfmU6Gbc7O+nFl/LFNSPCqdp0E0d8U0nbIYoKBbZNYyWiU9PgW5Miq+lCMgqIntA6OFilFr2pnSvZsTXSgTEazcbgTPA4chZPaa7OGZGfFOL8Di6+RqYEydNi+ers78H/GjF+SkAiJeKA92cZbQvG4Q3p7kl4Qy4lrLyTUlB8YA16KZKPQBPgY+BJ6nFVzMC4lmvRTfj6CcHbgCPK9oz0wCEYiq0f1xQpJtx0fcdyjteqdLQuNtsTlLKW+L8UExp6U9YIf0F+JnljRtmOQIC1x+RYmpj9Hk/wTgzmf2FjLmwAsC0RTjM/P3C8/uURHa1yvd3yf3/tiK+TVJQxmiDe1eFAlJwb3D0PxaWHTQAKIT3LzPqMP5eKKcXcb/2+ApgK/C5UsZlQoT7wF+iAQeB2yy3hAwSRcFRixHQZCFWZ7mhpwhAktbDVBEQBh6aoV4Bl4BPhZYyRVoKaed6Rq3nWsCbWoqotguutAbUlBVyDw8kCl5YoSOtmVDyZsvIErAXOAE84s3ns5oaZwlsFvDNRIH2TaSkpfCbxyyJccoNGW1aMinGKcNQm5ZMirGlTXmN7UlzYmypLWUY1Q5/NFTEmRNja31BdWlp+J5/w4wYW29NbIKWTImx9ebclWhpKaKlSdNWU2Lctvb0OG2tbvZM0i9qRozb9IRMGTk5A65KEXdJirqw8FfWHLcJMW7jI0rxnvIjEei9Qkv5BLRkQoxn4SG9d6UlE2Lc9rMiyko2NAktmRDjWXtQO36oo3oMzbi0NbkYz9ppKYMobb0tKeuXksLGaasZMZ7F42ompaWkYtyF42rq0FIyMe7CgU11aOlVKjHu4pFloSNjjlGXhh9ZpmjFKkXch8BnmlGQdfhfGVaLuEPAeeAesAelJ2i6fG5oNVu6JiJ8B9gizu95BKTJltYBL52C0tCS6npQ7j5/i5ZUZ6Qf3m0gL3ZzABwANwfAAXBzABwANwfAAXBzABwANwfAAXBzABwAt4btNTrH2SuFU14FAAAAAElFTkSuQmCC",
        "right": "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAE/UlEQVR42u2dPagcVRTHf3d2k7wQJIghmCKQDzGCVkJIFVIogr2FTQhGiJXaiCAxWJhKrF4VSchHEWJnZxpNEYXwQj5EY4hC2oeJVfwg6NuZtdhzeJfR/XJn7r0zc06zO/N4O7vnf87/f86dc3fdcDjELJ5l5gIDwAAwMwAMADMDwAAwMwAMADMDwAAwMwAMADMDwAAwMwAMgBqu58ztcQDYBBTAEOib68MBoNfYDSwDTwMDyYTMAKjfCrnOPeBF4AfgiGRCAfS6TEuhIlAdfBLYBpwHvgIOALmA0esiAC7QVIQCsAR8D+wSHVgDTgEngEdeQBSWAdWaRvhj4KI4/29gA/A2cB14XRzfKVpyAeeCMgFij+jAkpzPvaroMvA+cEeOe/J3y4CKxNgB94Gv5XkhztfIfxW4CXwMbBXnZ22ulkJ/MKWVz0rH6uQc2Ah82BVacoFHE53Q0BPAT8AOOXYlvegMLYXOAO2CfwcueRpQBmkaLfXaQksuwnBuJo59HvhuBmrJvR7hZ+Aj4HM57nt9hGXAnJ3xj8A34vxJlNITBw+AZyVzLsnzQdObuCzydU/PoR1KS7mI83UR641NrpZcpP0BSjlbhFb+S4yZkZbuiEhfbiItxYoYpY0/JogxM9BSDrwAfNlUWnIRd8jMK8aTNEVf7xHwKfCJLHUkv7YUkzPnFeNJn0GbuK1Srt6U8rXwum0DoAIxXoSWSJGWXORNeouK8ay0dILRsvdaaiIdOwMWFeNZaWlZaO6lkki7rmdAlWI8CeTCo59z0j+serSUdzUDymJ8tcIs8Gmux/pExhvAbUY3gjawvvDnugqA/z4u1OgInUkaANtToSWXyE55/dDbgLvAU6XzdWjPJFrKQvUOqWTAUN7Lr8AXC/QEVdFSsBtALqHvilCH7AeuBQ6QgdesrQDvyiNyftD2DFDhdcAN6WTrzgLf+l4Td0C0YVm0otYpvtSWb5V7z0SoSnxa0nGZ28BRTzNaTUG+6D4pPcHOijrjRUX6KqOpvitVg5FaBmg0/An8VjoXOhB8CtwP7KsjEFJbJdSu9BXpjAviDA6US9QPgAdd0ACN9mORon/gacEK8LJowANqWklNSQPGjS6G4P/Co52HwvdBVk9ToqBMIvAwsLlUm4ekm/JC3aDON5DaUsSSRP8erzsO1XwdZzSzSqlLrr0BSSX6c0YLY3trFl+lm/4Eugm2PJ0KABppb9UovtHpJlUKCiG+SdBNqmWoAqDim1fofH9b7EPgHeCgOL/vNVvRojCVm/JVi2/StyFTygCNfhXfKpw/rplaZX2NP5n9BbFFuErx1QHdJKqbJlBQVeLbGLpJjYIWFd+h9z89Edak6SalDFhUfP3x9FVGk29nUygrm6IB/7fz9Tfw6S77k8L5znvdxlgsAOYVX5/n+0I3x/n3jfPG7Z6MtUlvHvFtDd2kkgGzLjtPoxtHC/YLx9ioPU18y2XlOLpphWWR6Gdc5+uXlavAm1JarnhlZWucH4OCxolvJ+gmNgWNE9/O0E1sCip3vmtdo5uYGTDtK8vKdNOZryzrB4z+HDgEPDOFbjr1036hMkCHbr9lNOL3HqPdMK1oplLPAHX+c8At4DXgl7ZXNylWQZuAv7pS3aTaCWslZD/hGqkRK8zlcZcizAwAA8DMADAAzAwAA8DMADAADABzgQFgAJgZAAaAmQFgAJiFt38AI9XgRGHDO7QAAAAASUVORK5CYII=",
        "gas": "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",
        "brake": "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",
        "handbrake": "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",
        "horn": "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",
        "camera": "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAENklEQVR42u2dO4gUWRSGv3qMRuLMCCaCoZGoKGKmgSgqoqGKgqiBGPmARUFBZTdaIzVXAwNTQUURzcRARRYWRGMfaKCjJrLd1WXQ59LVRc1M13RVddX2/0PR0w+q7znfveeeW3XutBfHMdLo5MsFAiAAkgAIgCQAAiAJgABIAiAAkgAIgCQAAiAJgABIAiAAkgAIgCQAAiAJgABIxSos4BxeQ0B2gNqVAXpDlCb65vyoQR0uMAidpo8AP2HENLDajKurIuA18DOj/WWE9E6ZAAIzaBVwDtgDLGtA738PPASuAO8SdhQSScz5uc+XNwS5nrPRjJnOS7wGCcdXYAfwoqCRkAS5ElgOvDQo8aCNyuP8tcAjc37LvsRvwBFbe6et/WvNHn8Ix7tevwg4DPwD7Eu8X3gaGgDXgCmgDUwY6SbIs/a2rf3XFjhv+QnHd4D9wCvgFjAJ/ChjEna9fwOw2b48zEjzmrDeCa39m4F15rxBQlE6zm8D/rBHgF/A4rxQ8wLYYs/jhi/qXPu3DADAM6e2zfmrgfPW85MdL1xINMibBU1lGOJZenfIHgeafCoKOTGwBLhtj3HKSVMD9vg2sAL4EzhoMd8t7IJhIkBeAO1ZXm8BD+Z4f9RrnVZOe1xmEwFLgdPACctw3LoiKKpxeXvVbK9PAt9qOAIm52l31krZZTaHgLO25nGO94tcdIYFGux6TN0ADLI48lP5/E7gb4v3bqQEZaz2Q8ZbboL9z55vtR6/LdGpvDL9NO4AWubkNcAp4EhqQi39+lY4xj0fmx/+sl4f0rtSWtmFxXEF4Bx8JgEjKivOF3kp4v84EqJUPl95jjzuGul9DN0THrEEQAAEQBIAAZAEQAAkAahcsQCMVu6eQUcARqMv9N/7jQWgGrl7wVeB3cAbuteEPHsvFoBqtBi4T7fe6RjwgV55SSUjQpNw75bkDWA9cNlCU0AF5fdKQ/srHb4AlwzETQMT2CQd1R1AUONjkJGQvAH/AThqoekO/VUTnVECiOd4fYZeFVlUg8O1Y2aedqeft+lVS/wLHAC2A0/or4guZH4IC/r8BLCL+pYmTuS0J06EJoDHdhylWyWXrhfyqgIwk2EkZuTdhiy85rInrWR5Sscm6tvAceAC/aWKcZkhyDXkHt1aGn+Wz9T1yLI7MnsYIK5HqYzpOt1aokvA92EypjwAfLp7q57b3+2Mc9X1SC/CfOCp2ZNnm1KUmB8+W8q6yTKmFr3a0lKzoJN0i3Bd1XFTfoLDbVEKrf0nhjhPMmN6m8iYns0x32THxDHcpPcJ2Etxm/TS+6WX23qiFADQ/G2qF4GPFL9XeEHnW+hOeW3Unj/9LRVA1tBrglw6WZt5yyvgZ6z0zzpGDECqycU4SQAEQBIAAZAEQAAkARAASQAEQBIAAZAEQAAkARAASQAEQBIAAZAEQAAk02/meFbum6EkwQAAAABJRU5ErkJggg==",
        "car": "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",
        "crouch": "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",
        "jump": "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",
        "shoot": "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAE+klEQVR42u2dTYgcRRiGn+qZFZTsgiK6NxH8uwgxqCjKevBgUDD4k5M3F//O3jx7DuamB9eTiJ6UoETN+ger0ejJBVkE9SJGhKgJetid6fbQXzGVcbLT3VWzs51+X2iyy2aqe76nvreqvqqddUVRIM1PmUIgAAIgCYAASAIgAJIACIAkAAIgCYAASAIgAJIACIAkAAIgCYAASAIgAFJ69SNe6xS+S6qYJYDMbqATXZdWDxjOAoADcvv6aoOgTBj1egf8bcHPglglAeAbvAs4Dtyq4E+0nV+Bl4F3qkBwFc+Getu5EfjWer+0ux4D3p1mR1mN3l8Aj1vwt4NxQNfFl4/Ns7MYA5as8Uz2s+sA7ICrqsyI6q4Dhgp8rVglX4gp+IljpZWwShECIAmAAEgCIAB16h1SoljVBXAFFSp8ErnFaqr6NWl+DrxkN9ixxUZvjxZog5YF/7MqCzJX4zflfWn1VeC5CYC0Sh5pA3gEOD/NjuoAcEFjR4A7gGuAFyyThpYNs9A28Arw7y6g3ZzHq9ye4SfgLctYN+05XIPPihhv9D7gBGWZOjWE3DJvC7itZVngqnSCJnvCReD7ztLtIeBN4GYj308M4LTdc2HCWOCAA2P3zC395zVrG1a9dz/iBl494AxwD3CScssyFQRvK58yKoUPJoxLbwArQQZeAA4Cf1btiW1eiPk3fQ54EFgLxoTYeXQP+Af4eAJ4H9grgTvNAq+1fxfaMmvKEqZcZj1vFXjNgldEAgD4Afh9Qk/27d8NLNszDCwjNu1Zsv2+eExZisiDdcHzNlUdRCzc/Ou+DuzS2TP3g1nGsbG1SAast6XUkvoBi6DdjQT+nwNvW+/esfZzC/4S8DpwKICfmRWu2ffD/Q6gP4M2/RtfDbw4a9g5cuBpa2fT2lq2qe+LlGeT/Bi0Y//vGPAHNU6nzXWuOoPPjHMWiO+BW4KpZKzOW1uLwVpjPPingQcMVCuOT6bOAN/rDgE3RQa/GBtblsYGfb8O8cE/Y8v/nTmthPfFGOAHwieoeDZySlsugDAIriLw/AXgQ+Cw+b+jRWXz1ACGlJXARxO0fwH4y7KqP+FyZnOrQfBjobfagrz9HIy0H+/r65SFvoeB+4Eb7OcD4EvgI5ui5mOZQlcBeD1jgR9EZsAJ4KxNKdcqgG+lUs2CvO8uAj8C19N8j6CwgfR2a2thrLjlgvvltHybNFUGZBakFQt+U/vxr/vFLij3Ai5bpR6Ej0Z6sX/dhgX+sj+1keIN+pXvIuW+ADTflPGW9R4dUZawjRUrE+QR3u/Lz9+1dVYzTwtKZT9bwG9tW1DNC0BK+/HBXme2G/yXFYBU9uPbKoD321TL2S8WFGs//vfOzlGWnTvh/7EAUtqPD/Ymo5qOMmAP7ccH+4MgGzQN3SP78ZkzBE51yf9jAHj7OZBo9uMoTz5sdcn/YwD4YB9hdCSkqf34SuYpW4T1lAHVB82nEpUyoDz9Bh07ZZ01DFjO6HRCisF8G/iqa/bTNHDefg5TbpTH2E94pPtnLv48IgGYYj9HE9zft3XSsqBHx9T0E7OuA+5ltFM1jACQA190bfrZFECPcq/3SdJ8aJPv8d900f+bAPABWgY+se9jyg8Z5b7vWTpSfv6fpejP2bYrA8KxIOV8PReA+uUDpc4cV8KSAAiAJAACIAmAAEgCIACSAAiAJAACIAlAu/QfR12K+EAREaIAAAAASUVORK5CYII=",
        "reload": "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",
        "cycle": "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",
        "draw": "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",
        "action": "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",
        "map": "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",
        "pause": "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAACjElEQVR42u2dsYrUUBRAz0t2FRVcC6stxFq/wd7awkqw8gNsxG8QbKxWECxs/AArWyuLsVP8BxF1t3N25lrsCxMGdzbJsC+zwzkQwoTceS/3vPeSMHAnRQQyHpUpUIACRAEKEAUoQBSgAFGAAkQBChAFKEAUsPXsjNBmnffRcYDMOp676hqjw3ekvJ+VTEYq/ItYBcyH9HNNCc6AVvIfAI+A6zmx6T/nzvPxT8BL4KinhNSaZU+B+61rXW6vmR0z4D3wdin+fImIElud94+jP58j4kZEVBGROrbXnHswoL2DHFuVyE2JJagZTZeB78AtYNq6F6ziOMc9Ad7kUXzccabdAb62zk9njcXWqnAX+LbGkrlxS1AAV4G9nIjdDglp4ubA7QHC93N81eNpb55j9rOAVGJdpqCE+cA+TgfEHQ9MYOowyy7se0AqGJdG6KcvYr4JiwIUIApQgChAAaIABYgCFCAKUIAoQAGiAAWIAhQgClCAKEABogAFKEAUoABRgAJEAQoQBShAFKAAUYACRAEKEAUoQBSgAFGAAmQbBETBuBihnxstIA1sLxhWWq1eQ1xdKik7BZM/Bf6yKIzaRcY89/H3gDYPWZQf61oBa8ZJPbvDbZoBTeG8I+BVHl01i5qhq7ZLwA/gXf4865jECpgAH1kUCOyy7eaYCYuqvec7MgtWzm1kvwAeAtdWjMymUxPgOfCFfiUkmyKvN4HXwL0zZntTuPUD8Az4WepekEb6M88rnNQD5RQJkY//WkroUPZa7aRTZAfwp3QixhBQ95jazdIwtHhq3/iaRe3QrRVAj5tiXND2Nu4paOwL3djK674JK0ABogAFiAIUIApQgChAAaIABYgCFCAF+AdlHrBO/OrZsgAAAABJRU5ErkJggg==",
        "gear": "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",
        "mouse": "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAACMElEQVR4nO3b0W7CQAxE0Zuq///L6QOKiipKNiQbj+25z61APrsYQQvOOeecc84555yb2Lqua/RzUOor4kGN8FsIABhhKwwAjADBAGCEcADojSABAH0RZACgJ4IUAPRDkAOAXgiSANAHQRYAeiBIA8ADoTKEPMBWVQQZgGVZlr2fqYggAwA9EaQA4IGwB1EJQQ5gqwuCLAD0QJAGgPoI8gBQGyEFANRFSAMANRFSAUA9hHQAUAshJQDUQUgLADUQUgNAfoT0AJAboQQA5EUoAwA5EUoBQD6EcgCQC6EkAORBKAsAYwjREKUBQP975vIAoI3QAgB0EdoAgOZfXLQC2FJCaAkAOgjfdzxIVGeHuK7rOrI7ztT2Bow2+yYYYKCZCAYYbBaCAQ40A0F+CZ9dhLOX6Nmkb8B24o6ePIUP2UaTBRgd4DPSq8GrQ0gCvBraq8GqD3ek218f/xva9lr96VCXZVne/a7qLpC6ARVO9NFkAPaGv/dJ5h0fG8xIBuBdVwxW9XbJA/wd/h5GtlsgDXB0mHunXPEWyAJkO8mfJgcw8rXhmWWsdgukALqc+udkAI4Ov8oylgC4eliZlnE4QJaTOqtQgLPDr7CMwwC6n/ytEIArh599Gd8OcOdAMizj8CV8R8q3oATAmWUbfQtKAOwVPeR3lQE48zLj/5BpnPwfZs0uekHLvjv4tJGXk+ihP9fqBigNfkvuCV3R8y1QHHr5lN92Ouecc84555xzvfsBZ6ZgXcB4Oy4AAAAASUVORK5CYII=",
        "keyboard": "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAABNklEQVR4nO3cy47CMBBFQTKa///lsB7AjyYJdxKq1oBQHxlbRnC7AQAAAAAAAABc0fLOk9Z1Xfd+I1exLEtppqUHG/y82RBTDzL4941C/IxewPC3Gc1vGIBjdZdHq151o/km1ZmVV4Dh91Xn0wzwqqThz3k1p9bKsAeECRAmQNjvHi/SO+v29o2rP2+GFRAmQJgAYQKECRAmQFjp6OUqYt7s/KyAMAHCBAgTIGyXu6CWs9zZHHnXM2IFhAkQJkCYAGEChAkQ5i7oIO6CTkKAMAHCBAgTIEyAsENvQx+d5dc2nzxuWwFhAoQJECZAmABhAoR99BjqNvWZFRDWDFD5qSV/Vb5LKa8AEfqq8xl+Jhv4dr29zx4QNgzg5LLNaH7+Mesgu/5j1iMh2nxiAAAAAAAAAMA/cQerEnhuZe+zXgAAAABJRU5ErkJggg==",
        "up": "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAEW0lEQVR42u2dv4tUVxTHP+/ukiLqhjSbtK74g0CWuCmChZDCH5Wdlgt2KbRcsBaLKGmWkKRPn38gSRO0kBBQQbAQdLFUK2VNtTPPYs5lL8Oqu/Puffc893tg2GWGYd/czznn+8733mGbtm1R1IugJRAAAVAIgAAoBEAAFAIgAAoBEACFAAiAQgAEQCEAAuA8GnsIQKXFb+3RCEC/MWcLfwG4br/PDTKLBrgn3FjizAH/AV8BR4Fn9tpYFVD+mkfAGrAMzAM/WRUEVUD5xW+Bw8B94KBl/DxwCfjDKmOkCigL4BawkGT99HONAJQR3i3goj227LlgVbAEXLPfByPIQ2lBUXgPWOs5PNXzW1v4EfA18DgBowrIlP0jy/AlW9gwBQjgE+BXe61RBeRLkjGwAtxN2s5OCzyy1y8Dvw9BkIcAIA5d/wCnk0XeKWLLeWHzwatkWlYL6tB6Vnex+Old0pfAjR1alSpghuRYNOFd3GXSREFuge+Ae54F2XN2RFvhpmX0bifdqA3zwPrUcwKwx9Zz2trPh1rP+95/ZYb37+sWlJptd+3uZ5ZeHsX3lQnycxyadcFpVUazbcUm3jAjyBb43NqYS4vCWwVMm20HMgxVI3v/98Adb7NBcJj9qbGWQ0BjS1u3SdmVKHsC8C6zLcdn3LJ2tmbZ7+Zze2lBHzLbukacDd4AJ4ENL4IcHGX/+8y2HICxtnYLR7tnHipgL2Zb14jzwDngbw+C7AHAXsy2rjE2sE8N+CaVzbrgpPWs9rD4abUdYXv3LOzXCoin2j4DHgFf9NSb092zZSa7Z9UEuSb9mI03mJhtfWVjunv2c+0JuVYFpGbZbeqYZfFvVj3OUgNAk9zl/MvsZlsuQd4AvgH+Z3sf4aNuQdFs+8EWf1TxOuJxlh9rXUffFZCabQ+AT6l7gqH67lmokHXRbDs0JYq17sRge/es92ToE0A0284yMdu87FJ13X0bRAuK9/wHrcyX8HWaOT3OctJ+0kcrCj1m2dimzyP4Oy6SHme5mdwhfRQVEEXtGPCQsmZbjtmg192zvibPwOTMprsdqXdc67oJc/FrLQ0gNdvO4Ph4yNSMsmJzSvHZoGQLmjbbFnusuq6zQTzOcgJ4SUGzLhTOptRsG8p3uNLjLL9Q2KwrVQEezLYcgjwHnAf+KiXIJQB4MdtyzAYNk/2CZVv87GZdKNR6PJhtuVrocQoeZ8ldAd7MtlyCvAl8CzzJLcihQNZ4MttyCfIC8FsJQc4JwKvZ5vpz5WpB3s22XIK8wcSse5NLkEPGLPFstuUS5Phl8GxVkKMChmS2dRXkeJzlFJl2z3IC+HMgfk+O4ewOE8e0OoA4HV6xsX0/xVUmDm+nCbkrgHibtkK+L1QMoRUBvLY21HQR40b/RaluzGe8S2j22dq1OSbiXADGymUfVoRCAARAIQACoBAAAVAIgAAoBEAAFAIgAAoBEACFAAiAQgAEQCEAAqAQAAFQAG8BuUFla+CF4AEAAAAASUVORK5CYII=",
        "down": "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAEa0lEQVR42u2dPWtVQRCGnz33Viraaa2giKD4BWKhWPgT7K0DIulU0B8gWGphJ1gmf8CPQrAQEaIgCAaN2sVYiJ+FeO+1yAwORyUx2T27ezIDtzlNdvfdd97Zd/achMlkgke+aHwJHAAHwMMBcAA8HAAHwMMBcAA8HAAHwMMBcAA8HAAHwMMBcAA8HAAHwMMBcAA8HAAHwCN+DCMCGTbY2k2AcSkAjH0v5wEgyE44DGw1z/q+8wE+A3NmDbIA0AAj4DhwfYNt3nMCgK7B2nZwhLuhjaSgO8BpGcygp4uuc3sInDJzpwQA9gDPZYB9FGUVXWX8XAwAYpShY0ll88A1AaCPojyWuV2TxR/GmGeIdD09yG+LDG6X7JimR4sfgDfAIeCbPIuSPmLRM0hlMLXeyqBgAC7IHIk1v5g7dCS0vAfMCl1HPVj8pPMKkd+QaWRn7ASeAZsqF+SJ/L4CR4DXMpdxzAWLTdUGWAAu9UCQdT5XgVcxqp7UDFBB1l3/WE7J4woFWfP+PHBA0k4U4U3JACtOP4HpmIKVIf0E4DzwI9U8Uu1Ke2K8UaEg6/hngLspxx8SvqaqZ4NtwAtge2LQYwvvJ2Av8CG28HbBAEvhj8BFUyHVIrxXgKUUwtsVAzQGsvA1mHW6+HPAMX77P5OaAajJrBvJuE6JfiXXrqajXVWDWafMvN3V4nfFACvIpZp1uiGWWDbbllrPq2aAFeRSzTrdDBeBxZRVTy4GaAzlgDYDnClEkNtdrtDlmaVrAEoz62yVc4xIXa4SU1C7zCvFrNMu101Z/M7HEzJ8sKkUs852uQ4C31PX/CUwAMox67QwuAB8yTWOXGVgbrNO//5dMnfvQsZvxrXNuh0dnQ3s9ZIDckDsrOwshQE2BahZ19XZwF4vedl11VMSAzTUrHsAnEh8NlDhXRDx/8pv+5mNxoB2SpgmYeepxbopOZVnP5GXAICadXOkNeuUWbMsXzEZUkCXLhTy4VY9G2wGnspJOaYgK8u+sWy2vckpvKUxwKacz1KXx14c3f1XJf83FGKJh8I+XZzCrLNdruMkul7SFwCsWfdUUtJ6zbrOu1w1pqD2bl2QdLHexcrS5aqZAVaQB8Aj1m7W2esl+4D3pQhvyQywgvxDzgZrzdf2esliScJbOgPsCXkE3ALO/qcgW7PvJAXfzCsZAGXndhHk1d6sy97lqj0FtX2bRf7vZl32LldfGGBT0WrNOnu9ZJ8IcFazrWYGtFPKNCubdfZ6yUcqeFetBgBWa9YpM+5L3V/FlfhQyX9RWsmss12u/Sx3uYoV3toYYFPOv8w62+WaJ9JL1M6AP+NvZp32lvUl6uxdrj4yoF2a6gvT4R/PqtlVNQJgzbpGWDErvyK6XH1OQVaQB8ATqfd3A+8o0GxbTU6tLaxZdxk4Cryl0k8jhIr/mafN9dV+HGRIvaFXTKDiL7PUDEDVC19rFdS7cAAcAAfAwwFwADwcAAfAwwFwADwcAAfAwwFwADwcAAfAo4P4BX7+pMGGBS6HAAAAAElFTkSuQmCC",
        "ok": "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAFIklEQVR42u2cvYskRRTAfz0fiYjcGhgKJ4iBmd4EBwaXyIlmmhmoyawiHPgHiJ6hgQpmt2egqRiKsJqYiHCLkYmmJn7BnRt47N1M9zPYV9xzmNmp6q7umd55D5qZnemerfn9uurV124hInhsLgaOwAW4AA8X4AI8XIAL8HABLsDDBbgADxfgAjxcgAvwcAEuwMMFnOsYOYLaUQBD83OlR9qH+JpwrRgC5YrXK0C8BrR755fAY8CLwOPAP8Ah8Ks5R1xAO01OCVwD3lUJIe4BB8B7wHGsBG+C4mMMzIDrwPv62nyh+SmA74AXTF7wXlCmzsoMmCr8mcIdmQPgPvA88Jq+P/QakAf+XOEfKNhCj8Uo9ab+Cbgc0zNyAXHwLwM/aJu+Cj7m/WPgCeD2ulzgTdB6+BPgawOxiLh2HjsmcAHr4R8Cj0byCmODI60Fw3U9IRewfDBl4e/p3byOlZja8WHsOMAFLB/h1oEfej0fA9/rNaX3gtLhX9ReTAp80fPeAm6cMVXhNeAMDqVC/1Ify0j44bz9VPgu4AGDSqEfApcU4DDi2rkm7A+AmzpaLlN++a43QYvwJwZqLPybevePFL6kFsDhN4c/qAN/lwWE750D/tAkYlxARLOrR6UQJ5xOrtWFX9WFv4sCCtNcHACvKNRxxLVB0he54O9aEl6EP63R7BwBV4ATfb1qWqjBjjU7TeFfBe7mgr8rAgrTXDSFf8f0nrLEKINAK7FWV6zlCKtZnyj8WWSbX7YNv0kOsO3pqjmVbYFvV7PmPFi7XQd/2Db8ugLsCs9TWsALwG/AN8BfJGzL6BD+WUuJy+D/DTytj+3dVCKSchR6XBCRT0XkRP4ff4rINT1npI9s4Bjp41TLNReRStZHqY+3RWSinzFss6ypFwz0+FYLWonIzBwhruv5Y4efT0AozBta0HtLvlgpIvf1+XQBSN/gd1LulBwQejw/As+yet+LXaDY12F7aI+7aPNjdzBg+vMDTbRXNfF2Ud6kcUCYO3kEeNL0gnIPeprCT93BEHo1dzcBv85ArIosXJNhfxP4KTsYbE19W+GPu4SfIkC0uTnWghLRLetCQpMdDKEJ3dcJtjBg6zZqJOEriQmu0nNzJ+ZQnokmT5tMN1GezrqhiMhHG5YQ4F+sAb/cFvh1BNgv/+aGJISbYE9EjkwZYn7/bJvg1xVgJUw7lmDh30qAL2Z8sslBYjYB9gs0kfB6Aoxl8GeR8MN5B0Z60XcBTUeepYj8GznyzAl/sC3wcwjoYvgf5p9ywB9uE/xcAtqUUJh889VCW957+DkFtCHBwj9IvPODpM+3GX5uAbkljGvCD+fdEpGHTBPGLghYJqGsIeGSfsZnDeDvLSTwrTza2hdUdy02zOP8rtPeL5O+U7n1ddxtWJSPibHZjfBOwm4E+6c+VeSEYWeL6H0SUJjZytTZUCHyD537DL9tAXZxps6mKBLgd7ODoaW2utXZbjNvv6/Pc0kINeQO8FIf4ddZEasrwS5+5FgjXraO2zv4XQnILWHVInrv4HcpIJeEje5g6GMSzrlWHHo1J5zu0e89/K5rwLqaMNv2HQx97AXFSrC9o2Vb3gdbsYPhnNSAVRJuKNiBeQ/Tu+lyl91OCLASwv9ZeBX42eSJOaf/g+258wh/U0n4rJshyHgGeBj4A/hloSbgAtqLZZDtdAYuoLtuKgu5ABfgce6SsAtwBC7ABXi4ABfg4QJcgIcLcAEeLsAFeLgAF+DhAlyAR/vxH3aguinFVGRkAAAAAElFTkSuQmCC",
        "back": "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAYAAADimHc4AAAEbklEQVR42u2dsW4TQRCGf6/tlpBU6cMDUBC7ClTIPEGULkK8Cg0vkPdIByIVSJYgKSioItKTgoQQkcbnGwrPwup0iWPf3N2MmZFWl1i2MvN/np3bu7lNh4jg1p4Fl8ABOAA3B+AA3ByAA3BzAA7AzQE4ADcH4ADcHIADcHMADkDAOjysWSN+1wmgywEQj2Ak46Kf0e8Ox1IP5ZpuSUbhAWAdQA7gKgkwVyx+9G2Nf78siUl1BsRvzx6AMYBvAE4BHAIYcoA9heL32Lch+3rKvo85FqpFLyKSHIGPB1RuGRHt83v6wn+7yoi+7LOPZXZQiFFkSAbR5eMuOzzhYHIeEz7+JqJtfm9PgfjRh232LfU15xgmHNNuIdbKQ7IGxOL1CcBjTtli8cqTeXUE4JhTP2tx2skAbAN4l9Sr4lQz5RrwJZlGc001oMMOPQCwdccZTyxy6xzwNgvQUyx++uXa4hhzqVNU6aKSc1B0jzONNiEsIv7fcsmfET2DkwIQp5srACf87ZgqhbCM+HEKOuEYu1KnpNI1IAfwBMDnZFoKczKmyZqwjPh5cmo9YAhia5kgPP0EdvAVgOt7ONpkJlQR/5pjEhW/rpVwl1N2AODtgoHWlQlVxL8E8IKzujtnalWxEp4C6LPDIw6gzUyoKv6IY+lLi1/nxbgJB37cMgQJ8WM2TqxdDc1ahiApfm0LxbovD7cFwYT4TQBoA4IZ8ZsC0CQEU+I3CaAJCObEbxpAnRBMil/XQqzpIgmr4rcJQBICrIrfNgAJCE/5tQ8WxdcAoCqEC/59w6L4WgAsCyH27BR/NiN+G2dBkmdHadOXSfE1AagCwaz42gAsC8Gs+JpqwF014T1mbYLzppqy+nAF4LlW8TVmQFkm7AD4ngh7H/HBn9nRLL5mAP+NaQWQTkEfAWwmRXfutMrHTf5sm81fJgEU1wRrWLwTLbbErKH9DjxTAJZZkN0Vm5Y2SBMAll0Nk2UIwbj4Hcx/ckU1hGBU/FgTLnh0oKcDzxSAqpejn/Fou/nLJACJGzJfeYysQgiGxY8rXA0deKYASN9AzyxDCMbFL7t2ZApCWAHxTUMIKyK+WQhhhcQ3CSGsmPjmIIQVFN8UhLoA9KGjXVASQt8KgC5mj/MMoKNdUALCgGPqagcQMHuQ7SWAI+hpF6wK4Yhjmkpr5g9qr9CD2vHa/Gs+ZtDXq7lsJmSF2DraMiDeFHmI2S5TG8nrWsSvkglRpAsAjwD8hNAWZnXUgB70twsu2wbZk9ZMcreUAOAXgDPcvqGRpnbBRSDEeM44xgCh3VKka0AG4E3i4BT/bpzHefQGeno1ixBukjioEEPg2DLJGuCb9q3Qpn1FCHtENCaiH0R0TkSHRDRUtFnfbZv3DdnXc/Z9zLGIiy+9aV/ZWRHgG7c2thAruySRJ06HpKBptqKfnWSFD0sAUFgLWPu3rY343cRdH6v/L5eaTDe3luc7NwfgANwcgANwcwAOwM0BOAA3B+AA3ByAA3BzAA7ArUb7Azn4W9icjay1AAAAAElFTkSuQmCC",
    ]
}
