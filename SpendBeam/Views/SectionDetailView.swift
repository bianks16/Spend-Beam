//
//  SectionDetailView.swift
//  SpendBeam
//
//  (04) Everything in one section: its beam, plan/actual/remaining, overrun,
//  materials vs labor split, and the full expense list with edit / delete /
//  mark-paid actions.
//

import SwiftUI

private enum SectionSheet: Identifiable {
    case addExpense
    case editExpense(Expense)
    case editSection
    var id: String {
        switch self {
        case .addExpense: return "add"
        case .editExpense(let e): return "edit-\(e.id)"
        case .editSection: return "section"
        }
    }
}

struct SectionDetailView: View {
    @EnvironmentObject var store: BudgetStore
    let section: EstimateSection

    @State private var activeSheet: SectionSheet?

    // Always read the live roll-up so edits reflect immediately.
    private var rollup: SectionRollup {
        let live = store.section(section.id) ?? section
        return store.rollup(for: live)
    }
    private var split: (materials: Double, labor: Double) { store.costSplit(for: section.id) }
    private var items: [Expense] { store.expenses(for: section.id) }

    var body: some View {
        ScreenScaffold(title: rollup.section.name, subtitle: rollup.section.kind.displayName,
                       showBack: true, actionIcon: "slider.horizontal.3",
                       action: { activeSheet = .editSection }) {

            beamCard
            splitCard
            expensesSection

            ActionButton(title: "Add Expense to \(rollup.section.name)", systemImage: "plus") {
                activeSheet = .addExpense
            }
            .padding(.top, 4)
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .addExpense:
                AddExpenseView(preselectedSectionID: section.id).environmentObject(store)
            case .editExpense(let e):
                AddExpenseView(editing: e).environmentObject(store)
            case .editSection:
                SectionEditView(editing: rollup.section).environmentObject(store)
            }
        }
    }

    private var beamCard: some View {
        CardView {
            HStack {
                TagChip(text: rollup.status.label, color: rollup.status.color, systemImage: rollup.status.icon)
                Spacer()
                Text("\(Int(rollup.percent))% used").font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
            }
            .padding(.bottom, 12)

            BeamView(fillFraction: rollup.beamFillFraction,
                     budgetMark: rollup.beamBudgetMark,
                     overrunRatio: rollup.beamOverrunRatio,
                     status: rollup.status,
                     thickness: 24, showSupports: true, showCoins: true)
                .frame(height: 80)
                .padding(.bottom, 12)

            HStack {
                stat("Plan", store.money(rollup.planned), Theme.textSecondary)
                Spacer()
                stat("Actual", store.money(rollup.actual), Theme.textPrimary)
                Spacer()
                stat(rollup.remaining >= 0 ? "Remaining" : "Overrun",
                     store.money(abs(rollup.remaining)),
                     rollup.remaining >= 0 ? Theme.primary : Theme.red)
            }
        }
    }

    private var splitCard: some View {
        CardView {
            SectionHeader(title: "Materials vs Labor", systemImage: "chart.pie.fill")
                .padding(.bottom, 10)
            splitBar
            HStack(spacing: 16) {
                legend("Materials", split.materials, Theme.spending)
                legend("Labor", split.labor, Theme.primaryHi)
            }
            .padding(.top, 10)
        }
    }

    @ViewBuilder private var splitBar: some View {
        let total = max(split.materials + split.labor, 0.0001)
        GeometryReader { geo in
            HStack(spacing: 2) {
                Rectangle().fill(Theme.spending)
                    .frame(width: CGFloat(split.materials / total) * geo.size.width)
                Rectangle().fill(Theme.primaryHi)
                    .frame(width: CGFloat(split.labor / total) * geo.size.width)
            }
            .clipShape(Capsule())
        }
        .frame(height: 12)
    }

    private var expensesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Expenses", subtitle: "\(items.count) logged", systemImage: "list.bullet")
            if items.isEmpty {
                EmptyStateView(systemImage: "tray", title: "Nothing logged",
                               message: "Add the first expense for this section.")
            } else {
                ForEach(items) { e in
                    Button(action: { activeSheet = .editExpense(e) }) {
                        ExpenseRow(expense: e, showSection: false)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .contextMenu {
                        Button(action: { activeSheet = .editExpense(e) }) { Label("Edit", systemImage: "pencil") }
                        if e.paymentStatus != .paid {
                            Button(action: { store.markPaid(e) }) { Label("Mark Paid", systemImage: "checkmark.seal") }
                        }
                        Button(action: { store.deleteExpense(e) }) {
                            Label("Delete", systemImage: "trash")
                        }
                    }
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

    private func legend(_ label: String, _ value: Double, _ color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                Text(store.money(value)).font(Theme.mono(13)).foregroundColor(Theme.textPrimary)
            }
        }
    }
}
