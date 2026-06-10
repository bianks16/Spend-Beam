//
//  SharedRows.swift
//  SpendBeam
//
//  Store-aware row views reused across the Beam, Sections, Section Detail,
//  History and Receipts screens.
//

import SwiftUI

// MARK: - Expense row

struct ExpenseRow: View {
    @EnvironmentObject var store: BudgetStore
    let expense: Expense
    var showSection: Bool = true

    private var section: EstimateSection? { store.section(expense.sectionID) }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill((section?.color ?? Theme.primary).opacity(0.18))
                    .frame(width: 42, height: 42)
                Image(systemName: section?.kind.icon ?? "dollarsign")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(section?.color ?? Theme.primary)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(expense.vendor.isEmpty ? (expense.note.isEmpty ? "Expense" : expense.note) : expense.vendor)
                    .font(Theme.heading(15))
                    .foregroundColor(Theme.textPrimary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    if showSection {
                        Text(store.sectionName(expense.sectionID))
                            .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                        Text("·").foregroundColor(Theme.textInactive)
                    }
                    Text(Formatters.shortDate(expense.date))
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    if expense.receiptPhotoName != nil {
                        Image(systemName: "paperclip").font(.system(size: 9)).foregroundColor(Theme.spending)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(store.money(expense.amount))
                    .font(Theme.mono(15)).foregroundColor(Theme.textPrimary)
                TagChip(text: expense.paymentStatus.displayName,
                        color: expense.paymentStatus.color,
                        systemImage: expense.paymentStatus.icon)
            }
        }
        .padding(12)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
    }
}

// MARK: - Section roll-up row (with mini-beam)

struct SectionRow: View {
    @EnvironmentObject var store: BudgetStore
    let rollup: SectionRollup

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(rollup.section.color.opacity(0.18))
                        .frame(width: 36, height: 36)
                    Image(systemName: rollup.section.kind.icon)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(rollup.section.color)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(rollup.section.name).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    Text("\(Int(rollup.percent))% of plan used")
                        .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                }
                Spacer()
                TagChip(text: rollup.status.label, color: rollup.status.color)
            }

            BeamView(fillFraction: rollup.beamFillFraction,
                     budgetMark: rollup.beamBudgetMark,
                     overrunRatio: rollup.beamOverrunRatio,
                     status: rollup.status,
                     thickness: 14, showSupports: false)
                .frame(height: 30)

            HStack {
                miniStat("Plan", store.money(rollup.planned), Theme.textSecondary)
                Spacer()
                miniStat("Actual", store.money(rollup.actual), Theme.textPrimary)
                Spacer()
                miniStat(rollup.remaining >= 0 ? "Left" : "Over",
                         store.money(abs(rollup.remaining)),
                         rollup.remaining >= 0 ? Theme.primary : Theme.red)
            }
        }
        .padding(14)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
    }

    private func miniStat(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased()).font(Theme.caption(9)).foregroundColor(Theme.textInactive)
            Text(value).font(Theme.mono(13)).foregroundColor(color)
        }
    }
}
