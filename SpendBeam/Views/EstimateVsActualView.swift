//
//  EstimateVsActualView.swift
//  SpendBeam
//
//  (06) Variance table — planned vs actual per section, sorted by where the
//  budget drifted most, with a diverging deviation bar.
//

import SwiftUI

struct EstimateVsActualView: View {
    @EnvironmentObject var store: BudgetStore

    private var rows: [SectionRollup] {
        store.rollups.sorted { $0.variance > $1.variance }
    }
    private var scale: Double {
        rows.map { abs($0.variance) }.max() ?? 1
    }

    var body: some View {
        ScreenScaffold(title: "Estimate vs Actual", subtitle: "Where it drifted", showBack: true) {

            CardView {
                HStack {
                    summary("Planned", store.money(store.totalPlanned), Theme.textSecondary)
                    Spacer()
                    summary("Actual", store.money(store.totalSpent), Theme.textPrimary)
                    Spacer()
                    let v = store.totalSpent - store.totalPlanned
                    summary(v >= 0 ? "Over" : "Under", store.money(abs(v)), v > 0 ? Theme.red : Theme.primary)
                }
            }

            if rows.allSatisfy({ $0.actual == 0 }) {
                EmptyStateView(systemImage: "arrow.left.arrow.right",
                               title: "No actuals yet",
                               message: "Log expenses to compare them against your estimate.")
            } else {
                ForEach(rows) { r in
                    CardView(padding: 14) {
                        HStack {
                            Image(systemName: r.section.kind.icon).foregroundColor(r.section.color)
                            Text(r.section.name).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                            Spacer()
                            Text((r.variance >= 0 ? "+" : "") + store.money(r.variance))
                                .font(Theme.mono(14))
                                .foregroundColor(r.variance > 0 ? Theme.red : (r.variance < 0 ? Theme.primary : Theme.textSecondary))
                        }
                        .padding(.bottom, 10)

                        DeviationBar(variance: r.variance, scale: scale)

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

    private func summary(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased()).font(Theme.caption(9)).foregroundColor(Theme.textInactive)
            Text(value).font(Theme.mono(15)).foregroundColor(color)
        }
    }
}
