// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine

/// What the panel and the menu bar need to know about a Keep awake session
/// besides whether it runs: how long a whole croissant lasts, which session
/// was just stopped and can come back, and when to say it is about to end.
/// It only watches `KeepAwakeManager`, which stays in charge of the session.
/// Main thread only.
final class KeepAwakeTrail: ObservableObject {
    static let shared = KeepAwakeTrail()

    /// A session someone stopped by hand. `end` is nil when it had none.
    struct Stopped: Equatable {
        let end: Date?
        let fullLength: TimeInterval?
        let stoppedAt: Date
    }

    @Published private(set) var fullLength: TimeInterval?
    @Published private(set) var stopped: Stopped?

    private var cancellables = Set<AnyCancellable>()
    private var currentEnd: Date?
    private var hadManualSession = false
    private var endedByItself = false
    private var noticeTimer: Timer?

    private init() {}

    func start() {
        guard cancellables.isEmpty else { return }
        let manager = KeepAwakeManager.shared
        // One turn of the run loop later the manager has finished changing
        // everything it changes for one start or stop, so this reads a
        // settled session instead of half of one.
        manager.objectWillChange
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.read() }
            .store(in: &cancellables)
        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.noticePreferenceMayHaveChanged() }
            .store(in: &cancellables)
        read()
    }

    /// The timer or the battery ended it, so there is nothing to take back.
    func sessionEndedByItself() {
        endedByItself = true
        Notifier.withdrawKeepAwakeEnding()
    }

    /// Pieces of the croissant left right now, whole while nothing runs down.
    var piecesLeft: Int {
        KeepAwakeBites.piecesLeft(remaining: KeepAwakeManager.shared.endDate?.timeIntervalSinceNow,
                                  fullLength: fullLength)
    }

    /// Whether the stopped session still has time left to give back.
    func canUndoStop(now: Date = Date()) -> Bool {
        guard let stopped, AppFeature.keepAwake.isAvailable else { return false }
        return stopped.end.map { $0 > now } ?? true
    }

    /// Puts the stopped session back with the end it had. The pick the switch
    /// reuses is left alone: undoing a stop is not choosing an end time.
    func undoStop() {
        guard canUndoStop(), let stopped else { return }
        let defaults = UserDefaults.standard
        if let end = stopped.end {
            let usesUntil = defaults.bool(forKey: DefaultsKey.keepAwakeSwitchUsesUntil)
            let untilTime = defaults.double(forKey: DefaultsKey.keepAwakeUntilTime)
            KeepAwakeManager.shared.activate(until: end)
            defaults.set(usesUntil, forKey: DefaultsKey.keepAwakeSwitchUsesUntil)
            defaults.set(untilTime, forKey: DefaultsKey.keepAwakeUntilTime)
            fullLength = stopped.fullLength
            currentEnd = end
            scheduleNotice()
        } else {
            let duration = defaults.integer(forKey: DefaultsKey.defaultDuration)
            KeepAwakeManager.shared.activate(minutes: 0)
            defaults.set(duration, forKey: DefaultsKey.defaultDuration)
        }
        self.stopped = nil
    }

    func forgetStop() {
        if stopped != nil { stopped = nil }
    }

    /// The notice's "add time" action. By the time it is pressed the session
    /// may be over, and then it means "another fifteen minutes from now".
    func addTimeFromNotice(minutes: Int) {
        let manager = KeepAwakeManager.shared
        if manager.isActive {
            manager.extend(minutes: minutes)
        } else {
            manager.activate(until: Date().addingTimeInterval(TimeInterval(minutes) * 60))
        }
    }

    func stopFromNotice() {
        guard KeepAwakeManager.shared.isActive else { return }
        KeepAwakeManager.shared.toggle()
    }

    private func read(now: Date = Date()) {
        let manager = KeepAwakeManager.shared
        if manager.isActive {
            endedByItself = false
            forgetStop()
            hadManualSession = manager.sessionTrigger == .manual
            guard manager.endDate != currentEnd else { return }
            let length = manager.endDate.map {
                KeepAwakeBites.fullLength(previous: fullLength, previousEnd: currentEnd, newEnd: $0, now: now)
            }
            currentEnd = manager.endDate
            if fullLength != length { fullLength = length }
            scheduleNotice()
            return
        }
        if hadManualSession, !endedByItself, currentEnd.map({ $0 > now }) ?? true {
            stopped = Stopped(end: currentEnd, fullLength: fullLength, stoppedAt: now)
        }
        hadManualSession = false
        endedByItself = false
        currentEnd = nil
        if fullLength != nil { fullLength = nil }
        cancelNotice()
    }

    // MARK: - Last bite

    private var noticeWanted = true

    private func noticePreferenceMayHaveChanged() {
        let wanted = UserDefaults.standard.bool(forKey: DefaultsKey.keepAwakeEndingNotice)
        guard wanted != noticeWanted else { return }
        scheduleNotice()
    }

    private func scheduleNotice() {
        cancelNotice()
        noticeWanted = UserDefaults.standard.bool(forKey: DefaultsKey.keepAwakeEndingNotice)
        guard noticeWanted, let end = currentEnd, let fullLength,
              let lead = KeepAwakeBites.noticeLead(fullLength: fullLength) else { return }
        let fire = end.addingTimeInterval(-lead)
        // Turning the notice on inside its own window would announce an end
        // the person is already looking at.
        guard fire > Date() else { return }
        let timer = Timer(fire: fire, interval: 0, repeats: false) { [weak self] _ in
            self?.postNotice(end: end)
        }
        timer.tolerance = 5
        RunLoop.main.add(timer, forMode: .common)
        noticeTimer = timer
    }

    private func cancelNotice() {
        noticeTimer?.invalidate()
        noticeTimer = nil
        Notifier.withdrawKeepAwakeEnding()
    }

    private func postNotice(end: Date) {
        noticeTimer = nil
        guard KeepAwakeManager.shared.isActive, KeepAwakeManager.shared.endDate == end else { return }
        let strings = FeatureStrings.lastBite(L10n.shared.language)
        Notifier.postKeepAwakeEnding(title: strings.endingTitle(at: LastBiteText.clock(end)),
                                     body: strings.endingBody,
                                     addTitle: strings.addTime,
                                     stopTitle: strings.letItSleep)
    }
}
