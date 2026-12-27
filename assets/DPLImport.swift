// Driver: Parallel Lines iOS port - one "Add game files" step. Works out what the player picked and installs it.
// Accepts: an installed game folder; a folder holding GOG's setup .exe and its .bin files; or those files picked together.
// The setup program is never run: DPLInno (innoextract) unpacks it. No game files are included or downloaded.
import Foundation

enum DPLImportError: LocalizedError, Equatable, Sendable {
    case nothingFound
    case otherGame(String)
    case partsMissing([String])
    case incompleteFolder
    case notDownloaded(String)
    case noSpace(needed: Int64, free: Int64)
    case unreadable(String)
    case damaged
    case cancelled

    var errorDescription: String? {
        switch self {
        case .nothingFound:
            return "Driver: Parallel Lines was not found in what you picked. Pick the game's folder, or the setup .exe together with its .bin files."
        case .otherGame(let name): return "That installer is for \(name), not Driver: Parallel Lines."
        case .partsMissing(let names):
            return "The setup .exe needs its .bin files too. Missing: \(names.joined(separator: ", ")). Pick all the files together, or the folder they are in."
        case .incompleteFolder: return "That folder has the game's program but not its Cities folder, so the game is incomplete."
        case .notDownloaded(let name): return "\(name) is still in iCloud. Open the Files app, tap the file to download it, then try again."
        case .noSpace(let needed, let free):
            return "Not enough storage: the game needs \(DPLImport.gb(needed)) free and this device has \(DPLImport.gb(free))."
        case .unreadable(let why): return "The files could not be unpacked: \(why)"
        case .damaged: return "One of the .bin files is damaged or incomplete. Download or copy the setup files again."
        case .cancelled: return "Cancelled."
        }
    }
}

enum DPLImport {
    static let program = "DriverParallelLines.exe"
    static let folderName = "Driver Parallel Lines"
    private static let workPrefix = ".dpl-install-"

    enum Found: Equatable, Sendable {
        case game(URL)                                           // an installed copy
        case installer(exe: URL, parts: [Int: URL], bytes: Int64)  // Inno Setup, such as GOG's
    }

    /// Return false from the report to cancel. The fraction runs from 0 to 1; nil means it cannot be measured.
    typealias Report = (_ fraction: Double?) -> Bool

    static func gb(_ bytes: Int64) -> String { String(format: "%.1f GB", Double(bytes) / 1_000_000_000) }

    // MARK: Recognise

    static func examine(_ picked: [URL]) throws -> Found {
        try withAccess(picked) {
            var folders: [URL] = [], files: [URL] = []
            for url in picked { if isFolder(url) { folders.append(url) } else { files.append(url) } }
            for folder in folders {
                if let game = try installedGame(in: folder) { return .game(game) }
                files += filesNear(folder)
            }
            // Only the .exe picked: its neighbours are used when iOS lets the app see them.
            if folders.isEmpty, !files.contains(where: { $0.pathExtension.lowercased() == "bin" }) {
                for exe in files where exe.pathExtension.lowercased() == "exe" {
                    files += contents(exe.deletingLastPathComponent()).filter { $0.pathExtension.lowercased() == "bin" }
                }
            }
            return try installer(in: files)
        }
    }

    /// The chosen folder itself, or one up to two levels inside it, that holds the game's program.
    private static func installedGame(in folder: URL) throws -> URL? {
        var level = [folder], incomplete = false
        for _ in 0..<3 {
            for f in level where child(f, program) != nil {
                if let cities = child(f, "Cities"), isFolder(cities) { return f }
                incomplete = true
            }
            level = level.flatMap { contents($0).filter(isFolder) }
        }
        if incomplete { throw DPLImportError.incompleteFolder }
        return nil
    }

    private static func filesNear(_ folder: URL) -> [URL] {
        let top = contents(folder)
        return top.filter { !isFolder($0) } + top.filter(isFolder).flatMap { contents($0).filter { !isFolder($0) } }
    }

    private static func installer(in files: [URL]) throws -> Found {
        let exes = files.filter { $0.pathExtension.lowercased() == "exe" }
        let bins = files.filter { $0.pathExtension.lowercased() == "bin" }
        var other: String?
        for exe in exes {
            try checkDownloaded(exe)
            var info = dpl_inno_info()
            guard dpl_inno_probe(exe.path, &info) == 0 else { continue }
            let title = text(&info.title)
            guard title.lowercased().filter({ $0.isLetter }).contains("driverparallellines") else { other = other ?? title; continue }
            let parts = numbered(bins, for: exe)
            let missing = (1...max(1, Int(info.parts))).filter { info.parts > 0 && parts[$0] == nil }
            if !missing.isEmpty { throw DPLImportError.partsMissing(missing.map { "\(stem(exe))-\($0).bin" }) }
            for part in parts.values { try checkDownloaded(part) }
            return .installer(exe: exe, parts: parts, bytes: info.bytes)
        }
        if let other { throw DPLImportError.otherGame(other) }
        throw DPLImportError.nothingFound
    }

    /// The .bin files by number. Files copied twice on a phone get names such as "setup-1 2.bin" or "setup-1 (1).bin"; those count too.
    private static func numbered(_ bins: [URL], for exe: URL) -> [Int: URL] {
        var own: [Int: URL] = [:], any: [Int: URL] = [:]
        for bin in bins.sorted(by: { $0.lastPathComponent.count < $1.lastPathComponent.count }) {
            let name = stem(bin)
            guard let dash = name.lastIndex(of: "-"), let n = Int(name[name.index(after: dash)...]), n > 0 else { continue }
            if any[n] == nil { any[n] = bin }
            if name[..<dash].lowercased() == stem(exe).lowercased(), own[n] == nil { own[n] = bin }
        }
        return own.isEmpty ? any : own
    }

    /// The name without its extension and without a copy number (" 2", " (1)").
    private static func stem(_ url: URL) -> String {
        url.deletingPathExtension().lastPathComponent.replacingOccurrences(of: #" (\d+|\(\d+\))$"#, with: "", options: .regularExpression)
    }

    // MARK: Install

    /// Puts the game into drive_c/Driver Parallel Lines and returns that folder. All work happens in a hidden folder beside drive_c,
    /// moved into place only when complete, so a stopped install never looks like a finished game. Run off the main thread.
    static func install(_ found: Found, picked: [URL], into drive: URL, report: @escaping Report) throws -> URL {
        let fm = FileManager.default
        let base = drive.deletingLastPathComponent()
        for old in (try? fm.contentsOfDirectory(atPath: base.path)) ?? [] where old.hasPrefix(workPrefix) {
            try? fm.removeItem(at: base.appendingPathComponent(old))   // left by an install that was cut off
        }
        let work = base.appendingPathComponent(workPrefix + UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: work, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: work) }
        let ready: URL = try withAccess(picked) {
            switch found {
            case .game(let folder):
                guard report(nil) else { throw DPLImportError.cancelled }
                let copy = work.appendingPathComponent("game", isDirectory: true)
                try fm.copyItem(at: folder, to: copy)
                return copy
            case .installer(let exe, let parts, let bytes):
                return try unpack(exe, parts, bytes, work: work, drive: drive, report: report)
            }
        }
        guard child(ready, program) != nil, child(ready, "Cities") != nil else { throw DPLImportError.incompleteFolder }
        try fm.createDirectory(at: drive, withIntermediateDirectories: true)
        var target = drive.appendingPathComponent(folderName, isDirectory: true), n = 2
        while fm.fileExists(atPath: target.path) {
            target = drive.appendingPathComponent("\(folderName) \(n)", isDirectory: true)
            n += 1
        }
        try fm.moveItem(at: ready, to: target)
        return target
    }

    private final class Box { let report: Report; init(_ r: @escaping Report) { report = r } }

    private static func unpack(_ exe: URL, _ parts: [Int: URL], _ bytes: Int64, work: URL, drive: URL, report: @escaping Report) throws -> URL {
        let fm = FileManager.default
        let needed = bytes + 300_000_000   // room to spare for iOS itself
        if let free = freeSpace(drive), free < needed { throw DPLImportError.noSpace(needed: needed, free: free) }
        // Links with the plain names the unpacker looks for, wherever the picked files are and whatever they are called.
        let links = work.appendingPathComponent("links", isDirectory: true), out = work.appendingPathComponent("out", isDirectory: true)
        try fm.createDirectory(at: links, withIntermediateDirectories: true)
        try fm.createDirectory(at: out, withIntermediateDirectories: true)
        let setup = links.appendingPathComponent("setup.exe")
        try fm.createSymbolicLink(at: setup, withDestinationURL: exe)
        for (n, part) in parts { try fm.createSymbolicLink(at: links.appendingPathComponent("setup-\(n).bin"), withDestinationURL: part) }

        var info = dpl_inno_info()
        let box = Box(report)
        let code = withExtendedLifetime(box) {
            dpl_inno_extract(setup.path, out.path, { context, done, total in
                guard let context else { return 0 }
                let box = Unmanaged<Box>.fromOpaque(context).takeUnretainedValue()
                return box.report(total > 0 ? min(1, Double(done) / Double(total)) : nil) ? 0 : 1
            }, Unmanaged.passUnretained(box).toOpaque(), &info)
        }
        if code == 2 { throw DPLImportError.cancelled }
        if code != 0 {
            let why = text(&info.error)
            if why.contains("Integrity") || why.contains("slice") || why.contains("lzma") || why.contains("chunk") { throw DPLImportError.damaged }
            throw DPLImportError.unreadable(why)
        }
        return out.appendingPathComponent("app", isDirectory: true)
    }

    // MARK: Helpers

    private static func text<T>(_ field: inout T) -> String {
        withUnsafeBytes(of: &field) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }

    private static func contents(_ folder: URL) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])) ?? [])
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private static func child(_ folder: URL, _ name: String) -> URL? {
        contents(folder).first { $0.lastPathComponent.lowercased() == name.lowercased() }
    }

    private static func isFolder(_ url: URL) -> Bool {
        var folder: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &folder) && folder.boolValue
    }

    /// Files from the picker can only be read between these two calls.
    private static func withAccess<T>(_ urls: [URL], _ body: () throws -> T) rethrows -> T {
        #if canImport(Darwin)
        let opened = urls.filter { $0.startAccessingSecurityScopedResource() }
        defer { opened.forEach { $0.stopAccessingSecurityScopedResource() } }
        #endif
        return try body()
    }

    private static func checkDownloaded(_ url: URL) throws {
        #if canImport(Darwin)
        let status = (try? url.resourceValues(forKeys: [.ubiquitousItemDownloadingStatusKey]))?.ubiquitousItemDownloadingStatus
        if status == .notDownloaded {
            try? FileManager.default.startDownloadingUbiquitousItem(at: url)
            throw DPLImportError.notDownloaded(url.lastPathComponent)
        }
        #endif
    }

    private static func freeSpace(_ url: URL) -> Int64? {
        #if canImport(Darwin)
        let home = URL(fileURLWithPath: NSHomeDirectory())
        return (try? home.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]))?.volumeAvailableCapacityForImportantUsage
        #else
        return ((try? FileManager.default.attributesOfFileSystem(forPath: "/tmp"))?[.systemFreeSize] as? NSNumber)?.int64Value
        #endif
    }
}
