//
//  HistoryView.swift
//  SpendBeam
//
//  (12) Chronological timeline of project activity: expenses added, payments
//  settled, and the moments sections went over plan.
//

import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var store: BudgetStore

    private var events: [HistoryEvent] { store.historyEvents() }

    var body: some View {
        ScreenScaffold(title: "History", subtitle: "Added · paid · overrun", showBack: true) {
            if events.isEmpty {
                EmptyStateView(systemImage: "clock.arrow.circlepath",
                               title: "Nothing yet",
                               message: "Your project activity will appear here as you log expenses.")
            } else {
                ForEach(events) { event in
                    HStack(alignment: .top, spacing: 12) {
                        ZStack {
                            Circle().fill(event.kind.color.opacity(0.16)).frame(width: 38, height: 38)
                            Image(systemName: event.kind.icon)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(event.kind.color)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(event.title).font(Theme.heading(14)).foregroundColor(Theme.textPrimary)
                            Text(event.detail).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                            Text(Formatters.dateTime(event.date)).font(Theme.caption(10)).foregroundColor(Theme.textInactive)
                        }
                        Spacer()
                        if let amount = event.amount {
                            Text(store.money(amount))
                                .font(Theme.mono(14))
                                .foregroundColor(event.kind == .overrun ? Theme.red : Theme.textPrimary)
                        }
                    }
                    .padding(12)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
                }
            }
        }
    }
}
