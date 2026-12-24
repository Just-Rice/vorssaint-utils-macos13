// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// What one cleaning pass did, item by item: enough to name what stayed and
/// why, and to put back what moved.
struct CleanerReport: Equatable {
    struct Moved: Equatable {
        let name: String
        let category: CleanerSupport.Category
        let size: Int64
        let origin: URL
        /// Nil when Finder did the move, which does not say where it went.
        let trashed: URL?
        let identity: UninstallerSupport.FileIdentity?
    }

    enum Reason: Equatable {
        case inUse(app: String, bundleID: String)
        /// The safety check no longer matched it with what was scanned.
        case changed
        case refused
    }

    struct Stayed: Equatable, Identifiable {
        let id: UUID
        let name: String
        let category: CleanerSupport.Category
        let reason: Reason
    }

    enum PutBack: Equatable {
        case done
        case missing([String])
    }

    var moved: [Moved] = []
    var stayed: [Stayed] = []
    /// What emptying the Trash freed. The one part with no way back.
    var erased: Int64 = 0
    var putBack: PutBack?

    var movedSize: Int64 { moved.reduce(0) { $0 + $1.size } }
    var freed: Int64 { movedSize + erased }
    var canPutBack: Bool { putBack == nil && moved.contains { $0.trashed != nil } }

    /// How much left each category, largest first.
    var sizes: [(category: CleanerSupport.Category, size: Int64)] {
        Dictionary(grouping: moved, by: \.category)
            .map { (category: $0.key, size: $0.value.reduce(0) { $0 + $1.size }) }
            .sorted { $0.size == $1.size ? $0.category.rawValue < $1.category.rawValue : $0.size > $1.size }
    }

    /// The result of trying `retried` again, on top of what this pass did.
    func adding(_ next: CleanerReport, retried: Set<UUID>) -> CleanerReport {
        var sum = self
        sum.moved += next.moved
        sum.erased += next.erased
        sum.stayed = stayed.filter { !retried.contains($0.id) } + next.stayed
        return sum
    }

    /// Moves everything home and names what could not go. Never replaces what
    /// is there now, and never moves something else that took the same name in
    /// the Trash since.
    static func returnHome(_ moved: [Moved], fileManager: FileManager = .default) -> [String] {
        moved.filter { item in
            guard let trashed = item.trashed else { return true }
            // Without Full Disk Access the Trash may refuse to be read, which
            // proves nothing either way; the move itself then decides.
            if let expected = item.identity, let found = UninstallerSupport.fileIdentity(at: trashed),
               found != expected { return true }
            do {
                try fileManager.createDirectory(at: item.origin.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
                try fileManager.moveItem(at: trashed, to: item.origin)
                return false
            } catch {
                return true
            }
        }.map(\.name)
    }
}
