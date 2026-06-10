//
//  RemindersView.swift
//  SpendBeam
//
//  (13) Real local notifications via NotificationManager: a weekly "log your
//  expenses" reminder, a debt reminder, and a "budget remainder < 10%" alert.
//  Preferences persist in @AppStorage; toggles schedule/cancel actual requests.
//

import SwiftUI

struct RemindersView: View {
    @EnvironmentObject var store: BudgetStore
    @EnvironmentObject var notifications: NotificationManager

    @AppStorage("remWeekly") private var weeklyOn = false
    @AppStorage("remWeeklyWeekday") private var weeklyWeekday = 2   // Monday
    @AppStorage("remWeeklyHour") private var weeklyHour = 18
    @AppStorage("remWeeklyMinute") private var weeklyMinute = 0

    @AppStorage("remDebt") private var debtOn = false
    @AppStorage("remDebtHour") private var debtHour = 10
    @AppStorage("remDebtMinute") private var debtMinute = 0

    @AppStorage("remLow") private var lowOn = false

    @State private var showDeniedAlert = false

    private let weekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    var body: some View {
        ScreenScaffold(title: "Reminders", subtitle: "Stay on top of the budget", showBack: true) {

            if !notifications.isAuthorized {
                CardView(tint: Theme.amber.opacity(0.4)) {
                    HStack(spacing: 10) {
                        Image(systemName: "bell.fill").foregroundColor(Theme.amber)
                        Text("Enable a reminder below to allow notifications.")
                            .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    }
                }
            }

            // Weekly expense reminder
            CardView {
                Toggle(isOn: Binding(get: { weeklyOn }, set: { toggleWeekly($0) })) {
                    reminderLabel("Log weekly expenses", "Reminds you to enter the week's spending", "calendar")
                }
                .toggleStyle(SwitchToggleStyle(tint: Theme.primary))

                if weeklyOn {
                    Divider().background(Theme.border).padding(.vertical, 10)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("DAY").font(Theme.caption(10)).foregroundColor(Theme.textInactive)
                        HStack(spacing: 6) {
                            ForEach(0..<7, id: \.self) { i in
                                Button(action: { weeklyWeekday = i + 1; applyWeekly() }) {
                                    Text(weekdays[i])
                                        .font(Theme.caption(11))
                                        .foregroundColor(weeklyWeekday == i + 1 ? Theme.onPrimary : Theme.textSecondary)
                                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                                        .background(weeklyWeekday == i + 1 ? Theme.primary : Theme.bgSoft)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }.buttonStyle(PlainButtonStyle())
                            }
                        }
                        timeRow(hour: $weeklyHour, minute: $weeklyMinute) { applyWeekly() }
                    }
                }
            }

            // Debt reminder
            CardView {
                Toggle(isOn: Binding(get: { debtOn }, set: { toggleDebt($0) })) {
                    reminderLabel("Outstanding payments", "Daily nudge while you owe vendors", "clock.fill")
                }
                .toggleStyle(SwitchToggleStyle(tint: Theme.primary))
                if debtOn {
                    Divider().background(Theme.border).padding(.vertical, 10)
                    timeRow(hour: $debtHour, minute: $debtMinute) { applyDebt() }
                    Text("Currently owed: \(store.money(store.totalOwed))")
                        .font(Theme.caption(11)).foregroundColor(Theme.amber).padding(.top, 6)
                }
            }

            // Low-budget alert
            CardView {
                Toggle(isOn: Binding(get: { lowOn }, set: { toggleLow($0) })) {
                    reminderLabel("Low-budget alert", "Warn when under 10% of budget remains", "exclamationmark.triangle.fill")
                }
                .toggleStyle(SwitchToggleStyle(tint: Theme.primary))
                if lowOn {
                    Divider().background(Theme.border).padding(.vertical, 10)
                    InfoRow(label: "Budget remaining", value: Formatters.percent(store.remainingPercent),
                            valueColor: store.remainingPercent < 10 ? Theme.red : Theme.primary)
                    ActionButton(title: "Send alert now if low", systemImage: "bell.fill", kind: .secondary) {
                        triggerLowCheck()
                    }
                    .padding(.top, 8)
                }
            }
        }
        .onAppear { notifications.refreshStatus() }
        .alert(isPresented: $showDeniedAlert) {
            Alert(title: Text("Notifications off"),
                  message: Text("Enable notifications for Spend Beam in the iOS Settings app to use reminders."),
                  dismissButton: .default(Text("OK")))
        }
    }

    // MARK: Rows

    private func reminderLabel(_ title: String, _ subtitle: String, _ icon: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundColor(Theme.primary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                Text(subtitle).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            }
        }
    }

    private func timeRow(hour: Binding<Int>, minute: Binding<Int>, onChange: @escaping () -> Void) -> some View {
        HStack {
            Text("TIME").font(Theme.caption(10)).foregroundColor(Theme.textInactive)
            Spacer()
            DatePicker("", selection: timeBinding(hour: hour, minute: minute, onChange: onChange),
                       displayedComponents: .hourAndMinute)
                .labelsHidden()
                .accentColor(Theme.primary)
        }
    }

    private func timeBinding(hour: Binding<Int>, minute: Binding<Int>, onChange: @escaping () -> Void) -> Binding<Date> {
        Binding(
            get: { Calendar.current.date(from: DateComponents(hour: hour.wrappedValue, minute: minute.wrappedValue)) ?? Date() },
            set: { newDate in
                let c = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                hour.wrappedValue = c.hour ?? 9
                minute.wrappedValue = c.minute ?? 0
                onChange()
            }
        )
    }

    // MARK: Toggle handlers

    private func toggleWeekly(_ on: Bool) {
        if on {
            notifications.ensurePermission { granted in
                if granted { weeklyOn = true; applyWeekly() } else { showDeniedAlert = true }
            }
        } else {
            weeklyOn = false
            notifications.cancelWeekly()
        }
    }
    private func applyWeekly() {
        guard weeklyOn else { return }
        notifications.scheduleWeekly(weekday: weeklyWeekday, hour: weeklyHour, minute: weeklyMinute)
    }

    private func toggleDebt(_ on: Bool) {
        if on {
            notifications.ensurePermission { granted in
                if granted { debtOn = true; applyDebt() } else { showDeniedAlert = true }
            }
        } else {
            debtOn = false
            notifications.cancelDebt()
        }
    }
    private func applyDebt() {
        guard debtOn else { return }
        notifications.scheduleDebt(hour: debtHour, minute: debtMinute, owedText: store.money(store.totalOwed))
    }

    private func toggleLow(_ on: Bool) {
        if on {
            notifications.ensurePermission { granted in
                if granted { lowOn = true; triggerLowCheck() } else { showDeniedAlert = true }
            }
        } else {
            lowOn = false
            notifications.cancelLowBudget()
        }
    }
    private func triggerLowCheck() {
        if store.remainingPercent < 10 {
            notifications.fireLowBudgetAlert(remainingText: store.money(max(store.remaining, 0)))
        }
    }
}
