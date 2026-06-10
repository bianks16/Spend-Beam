//
//  NotificationManager.swift
//  SpendBeam
//
//  Thin wrapper over UNUserNotificationCenter. Requests permission, schedules and
//  cancels the three reminder types the spec asks for: weekly "log your expenses",
//  a debt reminder, and a "budget remainder < 10%" alert. All real requests.
//

import UserNotifications
import SwiftUI

final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @Published var isAuthorized = false

    private let weeklyID = "spendbeam.weekly"
    private let debtID   = "spendbeam.debt"
    private let lowID    = "spendbeam.low"

    private init() { refreshStatus() }

    // MARK: - Authorization

    func refreshStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isAuthorized = (settings.authorizationStatus == .authorized
                                     || settings.authorizationStatus == .provisional)
            }
        }
    }

    func requestAuthorization(_ completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
                DispatchQueue.main.async {
                    self.isAuthorized = granted
                    completion(granted)
                }
            }
    }

    /// Ensures permission, then runs `work` if granted.
    func ensurePermission(_ work: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            if settings.authorizationStatus == .notDetermined {
                self.requestAuthorization { granted in work(granted) }
            } else {
                let granted = settings.authorizationStatus == .authorized
                            || settings.authorizationStatus == .provisional
                DispatchQueue.main.async {
                    self.isAuthorized = granted
                    work(granted)
                }
            }
        }
    }

    // MARK: - Weekly expense reminder

    func scheduleWeekly(weekday: Int, hour: Int, minute: Int) {
        let content = UNMutableNotificationContent()
        content.title = "Spend Beam"
        content.body = "Time to log this week's renovation expenses."
        content.sound = .default

        var comps = DateComponents()
        comps.weekday = weekday        // 1 = Sunday ... 7 = Saturday
        comps.hour = hour
        comps.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        add(id: weeklyID, content: content, trigger: trigger)
    }
    func cancelWeekly() { remove(weeklyID) }

    // MARK: - Debt reminder

    func scheduleDebt(hour: Int, minute: Int, owedText: String) {
        let content = UNMutableNotificationContent()
        content.title = "Outstanding payments"
        content.body = owedText.isEmpty ? "Check who you still owe on the project." : "You still owe \(owedText)."
        content.sound = .default

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        add(id: debtID, content: content, trigger: trigger)
    }
    func cancelDebt() { remove(debtID) }

    // MARK: - Low-budget alert (remainder < 10%)

    /// Fires a near-immediate alert so the warning is delivered and testable.
    func fireLowBudgetAlert(remainingText: String) {
        let content = UNMutableNotificationContent()
        content.title = "Budget running low"
        content.body = "Only \(remainingText) of your budget remains. Review the beam before it bends."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        add(id: lowID, content: content, trigger: trigger)
    }
    func cancelLowBudget() { remove(lowID) }

    // MARK: - Plumbing

    private func add(id: String, content: UNMutableNotificationContent, trigger: UNNotificationTrigger) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request, withCompletionHandler: nil)
    }

    private func remove(_ id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    func cancelAll() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [weeklyID, debtID, lowID])
    }
}
