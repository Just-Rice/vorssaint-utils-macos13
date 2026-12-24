// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import Combine
import Network

/// Knows that a speed test failed because the Mac is offline, and starts it
/// again when the connection is back. The path monitor runs only from a
/// failed test until the test runs or the person stops waiting. Main thread
/// only.
final class SpeedTestWaiter: ObservableObject {
    static let shared = SpeedTestWaiter()

    /// A test was asked for, the Mac has no connection, and the test will
    /// start by itself.
    @Published private(set) var isWaiting = false

    private let speed = SpeedTest.shared
    private var monitor: NWPathMonitor?
    private var phaseObserver: AnyCancellable?

    private init() {
        // The published value arrives before it is stored, so what it leads
        // to waits for the next turn.
        phaseObserver = speed.$phase
            .receive(on: DispatchQueue.main)
            .sink { [weak self] phase in
                if case .failed = phase { self?.watch() } else if phase != .idle { self?.stop() }
            }
    }

    func stopWaiting() {
        stop()
        speed.cancel()
    }

    func openWiFiSettings() {
        let pane = "x-apple.systempreferences:com.apple.wifi-settings-extension"
        if let url = URL(string: pane) { NSWorkspace.shared.open(url) }
    }

    private func watch() {
        guard monitor == nil else { return }
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self, self.monitor != nil else { return }
            if path.status != .satisfied {
                self.isWaiting = true
            } else if self.isWaiting {
                self.stop()
                // A path reads as back a moment before names resolve on it.
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { self.speed.start() }
            } else {
                // Online, so the test failed for another reason and trying
                // again is the person's call.
                self.stop()
            }
        }
        self.monitor = monitor
        monitor.start(queue: .main)
    }

    private func stop() {
        monitor?.cancel()
        monitor = nil
        if isWaiting { isWaiting = false }
    }
}
