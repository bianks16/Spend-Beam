//
//  ForecastView.swift
//  SpendBeam
//
//  (05) Projects the final spend at the current burn rate, the date the budget
//  runs out, and an overrun-risk score — with a ghost-projection beam.
//

import SwiftUI

struct ForecastView: View {
    @EnvironmentObject var store: BudgetStore

    private var capacity: Double { max(store.projectedTotal, store.totalBudget, 1) }
    private var projectedFill: Double { min(store.projectedTotal / capacity, 1) }
    private var projectedMark: Double { min(store.totalBudget / capacity, 1) }
    private var projectedStatus: BudgetStatus { store.isProjectedOver ? .overrun : .norm }

    var body: some View {
        ScreenScaffold(title: "Forecast", subtitle: "Where this pace lands you") {
            if store.totalSpent <= 0 {
                EmptyStateView(systemImage: "binoculars",
                               title: "No forecast yet",
                               message: "Log a few expenses and Spend Beam will project your final total and overrun risk.")
            } else {
                riskCard
                projectionCard
                statsGrid
                perSectionForecast
            }
        }
    }

    private var riskCard: some View {
        CardView {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("OVERRUN RISK").font(Theme.caption(10)).foregroundColor(Theme.textInactive)
                    Text(store.riskLabel).font(Theme.title(24)).foregroundColor(store.riskColor)
                }
                Spacer()
                Text(Formatters.percent(store.overrunRisk * 100))
                    .font(Theme.monoBold(28)).foregroundColor(store.riskColor)
            }
            .padding(.bottom, 12)

            ZStack(alignment: .leading) {
                Capsule().fill(Theme.bgDeep).frame(height: 12)
                GeometryReader { geo in
                    Capsule()
                        .fill(LinearGradient(colors: [Theme.primary, Theme.amber, Theme.red],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(10, CGFloat(store.overrunRisk) * geo.size.width), height: 12)
                }
                .frame(height: 12)
            }

            Text(store.isProjectedOver
                 ? "At today's pace you're trending \(store.money(store.projectedOverrun)) over budget."
                 : "At today's pace you should finish within budget.")
                .font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                .padding(.top, 10)
        }
    }

    private var projectionCard: some View {
        CardView {
            SectionHeader(title: "Projected total", systemImage: "chart.bar.fill")
                .padding(.bottom, 10)

            BeamView(fillFraction: projectedFill, budgetMark: projectedMark,
                     overrunRatio: store.isProjectedOver ? min(store.projectedOverrun / max(store.contingencyBuffer, store.totalBudget * 0.2), 1.4) : 0,
                     status: projectedStatus, thickness: 26, showSupports: true)
                .frame(height: 84)
                .padding(.bottom, 12)

            HStack {
                stat("Projected", store.money(store.projectedTotal), projectedStatus.color)
                Spacer()
                stat("Budget", store.money(store.totalBudget), Theme.textSecondary)
                Spacer()
                stat(store.isProjectedOver ? "Over by" : "Under by",
                     store.money(abs(store.projectedOverrun)),
                     store.isProjectedOver ? Theme.red : Theme.primary)
            }
        }
    }

    private var statsGrid: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                StatTile(value: store.money(store.burnRate), label: "Per day burn",
                         systemImage: "flame.fill", tint: Theme.amber)
                StatTile(value: "\(store.daysElapsed)d", label: "Elapsed",
                         systemImage: "calendar", tint: Theme.spending, mono: false)
            }
            HStack(spacing: 10) {
                StatTile(value: exhaustionText, label: "Budget runs out",
                         systemImage: "hourglass", tint: store.isProjectedOver ? Theme.red : Theme.primary, mono: false)
                StatTile(value: "\(store.project.expectedDurationDays)d", label: "Planned length",
                         systemImage: "ruler", tint: Theme.textSecondary, mono: false)
            }
        }
    }

    private var exhaustionText: String {
        guard let d = store.exhaustionDate else { return "—" }
        return Formatters.shortDate(d)
    }

    private var perSectionForecast: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "By section", subtitle: "Projected at each section's pace",
                          systemImage: "rectangle.stack")
            ForEach(store.rollups.filter { $0.actual > 0 }) { r in
                let projected = store.projectedActual(for: r.section)
                let over = projected > r.planned && r.planned > 0
                CardView(padding: 12) {
                    HStack {
                        Image(systemName: r.section.kind.icon).foregroundColor(r.section.color)
                        Text(r.section.name).font(Theme.heading(14)).foregroundColor(Theme.textPrimary)
                        Spacer()
                        Text(store.money(projected))
                            .font(Theme.mono(14)).foregroundColor(over ? Theme.red : Theme.primary)
                    }
                    HStack {
                        Text("Plan \(store.money(r.planned))")
                            .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        Spacer()
                        Text(over ? "Trending over" : "On track")
                            .font(Theme.caption(11)).foregroundColor(over ? Theme.red : Theme.primary)
                    }
                    .padding(.top, 4)
                }
            }
        }
    }

    private func stat(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased()).font(Theme.caption(9)).foregroundColor(Theme.textInactive)
            Text(value).font(Theme.mono(15)).foregroundColor(color)
        }
    }
}
