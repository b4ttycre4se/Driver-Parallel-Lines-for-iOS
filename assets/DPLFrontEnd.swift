// MARK: - Driver: Parallel Lines first screen
// Modified BCD Material (GPL-3.0 section 5): this block is appended to BCDAddGameLive.swift by the build workflow (December 2026).
// It replaces BCD's library screen: it looks in drive_c for the game, installs the player's own copy when it is not there, and starts it.

import UIKit

/// Files the workflow puts into the app's compat/dpl folder: the picture, the mod loader and the player-state plugin.
enum DPLBundle {
    static func file(_ name: String) -> URL? {
        let url = Bundle.main.bundleURL.appendingPathComponent("compat/dpl/" + name)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }
    static let picture: UIImage? = file("picture.jpg").flatMap { UIImage(contentsOfFile: $0.path) }
    static let red = Color(red: 0.78, green: 0.07, blue: 0.09)
}

/// The game's name, drawn in plain type.
struct DPLTitle: View {
    var size: CGFloat = 40
    var body: some View {
        VStack(alignment: .leading, spacing: -size * 0.12) {
            Text(verbatim: "DRIVER").font(.system(size: size, weight: .black)).italic()
            Text(verbatim: "PARALLEL LINES").font(.system(size: size * 0.46, weight: .black)).italic().foregroundStyle(DPLBundle.red)
        }
        .foregroundStyle(.white)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Driver: Parallel Lines")
    }
}

/// Progress of the install, written from background work.
@MainActor final class DPLProgress: ObservableObject {
    static let shared = DPLProgress()
    @Published var fraction: Double?
    nonisolated(unsafe) static var cancelled = false
}

enum DPLFinder {
    /// DriverParallelLines.exe inside drive_c, at most four folders deep. Runs off the main thread.
    static func find() -> URL? {
        guard let walker = FileManager.default.enumerator(at: LibraryModel.drive, includingPropertiesForKeys: [.isDirectoryKey],
                                                          options: [.skipsHiddenFiles]) else { return nil }
        while let item = walker.nextObject() as? URL {
            let name = item.lastPathComponent.lowercased()
            if (try? item.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false {
                if (walker.level == 1 && ["windows", "users", "programdata"].contains(name)) || walker.level >= 4 { walker.skipDescendants() }
                continue
            }
            if name == DPLImport.program.lowercased() { return item }
        }
        return nil
    }
}

enum DPLPhase { case looking, missing, checking, installing, ready }

@MainActor struct DPLFrontEnd: View {
    let play: (LibraryEntry) -> Void
    @ObservedObject private var library = LibraryModel.shared
    @ObservedObject private var progress = DPLProgress.shared
    @State private var phase: DPLPhase = .looking
    @State private var program: URL?
    @State private var note = ""
    @State private var picking = false
    @State private var pickingFolder = false
    private static var autoStarted = false

    init(play: @escaping (LibraryEntry) -> Void) { self.play = play }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if let picture = DPLBundle.picture {
                GeometryReader { geo in
                    Image(uiImage: picture).resizable().scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height).clipped()
                        .opacity(phase == .ready ? 0.9 : 0.35)
                }
                .ignoresSafeArea()
                .accessibilityHidden(true)
            }
            VStack(spacing: 18) {
                Spacer()
                if phase != .ready || DPLBundle.picture == nil { DPLTitle() }
                content
                Spacer()
            }
            .padding(28)
            .frame(maxWidth: 520)
        }
        .overlay(alignment: .bottom) {
            Text(verbatim: "Ported to iOS by b4ttycre4se")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
                .shadow(color: .black, radius: 3)
                .padding(.bottom, 8)
                .allowsHitTesting(false)
        }
        .preferredColorScheme(.dark)
        .toolbar(.hidden, for: .navigationBar)
        .task { await look(autoStart: true) }
        .onChange(of: library.current) { _, _ in closeIfGameEnded() }
        .onChange(of: library.error) { _, _ in closeIfGameEnded() }
        .fileImporter(isPresented: $picking, allowedContentTypes: pickingFolder ? [.folder] : [.item],
                      allowsMultipleSelection: !pickingFolder) { result in receive(result) }
        .alert("Driver: Parallel Lines", isPresented: Binding<Bool>(get: { library.error != nil },
                                                                     set: { if !$0 { library.error = nil } })) {
            Button("OK", role: .cancel) { library.error = nil }
        } message: { Text(library.error ?? "") }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .looking:
            ProgressView().tint(.white)
        case .checking:
            ProgressView().tint(.white)
            Text("Checking the files").foregroundStyle(.white.opacity(0.85))
        case .installing:
            if let fraction = progress.fraction {
                ProgressView(value: fraction).tint(DPLBundle.red)
                Text("Installing \(Int(fraction * 100))%").foregroundStyle(.white)
            } else {
                ProgressView().tint(.white)
                Text("Copying the game").foregroundStyle(.white)
            }
            Text("Keep the app open.").font(.footnote).foregroundStyle(.white.opacity(0.7))
            Button("Cancel") { DPLProgress.cancelled = true }.buttonStyle(.bordered).tint(.white)
        case .missing:
            Text("Add your own copy of the game to begin.").foregroundStyle(.white)
            if !note.isEmpty {
                Text(note).font(.footnote).multilineTextAlignment(.center).foregroundStyle(.orange)
            }
            Button { pickingFolder = false; picking = true } label: { Text("Choose setup files").frame(maxWidth: 260) }
                .buttonStyle(.borderedProminent).tint(DPLBundle.red)
            Text("Select the setup .exe and all its .bin files together.")
                .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.75))
            Button { pickingFolder = true; picking = true } label: { Text("Choose a folder").frame(maxWidth: 260) }
                .buttonStyle(.bordered).tint(.white)
            Text("An installed game, or the folder the setup files are in.")
                .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.white.opacity(0.75))
        case .ready:
            if library.startingJIT != nil {
                ProgressView().tint(.white)
                Text("Starting").foregroundStyle(.white)
            } else {
                Button { start() } label: { Text("Play").font(.system(size: 20, weight: .bold)).frame(minWidth: 140) }
                    .buttonStyle(.borderedProminent).tint(DPLBundle.red).controlSize(.large)
            }
        }
    }

    /// One game can start each time the app is opened, so when the game ends the app closes. An error or JIT message keeps it open.
    @MainActor private func closeIfGameEnded() {
        guard LibraryModel.sessionsThisRun > 0, library.current == nil, library.error == nil, library.jitNotice == nil else { return }
        BCDSessionRecorder.closingOnPurpose()
        exit(0)
    }

    @MainActor private func look(autoStart: Bool) async {
        closeIfGameEnded()
        phase = .looking
        let found = await Task.detached(priority: .userInitiated) { DPLFinder.find() }.value
        guard let found else { phase = .missing; return }
        program = found
        phase = .ready
        if autoStart, !Self.autoStarted, library.current == nil {
            try? await Task.sleep(nanoseconds: 800_000_000)   // let the app finish its own start-up first
            if library.current == nil { start() }
        }
    }

    @MainActor private func entry(for exe: URL) -> LibraryEntry? {
        do {
            let found = try LibraryModel.inspect(exe)
            if let known = library.entries.first(where: {
                $0.desktop != true && $0.steamAppID == nil && $0.relativePath.lowercased() == found.relativePath.lowercased()
            }) { return known }
            var fresh = found
            fresh.title = "Driver: Parallel Lines"
            library.save(fresh)
            return library.entries.first(where: { $0.id == fresh.id })
        } catch {
            library.error = error.localizedDescription
            return nil
        }
    }

    @MainActor private func start() {
        guard let exe = program, var entry = entry(for: exe) else { return }
        DPLDefaults.apply(&entry)
        library.save(entry)
        Self.autoStarted = true
        play(entry)
    }

    @MainActor private func receive(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error): note = error.localizedDescription
        case .success(let urls):
            guard !urls.isEmpty else { return }
            let drive = LibraryModel.drive
            note = ""
            phase = .checking
            DPLProgress.cancelled = false
            progress.fraction = nil
            UIApplication.shared.isIdleTimerDisabled = true
            Task {
                let checked: Result<DPLImport.Found, Error> = await Task.detached(priority: .userInitiated) {
                    Result { try DPLImport.examine(urls) }
                }.value
                switch checked {
                case .failure(let error): note = error.localizedDescription; phase = .missing
                case .success(let found):
                    phase = .installing
                    let outcome: Result<URL, Error> = await Task.detached(priority: .userInitiated) {
                        Result {
                            try DPLImport.install(found, picked: urls, into: drive) { fraction in
                                Task { @MainActor in DPLProgress.shared.fraction = fraction }
                                return !DPLProgress.cancelled
                            }
                        }
                    }.value
                    switch outcome {
                    case .success: await look(autoStart: true)
                    case .failure(let error): note = error.localizedDescription; phase = .missing
                    }
                }
                UIApplication.shared.isIdleTimerDisabled = false
            }
        }
    }
}
