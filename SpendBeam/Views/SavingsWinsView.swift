//
//  SavingsWinsView.swift
//  SpendBeam
//
//  (10) The positive side of the ledger — sections finished under plan and the
//  total you've saved against the estimate.
//

import SwiftUI

struct SavingsWinsView: View {
    @EnvironmentObject var store: BudgetStore

    private var wins: [SectionRollup] { store.savingsWins() }

    var body: some View {
        ScreenScaffold(title: "Savings Wins", subtitle: "Where you beat the estimate", showBack: true) {

            CardView(tint: Theme.primary.opacity(0.4)) {
                HStack {
                    ZStack {
                        Circle().fill(Theme.primary.opacity(0.15)).frame(width: 56, height: 56)
                        Image(systemName: "leaf.fill").font(.system(size: 24)).foregroundColor(Theme.primary)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TOTAL SAVED").font(Theme.caption(10)).foregroundColor(Theme.textInactive)
                        Text(store.money(store.totalSaved))
                            .font(Theme.monoBold(28)).foregroundColor(Theme.primary)
                    }
                    Spacer()
                }
            }

            if wins.isEmpty {
                EmptyStateView(systemImage: "leaf",
                               title: "No wins yet",
                               message: "When a section's actual comes in under its plan, your savings show up here.")
            } else {
                ForEach(wins) { r in
                    CardView(padding: 14) {
                        HStack {
                            Image(systemName: r.section.kind.icon).foregroundColor(r.section.color)
                            Text(r.section.name).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                            Spacer()
                            Text("−" + store.money(r.planned - r.actual))
                                .font(Theme.mono(15)).foregroundColor(Theme.primary)
                        }
                        .padding(.bottom, 8)
                        ProgressBar(fraction: r.planned > 0 ? r.actual / r.planned : 0, tint: Theme.primary)
                        HStack {
                            Text("Plan \(store.money(r.planned))")
                                .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                            Spacer()
                            Text("Actual \(store.money(r.actual))")
                                .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        }
                        .padding(.top, 8)
                    }
                }
            }
        }
    }
}
