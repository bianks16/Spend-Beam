//
//  BudgetBeamView.swift
//  SpendBeam
//
//  (01) The signature screen. A full-width budget beam shows plan vs actual for
//  the whole project, the remaining balance, and bends red when overrun is
//  forecast. Quick actions jump to Add Expense, Sections and Forecast.
//

import SwiftUI

struct BudgetBeamView: View {
    @EnvironmentObject var store: BudgetStore
    let switchTab: (AppTab) -> Void
    let onAddExpense: () -> Void

    var body: some View {
        ScreenScaffold(title: "Budget Beam", subtitle: store.project.name,
                       actionIcon: "plus", action: onAddExpense) {

            beamCard

            actionButtons

            // Numbers strip
            HStack(spacing: 10) {
                StatTile(value: store.money(store.totalSpent), label: "Spent",
                         systemImage: "arrow.down.circle.fill", tint: Theme.spending)
                StatTile(value: store.money(max(store.remaining, 0)),
                         label: store.remaining >= 0 ? "Remaining" : "Over budget",
                         systemImage: store.remaining >= 0 ? "leaf.fill" : "exclamationmark.triangle.fill",
                         tint: store.remaining >= 0 ? Theme.primary : Theme.red)
            }
            HStack(spacing: 10) {
                StatTile(value: store.money(store.totalBudget), label: "Total budget",
                         systemImage: "dollarsign.circle.fill", tint: Theme.textSecondary)
                StatTile(value: Formatters.percent(store.percentConsumed), label: "Consumed",
                         systemImage: "speedometer", tint: store.status.color, mono: false)
            }

            forecastChip

            recentSection
        }
    }

    // MARK: Beam hero

    private var beamCard: some View {
        CardView {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: store.status.icon)
                    Text(store.status.label)
                }
                .font(Theme.caption(12))
                .foregroundColor(store.status.color)
                Spacer()
                Text("\(store.daysElapsed) days in")
                    .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            }
            .padding(.bottom, 12)

            BeamView(fillFraction: store.beamFillFraction,
                     budgetMark: store.beamBudgetMark,
                     overrunRatio: store.overrunRatio,
                     status: store.status,
                     thickness: 30, showSupports: true, showCoins: true)
                .frame(height: 92)
                .padding(.bottom, 8)

            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("SPENT").font(Theme.caption(10)).foregroundColor(Theme.textInactive)
                    Text(store.money(store.totalSpent))
                        .font(Theme.monoBold(24)).foregroundColor(Theme.textPrimary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("OF \(store.money(store.totalBudget))".uppercased())
                        .font(Theme.caption(10)).foregroundColor(Theme.textInactive)
                    Text(Formatters.percent(store.percentConsumed))
                        .font(Theme.monoBold(20)).foregroundColor(store.status.color)
                }
            }
        }
    }

    // MARK: Quick actions

    private var actionButtons: some View {
        HStack(spacing: 10) {
            ActionButton(title: "Add Expense", systemImage: "plus") { onAddExpense() }
            Button(action: { switchTab(.sections) }) {
                actionIconLabel("rectangle.stack.fill")
            }.buttonStyle(PlainButtonStyle())
            Button(action: { switchTab(.forecast) }) {
                actionIconLabel("binoculars.fill")
            }.buttonStyle(PlainButtonStyle())
        }
    }

    private func actionIconLabel(_ icon: String) -> some View {
        Image(systemName: icon)
            .font(.system(size: 17, weight: .bold))
            .foregroundColor(Theme.onSecondary)
            .frame(width: 54, height: 52)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
    }

    // MARK: Forecast chip

    @ViewBuilder private var forecastChip: some View {
        if store.totalSpent > 0 {
            Button(action: { switchTab(.forecast) }) {
                HStack(spacing: 12) {
                    Image(systemName: store.isProjectedOver ? "exclamationmark.triangle.fill" : "checkmark.seal.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(store.isProjectedOver ? Theme.red : Theme.primary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.isProjectedOver ? "Forecast: over budget" : "Forecast: on track")
                            .font(Theme.heading(14)).foregroundColor(Theme.textPrimary)
                        Text(store.isProjectedOver
                             ? "Projected +\(store.money(store.projectedOverrun)) at current pace"
                             : "Projected \(store.money(store.projectedTotal)) total")
                            .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .bold))
                        .foregroundColor(Theme.textInactive)
                }
                .padding(14)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m)
                    .stroke(store.isProjectedOver ? Theme.red.opacity(0.5) : Theme.border, lineWidth: 1))
            }
            .buttonStyle(PlainButtonStyle())
        }
    }

    // MARK: Recent

    @ViewBuilder private var recentSection: some View {
        let recent = Array(store.expenses.prefix(4))
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionHeader(title: "Recent", systemImage: "clock.arrow.circlepath")
                Spacer()
                Button(action: { switchTab(.sections) }) {
                    Text("View all").font(Theme.caption(12)).foregroundColor(Theme.primary)
                }
            }
            if recent.isEmpty {
                EmptyStateView(systemImage: "tray", title: "No expenses yet",
                               message: "Tap + to log your first renovation cost and watch the beam load.")
            } else {
                ForEach(recent) { expense in
                    NavigationLink(destination: sectionDestination(for: expense)) {
                        ExpenseRow(expense: expense)
                    }.buttonStyle(PlainButtonStyle())
                }
            }
        }
        .padding(.top, 4)
    }

    @ViewBuilder private func sectionDestination(for expense: Expense) -> some View {
        if let section = store.section(expense.sectionID) {
            SectionDetailView(section: section)
        } else {
            BudgetBeamView(switchTab: switchTab, onAddExpense: onAddExpense)
        }
    }
}
