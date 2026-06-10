//
//  MaterialsVsLaborView.swift
//  SpendBeam
//
//  (08) Materials vs labor breakdown — a donut for the whole project plus a
//  per-section split.
//

import SwiftUI

struct MaterialsVsLaborView: View {
    @EnvironmentObject var store: BudgetStore

    private var materials: Double { store.materialsTotal }
    private var labor: Double { store.laborTotal }
    private var total: Double { materials + labor }

    var body: some View {
        ScreenScaffold(title: "Materials vs Labor", subtitle: "Cost composition", showBack: true) {

            if total <= 0 {
                EmptyStateView(systemImage: "chart.pie",
                               title: "No costs yet",
                               message: "Log expenses tagged as materials or labor to see the split.")
            } else {
                CardView {
                    HStack(spacing: 18) {
                        DonutChart(segments: [
                            DonutChart.Segment(value: materials, color: Theme.spending, label: "Materials"),
                            DonutChart.Segment(value: labor, color: Theme.primaryHi, label: "Labor")
                        ], centerTitle: store.compactMoney(total), centerSubtitle: "total")
                        .frame(width: 130, height: 130)

                        VStack(alignment: .leading, spacing: 14) {
                            legend("Materials", materials, Theme.spending)
                            legend("Labor", labor, Theme.primaryHi)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "By section", systemImage: "rectangle.stack")
                    ForEach(store.rollups.filter { $0.actual > 0 }) { r in
                        let split = store.costSplit(for: r.section.id)
                        let secTotal = max(split.materials + split.labor, 0.0001)
                        CardView(padding: 14) {
                            HStack {
                                Image(systemName: r.section.kind.icon).foregroundColor(r.section.color)
                                Text(r.section.name).font(Theme.heading(14)).foregroundColor(Theme.textPrimary)
                                Spacer()
                                Text(store.money(split.materials + split.labor))
                                    .font(Theme.mono(13)).foregroundColor(Theme.textPrimary)
                            }
                            .padding(.bottom, 10)

                            GeometryReader { geo in
                                HStack(spacing: 2) {
                                    Rectangle().fill(Theme.spending)
                                        .frame(width: CGFloat(split.materials / secTotal) * geo.size.width)
                                    Rectangle().fill(Theme.primaryHi)
                                        .frame(width: CGFloat(split.labor / secTotal) * geo.size.width)
                                }
                                .clipShape(Capsule())
                            }
                            .frame(height: 10)

                            HStack {
                                Text("M \(store.money(split.materials))")
                                    .font(Theme.caption(10)).foregroundColor(Theme.spending)
                                Spacer()
                                Text("L \(store.money(split.labor))")
                                    .font(Theme.caption(10)).foregroundColor(Theme.primaryHi)
                            }
                            .padding(.top, 6)
                        }
                    }
                }
            }
        }
    }

    private func legend(_ label: String, _ value: Double, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 12, height: 12)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                Text(store.money(value)).font(Theme.mono(15)).foregroundColor(Theme.textPrimary)
                Text(total > 0 ? Formatters.percent(value / total * 100) : "0%")
                    .font(Theme.caption(10)).foregroundColor(color)
            }
        }
    }
}
