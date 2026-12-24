// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// How often each tool was opened from the panel, which is what the panel's
/// short list is made of. Stored as "tool:count" pairs.
enum PanelToolUsage {
    static let listLength = 5
    /// Below this many tools with a history, the list is mostly suggestions
    /// and must not claim to be what the person uses.
    static let habitMinimum = 3
    static let countCap = 999

    /// Tools worth meeting first, in order, for a list with gaps to fill.
    static let starters: [AppFeature] = [
        .windowLayout, .clipboardHistory, .screenOCR, .cleaner, .mixer,
        .screenshot, .monitorCPU, .uninstaller, .screenRecorder, .quickToggles, .mediaTools, .appUpdates,
    ]

    static func decode(_ raw: String?) -> [AppFeature: Int] {
        var usage: [AppFeature: Int] = [:]
        for pair in (raw ?? "").split(separator: ",") {
            let parts = pair.split(separator: ":")
            guard parts.count == 2, let feature = AppFeature(rawValue: String(parts[0])),
                  let count = Int(parts[1]), count > 0 else { continue }
            usage[feature] = min(count, countCap)
        }
        return usage
    }

    static func encode(_ usage: [AppFeature: Int]) -> String {
        usage.filter { $0.value > 0 }
            .map { "\($0.key.rawValue):\($0.value)" }
            .sorted()
            .joined(separator: ",")
    }

    /// At the cap everything is halved, so an old favorite can still be
    /// overtaken by a new one.
    static func recording(_ feature: AppFeature, in usage: [AppFeature: Int]) -> [AppFeature: Int] {
        var next = usage
        if next[feature, default: 0] >= countCap {
            next = next.mapValues { $0 / 2 }.filter { $0.value > 0 }
        }
        next[feature, default: 0] += 1
        return next
    }

    /// The short list: most opened first, ties in catalog order, then the
    /// starters. Only tools that are on, and never one twice.
    static func shortList(usage: [AppFeature: Int], isOn: (AppFeature) -> Bool) -> (tools: [AppFeature], isHabit: Bool) {
        let used = AppFeature.allCases.enumerated()
            .filter { usage[$0.element, default: 0] > 0 && isOn($0.element) }
            .sorted {
                let left = usage[$0.element, default: 0], right = usage[$1.element, default: 0]
                return left == right ? $0.offset < $1.offset : left > right
            }
            .map(\.element)
        let fill = starters.filter { !used.contains($0) && isOn($0) }
        return (Array((used + fill).prefix(listLength)), used.count >= habitMinimum)
    }
}

/// Finds a tool from the job in plain words: its name first, then what it
/// does, then the words people use for it.
enum PanelToolSearch {
    struct Entry {
        let feature: AppFeature
        let title: String
        let summary: String
        let keywords: [String]
    }

    static func matches(_ query: String, in entries: [Entry]) -> [AppFeature] {
        let words = fold(query).split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return [] }
        let ranked = entries.enumerated().compactMap { offset, entry -> (rank: Int, offset: Int, feature: AppFeature)? in
            let title = fold(entry.title), summary = fold(entry.summary)
            let keywords = (entry.keywords + synonyms(for: entry.feature)).map(fold)
            var rank = 0
            // Every word has to land somewhere, in any order; the weakest
            // place one of them landed decides how good the match is.
            for word in words {
                if hasWord(title, startingWith: word) {
                    continue
                } else if title.contains(word) {
                    rank = max(rank, 1)
                } else if hasWord(summary, startingWith: word) || keywords.contains(where: { hasWord($0, startingWith: word) }) {
                    rank = max(rank, 2)
                } else if summary.contains(word) {
                    rank = max(rank, 3)
                } else {
                    return nil
                }
            }
            return (rank, offset, entry.feature)
        }
        return ranked.sorted { ($0.rank, $0.offset) < ($1.rank, $1.offset) }.map(\.feature)
    }

    private static func hasWord(_ text: String, startingWith prefix: String) -> Bool {
        text.hasPrefix(prefix)
            || text.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).contains { $0.hasPrefix(prefix) }
    }

    /// No locale, for the reason SettingsSearchSupport gives: Turkish would
    /// fold a dotted I away from the one the person typed.
    private static func fold(_ value: String) -> String {
        value.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// English words for the job that a tool's own copy does not use. The
    /// other languages search the localized name, description and option
    /// labels, which are passed in as keywords.
    static func synonyms(for feature: AppFeature) -> [String] {
        switch feature {
        case .switcher: return ["alt tab", "command tab", "windows"]
        case .dockPreview: return ["hover", "thumbnail", "windows"]
        case .dockClick: return ["minimize", "hide"]
        case .windowMaximizer: return ["fullscreen", "zoom", "green button", "window"]
        case .windowLayout: return ["snap", "tile", "split screen", "resize", "halves", "thirds", "window"]
        case .autoQuit: return ["close", "red button", "window"]
        case .spacesOrder: return ["desktops", "mission control"]
        case .scrollInverter, .scrollHorizontal: return ["wheel", "natural", "reverse", "trackpad"]
        case .smoothScroll, .linearScroll: return ["wheel", "mouse"]
        case .focusFollowsMouse: return ["hover", "window"]
        case .mouseAcceleration: return ["pointer speed", "cursor"]
        case .mouseNavigation, .mouseButtonShortcuts: return ["back", "forward", "side buttons"]
        case .middleClick: return ["trackpad", "three fingers", "tap"]
        case .mouseClickDebounce, .keyboardDebounce: return ["double", "chatter", "repeat"]
        case .textSnippets: return ["expand", "autotext", "abbreviation", "typing"]
        case .superKey: return ["caps lock", "hyper key"]
        case .quitWindowProtection: return ["accident", "command q"]
        case .clipboardHistory: return ["copy", "paste", "copied"]
        case .pastePlain: return ["formatting", "copy"]
        case .finderCutPaste: return ["move files", "command x"]
        case .finderRename: return ["f2", "files"]
        case .shelf: return ["drag", "drop", "hold files"]
        case .urlCleaner: return ["link", "trackers", "privacy", "copy"]
        case .diskImageInstaller: return ["dmg", "install"]
        case .mixer: return ["sound", "audio", "loud", "quiet", "music", "speaker"]
        case .soundOutputSwitcher: return ["audio", "headphones", "speaker", "airpods"]
        case .audioPriority: return ["sound", "headphones", "microphone", "airpods"]
        case .micMute: return ["sound", "audio", "call", "meeting", "microphone", "silence"]
        case .musicBlock: return ["sound", "itunes", "apple music", "play key"]
        case .keepAwake: return ["sleep", "caffeine", "lid", "battery", "amphetamine"]
        case .brightness: return ["screen", "monitor", "dim", "light"]
        case .extraBrightness: return ["screen", "hdr", "xdr", "light", "sun"]
        case .bluetoothSleep: return ["battery", "headphones"]
        case .quickLauncher: return ["open apps", "grid"]
        case .quickToggles: return ["dark mode", "wifi", "do not disturb", "desktop icons"]
        case .colorPicker: return ["hex", "eyedropper", "screen"]
        case .screenOCR: return ["ocr", "copy text", "image to text", "scan"]
        case .cleaningMode: return ["keyboard lock", "wipe", "screen"]
        case .mediaTools: return ["convert", "compress", "video", "image", "gif", "resize"]
        case .cleaner: return ["disk space", "storage", "cache", "junk", "free up", "trash"]
        case .uninstaller: return ["delete", "remove app", "storage", "leftovers"]
        case .homebrew: return ["packages", "terminal", "install"]
        case .appUpdates: return ["upgrade", "new version"]
        case .screenshot: return ["capture", "picture", "markup", "annotate", "screen"]
        case .cameraPreview: return ["mirror", "webcam", "call", "meeting"]
        case .radialMenu: return ["wheel", "pie", "gesture"]
        case .scratchpad: return ["notes", "write", "text"]
        case .commandBar: return ["spotlight", "launcher", "search", "raycast"]
        case .screenRecorder: return ["video", "capture", "gif", "screen"]
        case .wallpaper: return ["desktop picture", "background"]
        case .killProcess: return ["force quit", "frozen", "activity monitor", "stuck"]
        case .portManager: return ["localhost", "developer", "server", "network"]
        case .notch: return ["dynamic island", "camera housing"]
        case .notchCalendar: return ["events", "meeting"]
        case .notchNotifications: return ["alerts"]
        case .notchGestures: return ["swipe"]
        case .notchTimer: return ["countdown", "pomodoro"]
        case .notchAccessories: return ["battery", "airpods", "bluetooth"]
        case .notchLyrics, .notchQueue, .notchLiveEqualizer: return ["music", "song"]
        case .notchDownloads: return ["files", "browser"]
        case .notchAgents: return ["ai", "coding", "usage"]
        case .notchWatch: return ["screen area", "changes"]
        case .notchMascot: return ["pet", "companion"]
        case .monitorCPU: return ["processor", "temperature", "heat", "slow", "stats"]
        case .monitorGPU: return ["graphics", "temperature", "stats"]
        case .monitorMemory: return ["ram", "slow", "stats"]
        case .monitorNetwork: return ["internet", "wifi", "speed test", "ip address"]
        case .monitorDisk: return ["storage", "space", "ssd"]
        case .monitorPower: return ["battery", "charger", "watts", "energy"]
        case .connectedDevices: return ["usb", "bluetooth", "battery"]
        case .fanControl: return ["cooling", "heat", "noise", "temperature"]
        }
    }
}

/// Whether macOS dropped a permission together with an update. The entry it
/// keeps belongs to one build's signature, so a new build starts without it
/// while the person never switched anything off.
enum PermissionWitness {
    struct Sighting: Codable, Equatable {
        /// The build that last held the permission.
        var build: String
    }

    static func decode(_ raw: String?) -> [String: Sighting] {
        guard let data = raw?.data(using: .utf8) else { return [:] }
        return (try? JSONDecoder().decode([String: Sighting].self, from: data)) ?? [:]
    }

    static func encode(_ sightings: [String: Sighting]) -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return (try? encoder.encode(sightings)).flatMap { String(data: $0, encoding: .utf8) }
    }

    /// The updated record, and whether this permission left with an update.
    /// Losing it within one build is the person's own choice, and forgets it.
    static func observe(_ permission: String, granted: Bool, build: String,
                        in sightings: [String: Sighting]) -> (sightings: [String: Sighting], lost: Bool) {
        var next = sightings
        if granted {
            next[permission] = Sighting(build: build)
            return (next, false)
        }
        guard let last = sightings[permission] else { return (next, false) }
        if last.build == build {
            next[permission] = nil
            return (next, false)
        }
        return (next, true)
    }
}
