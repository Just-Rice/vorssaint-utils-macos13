// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import CoreGraphics
import Foundation

/// The rules behind the panel, the croissant and the ways back.
enum LastBiteTests {
    static func run(_ suite: TestSuite) {
        croissant(suite)
        shortList(suite)
        search(suite)
        permissions(suite)
        cleanerReport(suite)
        settingsChanges(suite)
        strings(suite)
    }

    private static func croissant(_ suite: TestSuite) {
        let now = Date(timeIntervalSinceReferenceDate: 1_000)
        let hour: TimeInterval = 3_600
        suite.expect(KeepAwakeBites.piecesLeft(remaining: hour, fullLength: hour) == 7,
                     "a session that just began shows a whole croissant")
        suite.expect(KeepAwakeBites.piecesLeft(remaining: hour / 2, fullLength: hour) == 4,
                     "halfway through, four of seven pieces are left")
        suite.expect(KeepAwakeBites.piecesLeft(remaining: 1, fullLength: hour) == 1
                     && KeepAwakeBites.piecesLeft(remaining: -5, fullLength: hour) == 1,
                     "the last piece stays until the session is over")
        suite.expect(KeepAwakeBites.piecesLeft(remaining: nil, fullLength: nil) == 7,
                     "a session with no end never loses a piece")
        let end = now.addingTimeInterval(hour / 2)
        suite.expect(KeepAwakeBites.fullLength(previous: hour, previousEnd: end,
                                               newEnd: end.addingTimeInterval(900), now: now) == hour,
                     "added time gives pieces back instead of a new croissant")
        suite.expect(KeepAwakeBites.fullLength(previous: hour, previousEnd: end,
                                               newEnd: now.addingTimeInterval(600), now: now) == 600,
                     "an earlier end is a new session")
        suite.expect(KeepAwakeBites.noticeLead(fullLength: hour) == 300
                     && KeepAwakeBites.noticeLead(fullLength: 300) == nil,
                     "the notice comes five minutes before the end, and never for a session of five")
        suite.expect(KeepAwakeBites.minutesLeft(until: now.addingTimeInterval(2_521), now: now) == 43,
                     "minutes are rounded up")

        suite.expect(CroissantGeometry.pieces.count == KeepAwakeBites.pieceCount,
                     "the mark is drawn from as many pieces as the timer counts")
        let boxes = CroissantGeometry.pieces.map(\.boundingBoxOfPath)
        suite.expect(boxes.allSatisfy { !$0.isEmpty && CroissantGeometry.bounds.insetBy(dx: -2, dy: -2).contains($0) },
                     "every piece has an outline inside the mark's bounds")
        suite.expect(zip(boxes, boxes.dropFirst()).allSatisfy { $0.midX < $1.midX },
                     "pieces run left to right, so they are eaten from the right")
        let target = CGRect(x: 10, y: 20, width: 200, height: 100)
        let fitted = CroissantGeometry.bounds.applying(CroissantGeometry.transform(fitting: target))
        suite.expect(target.insetBy(dx: -0.01, dy: -0.01).contains(fitted) && abs(fitted.midX - target.midX) < 0.01,
                     "the mark scales to fit and stays centered")
    }

    private static func shortList(_ suite: TestSuite) {
        var usage = PanelToolUsage.decode("cleaner:3,nonsense:9,mixer:0,screenOCR:x,screenOCR:1")
        suite.expect(usage == [.cleaner: 3, .screenOCR: 1], "damaged usage entries are dropped")
        suite.expect(PanelToolUsage.decode(PanelToolUsage.encode(usage)) == usage, "usage survives a round trip")

        let suggested = PanelToolUsage.shortList(usage: [:]) { _ in true }
        suite.expect(suggested.tools.count == PanelToolUsage.listLength && !suggested.isHabit,
                     "a new install gets a full list, called a suggestion")
        usage = PanelToolUsage.recording(.portManager, in: [.cleaner: 2, .screenOCR: 2])
        let habit = PanelToolUsage.shortList(usage: usage) { $0 != .screenOCR }
        suite.expect(Array(habit.tools.prefix(2)) == [.cleaner, .portManager] && !habit.tools.contains(.screenOCR),
                     "the most opened tool leads, and a tool that is off is not offered")
        suite.expect(Set(habit.tools).count == habit.tools.count, "no tool is listed twice")
        suite.expect(PanelToolUsage.shortList(usage: usage) { _ in true }.isHabit,
                     "three tools with a history make it a list of habits")
        let capped = PanelToolUsage.recording(.cleaner, in: [.cleaner: PanelToolUsage.countCap, .mixer: 400])
        suite.expect(capped[.cleaner] == 500 && capped[.mixer] == 200, "counts halve at the cap and keep their order")
    }

    private static func search(_ suite: TestSuite) {
        let hub = FeatureStrings.hub(.enUS)
        let entries = AppFeature.allCases.map {
            PanelToolSearch.Entry(feature: $0, title: $0.hubTitle(Strings.localized(.enUS), hub: hub),
                                  summary: $0.hubDescription(hub), keywords: [])
        }
        func find(_ query: String) -> [AppFeature] { PanelToolSearch.matches(query, in: entries) }
        for feature in AppFeature.allCases {
            let title = feature.hubTitle(Strings.localized(.enUS), hub: hub)
            suite.expect(find(title).contains(feature), "searching \(title) finds it")
        }
        suite.expect(find("caffeine").first == .keepAwake, "a job in everyday words finds its tool")
        suite.expect(find("mute mic").contains(.micMute), "words match in any order")
        suite.expect(find("DISK space").contains(.cleaner), "case does not matter")
        suite.expect(find("   ").isEmpty && find("zzqx").isEmpty, "nothing typed or nothing found gives no rows")
    }

    private static func permissions(_ suite: TestSuite) {
        let first = PermissionWitness.observe("accessibility", granted: true, build: "1", in: [:])
        suite.expect(!first.lost, "a granted permission is not a loss")
        let updated = PermissionWitness.observe("accessibility", granted: false, build: "2", in: first.sightings)
        suite.expect(updated.lost, "a permission gone with a new build is a loss")
        suite.expect(PermissionWitness.observe("accessibility", granted: false, build: "2",
                                               in: updated.sightings).lost, "and stays one until it is answered")
        let revoked = PermissionWitness.observe("accessibility", granted: false, build: "1", in: first.sightings)
        suite.expect(!revoked.lost && revoked.sightings.isEmpty,
                     "a permission switched off within one build is the person's choice")
        suite.expect(!PermissionWitness.observe("screenRecording", granted: false, build: "2",
                                                in: first.sightings).lost, "one never held is not missed")
        suite.expect(PermissionWitness.decode(PermissionWitness.encode(first.sightings)) == first.sightings
                     && PermissionWitness.decode("broken").isEmpty, "the record survives a round trip")
    }

    private static func cleanerReport(_ suite: TestSuite) {
        let files = FileManager.default
        let root = files.temporaryDirectory.appendingPathComponent("LastBiteTests-\(UUID().uuidString)")
        defer { try? files.removeItem(at: root) }
        let home = root.appendingPathComponent("home/nested"), trash = root.appendingPathComponent("trash")
        try? files.createDirectory(at: trash, withIntermediateDirectories: true)
        func moved(_ name: String, trashed: Bool = true) -> CleanerReport.Moved {
            let url = trash.appendingPathComponent(name)
            if trashed { try? Data(name.utf8).write(to: url) }
            return .init(name: name, category: .caches, size: 10, origin: home.appendingPathComponent(name),
                         trashed: trashed ? url : nil, identity: UninstallerSupport.fileIdentity(at: url))
        }
        let back = moved("back"), viaFinder = moved("finder", trashed: false)
        let occupied = moved("occupied"), replaced = moved("replaced")
        try? files.createDirectory(at: home, withIntermediateDirectories: true)
        try? Data("new".utf8).write(to: occupied.origin)
        let other = trash.appendingPathComponent("other")
        try? Data("someone else's".utf8).write(to: other)
        if let url = replaced.trashed {
            try? files.moveItem(at: url, to: trash.appendingPathComponent("kept"))
            try? files.moveItem(at: other, to: url)
        }
        let missing = CleanerReport.returnHome([back, viaFinder, occupied, replaced])
        suite.expect(missing == ["finder", "occupied", "replaced"], "what could not go back is named: \(missing)")
        suite.expect((try? Data(contentsOf: back.origin)) == Data("back".utf8), "an item goes back where it was")
        suite.expect((try? Data(contentsOf: occupied.origin)) == Data("new".utf8),
                     "a file that took the place meanwhile is never replaced")

        let held = CleanerReport.Stayed(id: UUID(), name: "held", category: .logs, reason: .refused)
        let other2 = CleanerReport.Stayed(id: UUID(), name: "other", category: .logs, reason: .changed)
        let before = CleanerReport(moved: [back], stayed: [held, other2])
        let after = before.adding(CleanerReport(moved: [viaFinder]), retried: [held.id])
        suite.expect(after.stayed == [other2] && after.freed == 20 && after.canPutBack,
                     "a retry adds to the first pass and drops only what it settled")
        suite.expect(!CleanerReport(erased: 5).canPutBack, "an emptied Trash offers no way back")
    }

    private static func settingsChanges(_ suite: TestSuite) {
        let keys: Set<String> = ["switch", "choice", "list", "same", "new"]
        let changes = SettingsChangeSupport.changes(
            from: ["switch": true, "choice": "left", "list": "a,b", "same": 1],
            to: ["switch": false, "choice": "right", "list": "b,a", "same": 1, "new": 3, "unknown": 1], keys: keys)
        suite.expect(Set(changes.keys) == ["switch", "choice", "new"],
                     "only tracked values a plain write can restore are offered back")
        suite.expect(changes["switch"] as? Bool == true && changes.keys.contains("new") && (changes["new"] ?? nil) == nil,
                     "each keeps its old value, or that it had none")
        let drag = SettingsChangeSupport.merging(["size": 1], with: ["size": 5, "other": 2])
        suite.expect(drag["size"] as? Int == 1 && drag["other"] as? Int == 2, "a drag leads back to where it began")
        let tracked = SettingsChangeSupport.trackedKeys()
        suite.expect(tracked.isDisjoint(with: SettingsBackupSupport.machineStateKeys)
                     && !tracked.contains(DefaultsKey.language),
                     "state a tool saves on its own is not undone as if the person had changed it")
        suite.expect(AppFeature.allCases.allSatisfy { tracked.contains($0.availabilityKey) },
                     "turning any tool on or off can be undone")
    }

    private static func strings(_ suite: TestSuite) {
        for language in AppLanguage.allCases {
            let text = FeatureStrings.lastBite(language)
            for count in [1, 2, 5, 21, 77] {
                suite.expect(text.tools(count).contains("\(count)") && text.items(count).contains("\(count)"),
                             "\(language.rawValue) counts \(count)")
            }
            suite.expect(text.endingTitle(at: "3:20").contains("3:20") && text.pieces(3).contains("3"),
                         "\(language.rawValue) fills in the notice")
        }
        suite.expect(FeatureStrings.lastBite(.enUS).lost(1).contains("1 tool.")
                     && FeatureStrings.lastBite(.enUS).lost(9).contains("9 tools."),
                     "one lost tool and several read naturally")
    }
}
