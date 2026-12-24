// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation
import os.log
import UserNotifications

enum Notifier {
    static let whatsAppOrganizerUndoActionIdentifier =
        "io.github.justrice.notification.whatsapp-organizer.undo"
    private static let whatsAppOrganizerTransactionKey =
        "io.github.justrice.notification.whatsapp-organizer.transaction"
    private static let whatsAppOrganizerCategoryIdentifier =
        "io.github.justrice.notification.whatsapp-organizer"
    static let keepAwakeAddTimeActionIdentifier = "io.github.justrice.notification.keep-awake.add-time"
    static let keepAwakeStopActionIdentifier = "io.github.justrice.notification.keep-awake.stop"
    private static let keepAwakeEndingCategoryIdentifier = "io.github.justrice.notification.keep-awake-ending"
    /// Every category registered so far. The system replaces its whole set on
    /// each registration, so a new one has to bring the others along.
    private static var categories: [String: UNNotificationCategory] = [:]
    private static let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "crossaint",
                                    category: "notifications")

    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            // A denied prompt is the user's call; a request that ERRORS means
            // notifications silently cannot work at all — leave a trace so
            // that state is diagnosable instead of invisible.
            if let error {
                log.error("notification authorization failed: \(error.localizedDescription, privacy: .public)")
            } else if !granted {
                log.notice("notification authorization not granted")
            }
        }
    }

    static func post(title: String, body: String) {
        post(title: title, body: body, categoryIdentifier: nil, userInfo: [:])
    }

    static func postWhatsAppOrganization(title: String,
                                         body: String,
                                         undoTitle: String,
                                         transactionID: UUID) {
        let undo = UNNotificationAction(
            identifier: whatsAppOrganizerUndoActionIdentifier,
            title: undoTitle,
            options: [.foreground])
        register(UNNotificationCategory(identifier: whatsAppOrganizerCategoryIdentifier,
                                        actions: [undo], intentIdentifiers: [], options: []))
        post(title: title, body: body,
             categoryIdentifier: whatsAppOrganizerCategoryIdentifier,
             userInfo: [whatsAppOrganizerTransactionKey: transactionID.uuidString])
    }

    /// The last-bite notice. Its identifier is fixed, so a newer one replaces
    /// it and stopping or extending the session can take it back.
    static func postKeepAwakeEnding(title: String, body: String, addTitle: String, stopTitle: String) {
        register(UNNotificationCategory(
            identifier: keepAwakeEndingCategoryIdentifier,
            actions: [
                UNNotificationAction(identifier: keepAwakeAddTimeActionIdentifier, title: addTitle, options: []),
                UNNotificationAction(identifier: keepAwakeStopActionIdentifier, title: stopTitle, options: []),
            ],
            intentIdentifiers: [], options: []))
        post(title: title, body: body,
             categoryIdentifier: keepAwakeEndingCategoryIdentifier,
             userInfo: [:],
             identifier: keepAwakeEndingCategoryIdentifier)
        keepAwakeEndingPosted = true
    }

    /// Nothing asks the notification center unless a notice went out, since
    /// every start and stop of a session comes through here.
    static func withdrawKeepAwakeEnding() {
        guard keepAwakeEndingPosted else { return }
        keepAwakeEndingPosted = false
        UNUserNotificationCenter.current()
            .removeDeliveredNotifications(withIdentifiers: [keepAwakeEndingCategoryIdentifier])
    }

    private static var keepAwakeEndingPosted = false

    private static func register(_ category: UNNotificationCategory) {
        categories[category.identifier] = category
        UNUserNotificationCenter.current().setNotificationCategories(Set(categories.values))
    }

    static func whatsAppOrganizerTransactionID(from response: UNNotificationResponse) -> UUID? {
        guard response.actionIdentifier == whatsAppOrganizerUndoActionIdentifier,
              let raw = response.notification.request.content.userInfo[
                whatsAppOrganizerTransactionKey] as? String else { return nil }
        return UUID(uuidString: raw)
    }

    private static func post(title: String,
                             body: String,
                             categoryIdentifier: String?,
                             userInfo: [AnyHashable: Any],
                             identifier: String = UUID().uuidString) {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional else {
                log.notice("notification dropped: authorization status \(settings.authorizationStatus.rawValue)")
                return
            }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            if let categoryIdentifier { content.categoryIdentifier = categoryIdentifier }
            content.userInfo = userInfo
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
            center.add(request) { error in
                if let error {
                    log.error("notification delivery failed: \(error.localizedDescription, privacy: .public)")
                }
            }
        }
    }
}
