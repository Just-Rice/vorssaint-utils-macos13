// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import SwiftUI
import Vision

/// Temporary: draws the panel to files on a CI Mac.
enum PanelProbe {
    static var folder = URL(fileURLWithPath: "probe")
    static var windows: [NSWindow] = []

    static func wait(_ seconds: TimeInterval) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }

    static func shoot(_ window: NSWindow, _ name: String) {
        guard let view = window.contentView, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        if let context = NSGraphicsContext(bitmapImageRep: rep) {
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            context.compositingOperation = .destinationOver
            (window.appearance?.name == .darkAqua ? NSColor(white: 0.14, alpha: 1) : .white).setFill()
            NSRect(origin: .zero, size: view.bounds.size).fill(using: .destinationOver)
            NSGraphicsContext.restoreGraphicsState()
        }
        try? rep.representation(using: .png, properties: [:])?.write(to: folder.appendingPathComponent(name + ".png"))
        print("shot", name, view.bounds.size)
        guard let image = rep.cgImage else { return }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        try? VNImageRequestHandler(cgImage: image).perform([request])
        for line in request.results ?? [] {
            guard let text = line.topCandidates(1).first?.string else { continue }
            let box = line.boundingBox
            print("   ", Int((1 - box.maxY) * view.bounds.height), Int(box.minX * view.bounds.width), text)
        }
    }

    static func host<V: View>(_ view: V, dark: Bool = false, width: CGFloat? = nil) -> NSWindow {
        let controller = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: controller)
        window.styleMask = [.titled, .closable]
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        if !dark, let view = window.contentView { view.wantsLayer = true; view.layer?.backgroundColor = .white }
        window.backgroundColor = dark ? NSColor(white: 0.14, alpha: 1) : .white
        window.setFrameOrigin(NSPoint(x: 200, y: 200))
        window.makeKeyAndOrderFront(nil)
        windows.append(window)
        wait(1.2)
        return window
    }

    static func piece<V: View>(_ name: String, dark: Bool = false, @ViewBuilder _ view: () -> V) {
        let window = host(view().frame(width: 308).padding(12).lastBiteTint(), dark: dark)
        shoot(window, name)
        window.orderOut(nil)
    }

    static func click(_ window: NSWindow, _ point: NSPoint) {
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            if let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                              windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) {
                window.sendEvent(event)
            }
        }
        wait(0.8)
    }

    static func runAndExit() -> Never {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        app.finishLaunching()
        app.activate(ignoringOtherApps: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        KeepAwakeTrail.shared.start()

        MenuPanelFocus.shared.setPopoverVisible(true)
        MenuPanelFocus.shared.showNormalPanel()
        let panel = host(MenuPanelView())
        shoot(panel, "01-home-idle")
        KeepAwakeManager.shared.activate(until: Date().addingTimeInterval(42 * 60))
        wait(1)
        shoot(panel, "02-home-awake")
        if let editor = panel.firstResponder as? NSTextView {
            editor.insertText("disk space", replacementRange: editor.selectedRange())
            wait(0.8)
            shoot(panel, "03-search")
            editor.selectAll(nil)
            editor.insertText("make coffee", replacementRange: editor.selectedRange())
            wait(0.8)
            shoot(panel, "04-search-none")
        } else {
            print("PROBE: search field is not focused, first responder", String(describing: panel.firstResponder))
        }
        MenuPanelFocus.shared.showNormalPanel()
        wait(0.8)
        click(panel, NSPoint(x: 50, y: 26))
        shoot(panel, "05-all-tools")
        PanelTools.shared.set(.mixer, on: !AppFeature.mixer.isOnInPanel)
        wait(0.5)
        shoot(panel, "06-all-tools-change")
        PanelTools.shared.undoChange()
        KeepAwakeManager.shared.toggle()
        MenuPanelFocus.shared.showNormalPanel()
        wait(1)
        shoot(panel, "07-home-stopped")
        for section in PanelSectionID.allCases where PanelLayout.isVisibleInPanel(section) {
            MenuPanelFocus.shared.focus(section)
            wait(1)
            shoot(panel, "08-section-\(section.rawValue)")
        }
        MenuPanelFocus.shared.focus(.cpu)
        wait(1)
        shoot(panel, "09-metric")
        panel.orderOut(nil)

        for language in [AppLanguage.de, .ru, .ja] {
            L10n.shared.language = language
            MenuPanelFocus.shared.showNormalPanel()
            KeepAwakeManager.shared.activate(until: Date().addingTimeInterval(95 * 60))
            let window = host(MenuPanelView(), dark: language == .de)
            shoot(window, "10-home-\(language.rawValue)")
            window.orderOut(nil)
        }
        L10n.shared.language = .enUS

        piece("11-croissant") {
            VStack { ForEach(0..<8, id: \.self) { CroissantView(piecesLeft: $0, width: 60) } }
        }
        piece("12-offline") { SpeedTestOfflineNotice() }
        piece("13-mixer") { MixerUnavailableNotice() }
        piece("13-mixer-dark", dark: true) { MixerUnavailableNotice() }

        UserDefaults.standard.set(PermissionWitness.encode(["accessibility": .init(build: "old"),
                                                            "screenRecording": .init(build: "old")]),
                                  forKey: DefaultsKey.permissionWitness)
        PanelTools.shared.set(.switcher, on: true)
        PanelTools.shared.set(.windowLayout, on: true)
        PermissionWatch.shared.start()
        wait(4)
        print("PROBE: accessibility", Permissions.shared.accessibility, "screen", Permissions.shared.screenRecording)
        print("PROBE: permission notice", String(describing: PermissionWatch.shared.notice))
        PermissionWatch.shared.notice = .lost([.switcher, .windowLayout, .dockPreview, .textSnippets, .screenOCR, .superKey])
        piece("14-permissions") { PermissionLossNotice() }

        cleaner()

        let settings = NSHostingController(rootView: SettingsView())
        settings.sizingOptions = []
        for dark in [false, true] {
            let window = SettingsWindow(contentViewController: settings)
            window.styleMask = [.titled, .closable, .resizable]
            window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            window.setContentSize(NSSize(width: 900, height: 1500))
            window.makeKeyAndOrderFront(nil)
            wait(2)
            shoot(window, dark ? "16-settings-dark" : "16-settings")
        }
        exit(0)
    }

    static func cleaner() {
        let files = FileManager.default
        let logs = URL(fileURLWithPath: NSHomeDirectory() + "/Library/Logs")
        for name in ["LastBiteProbeA", "LastBiteProbeB"] {
            let folder = logs.appendingPathComponent(name)
            try? files.createDirectory(at: folder, withIntermediateDirectories: true)
            try? Data(count: 3_000_000).write(to: folder.appendingPathComponent("a.log"))
        }
        let locked = logs.appendingPathComponent("LastBiteProbeB")
        try? files.setAttributes([.immutable: true], ofItemAtPath: locked.path)
        let cleaner = JunkCleaner.shared
        cleaner.scan(attended: false)
        for _ in 0..<120 where cleaner.phase != .results { wait(0.5) }
        for item in cleaner.items { cleaner.setInclude(item.name.hasPrefix("LastBiteProbe"), for: item.id) }
        print("PROBE: selected", cleaner.selectedCount)
        cleaner.cleanSelected(escalate: false)
        for _ in 0..<60 where cleaner.phase == .cleaning { wait(0.5) }
        print("PROBE: phase", cleaner.phase, "moved", cleaner.report?.moved.map(\.name) ?? [],
              "stayed", cleaner.report?.stayed.map { "\($0.name) \($0.reason)" } ?? [])
        piece("15-cleaner-done") { PanelCleanerView {} }
        let panel = windows[0]
        for query in ["cleaner", "uninstall", "homebrew", "clipboard", "window layout", "port", "clean url", "app updates", "media"] {
            panel.orderOut(nil)
            NSApp.activate(ignoringOtherApps: true)
            MenuPanelFocus.shared.showNormalPanel()
            panel.makeKeyAndOrderFront(nil)
            NotificationCenter.default.post(name: .menuPanelWillShow, object: nil)
            wait(1)
            guard let editor = panel.firstResponder as? NSTextView else {
                print("PROBE: no focus for", query, "active", NSApp.isActive, "key", panel.isKeyWindow, String(describing: panel.firstResponder)); continue }
            editor.insertText(query, replacementRange: editor.selectedRange())
            wait(0.8)
            click(panel, NSPoint(x: 90, y: (panel.contentView?.bounds.height ?? 0) - 78))
            print("PROBE: opened", query, String(describing: PanelInteractionState.shared.hostedSettingsPage))
            shoot(panel, "17-tool-" + query.replacingOccurrences(of: " ", with: "-"))
            MenuPanelFocus.shared.focus(.keepAwake)
            wait(0.5)
        }
        cleaner.putBack()
        for _ in 0..<20 where cleaner.isPuttingBack { wait(0.5) }
        print("PROBE: put back", String(describing: cleaner.report?.putBack), "exists",
              files.fileExists(atPath: logs.appendingPathComponent("LastBiteProbeA/a.log").path))
        piece("15-cleaner-put-back") { PanelCleanerView {} }
        try? files.setAttributes([.immutable: false], ofItemAtPath: locked.path)
    }
}
