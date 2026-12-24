// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine

/// Notices when an update cost the app a permission, says which tools stopped
/// because of it, and says so again once they are back. Main thread only.
final class PermissionWatch: ObservableObject {
    static let shared = PermissionWatch()

    enum Notice: Equatable {
        /// Tools waiting for a permission this build has to ask for again.
        case lost([AppFeature])
        case asked([AppFeature])
        case restored([AppFeature])

        var tools: [AppFeature] {
            switch self {
            case .lost(let tools), .asked(let tools), .restored(let tools): return tools
            }
        }
    }

    @Published private(set) var notice: Notice?

    private static let watched: [(kind: PermissionKind, permission: AppPermission)] = [
        (.accessibility, .accessibility), (.screenRecording, .screenRecording),
    ]
    private var lost: Set<PermissionKind> = []
    private var announced = false
    private var cancellables = Set<AnyCancellable>()

    private init() {}

    func start() {
        guard cancellables.isEmpty else { return }
        let permissions = Permissions.shared
        Publishers.CombineLatest(permissions.$accessibility, permissions.$screenRecording)
            // The first real reading lands a moment after launch; the values
            // before it are placeholders that would read as a loss.
            .dropFirst()
            .debounce(for: .seconds(1), scheduler: DispatchQueue.main)
            .sink { [weak self] accessibility, screenRecording in
                self?.read([.accessibility: accessibility, .screenRecording: screenRecording])
            }
            .store(in: &cancellables)
        // With nothing granted no reading ever changes the placeholders, so
        // the check also runs once on its own.
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            self?.read([.accessibility: permissions.accessibility,
                        .screenRecording: permissions.screenRecording])
        }
    }

    func turnBackOn() {
        guard case .lost(let tools) = notice else { return }
        notice = .asked(tools)
        // One prompt at a time: the second is asked once the first is granted.
        askNext()
    }

    /// "Not now" is an answer, so the same loss is not raised at every launch.
    func dismiss() {
        if case .restored = notice {} else {
            var sightings = Self.saved
            for kind in lost { sightings[Self.key(kind)] = nil }
            Self.save(sightings)
            lost = []
        }
        notice = nil
    }

    private func askNext() {
        guard let next = Self.watched.first(where: { lost.contains($0.kind) }) else { return }
        Permissions.shared.startOver(next.kind)
    }

    private func read(_ granted: [PermissionKind: Bool]) {
        var sightings = Self.saved
        let before = lost
        for (kind, _) in Self.watched {
            let result = PermissionWitness.observe(Self.key(kind), granted: granted[kind] ?? false,
                                                   build: Self.build, in: sightings)
            sightings = result.sightings
            if result.lost { lost.insert(kind) } else { lost.remove(kind) }
        }
        Self.save(sightings)

        let waiting = tools(for: lost)
        switch notice {
        case .none, .lost:
            notice = waiting.isEmpty ? nil : .lost(waiting)
            if !waiting.isEmpty { announce(waiting) }
        case .asked(let tools):
            if lost.isEmpty {
                notice = .restored(tools)
            } else if lost != before {
                askNext()
            }
        case .restored:
            break
        }
    }

    private func tools(for kinds: Set<PermissionKind>) -> [AppFeature] {
        let waiting = Self.watched.filter { kinds.contains($0.kind) }
            .reduce(into: Set<AppFeature>()) { $0.formUnion(AppFeature.activeFeatures(using: $1.permission)) }
        return AppFeature.allCases.filter(waiting.contains)
    }

    /// The tools stopped without a sound, so this one is said out loud, once.
    private func announce(_ tools: [AppFeature]) {
        guard !announced else { return }
        announced = true
        let strings = FeatureStrings.lastBite(L10n.shared.language)
        Notifier.post(title: strings.lost(tools.count), body: strings.lostBody)
    }

    /// Version and the moment the executable was written: a rebuild of the
    /// same version is signed differently too.
    private static let build: String = {
        let written = Bundle.main.executableURL
            .flatMap { try? $0.resourceValues(forKeys: [.contentModificationDateKey]) }?
            .contentModificationDate
        return "\(AppInfo.version)@\(Int(written?.timeIntervalSince1970 ?? 0))"
    }()

    private static func key(_ kind: PermissionKind) -> String {
        kind == .screenRecording ? "screenRecording" : "accessibility"
    }

    private static var saved: [String: PermissionWitness.Sighting] {
        PermissionWitness.decode(UserDefaults.standard.string(forKey: DefaultsKey.permissionWitness))
    }

    private static func save(_ sightings: [String: PermissionWitness.Sighting]) {
        guard sightings != saved else { return }
        UserDefaults.standard.set(PermissionWitness.encode(sightings), forKey: DefaultsKey.permissionWitness)
    }
}
