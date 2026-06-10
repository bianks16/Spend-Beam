//
//  PaymentsView.swift
//  SpendBeam
//
//  (07) Paid / on-credit / prepaid totals, who you still owe (by vendor), and a
//  list of outstanding items you can mark paid.
//

import SwiftUI

struct PaymentsView: View {
    @EnvironmentObject var store: BudgetStore

    private var owedItems: [Expense] { store.expenses.filter { $0.paymentStatus == .owed } }
    private var prepaidItems: [Expense] { store.expenses.filter { $0.paymentStatus == .prepaid } }
    private var vendors: [(vendor: String, amount: Double)] { store.owedByVendor() }

    var body: some View {
        ScreenScaffold(title: "Payments", subtitle: "Paid, owed & prepaid", showBack: true) {

            HStack(spacing: 10) {
                StatTile(value: store.money(store.totalPaid), label: "Paid",
                         systemImage: "checkmark.seal.fill", tint: Theme.primary)
                StatTile(value: store.money(store.totalOwed), label: "Owed",
                         systemImage: "clock.fill", tint: Theme.amber)
                StatTile(value: store.money(store.totalPrepaid), label: "Prepaid",
                         systemImage: "arrow.up.circle.fill", tint: Theme.spending)
            }

            if !vendors.isEmpty {
                CardView {
                    SectionHeader(title: "Who you owe", systemImage: "person.crop.circle.badge.exclamationmark")
                        .padding(.bottom, 8)
                    ForEach(Array(vendors.enumerated()), id: \.offset) { _, v in
                        HStack {
                            Text(v.vendor).font(Theme.body(14)).foregroundColor(Theme.textPrimary)
                            Spacer()
                            Text(store.money(v.amount)).font(Theme.mono(14)).foregroundColor(Theme.amber)
                        }
                        .padding(.vertical, 6)
                        Divider().background(Theme.border)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Outstanding", subtitle: "\(owedItems.count) on credit",
                              systemImage: "clock.fill")
                if owedItems.isEmpty {
                    EmptyStateView(systemImage: "checkmark.circle",
                                   title: "All settled",
                                   message: "You have no outstanding credit payments.")
                } else {
                    ForEach(owedItems) { e in
                        VStack(spacing: 8) {
                            ExpenseRow(expense: e)
                            HStack {
                                Spacer()
                                Button(action: {
                                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { store.markPaid(e) }
                                }) {
                                    HStack(spacing: 5) {
                                        Image(systemName: "checkmark.circle.fill")
                                        Text("Mark Paid").font(Theme.caption(12))
                                    }
                                    .foregroundColor(Theme.primary)
                                    .padding(.horizontal, 12).padding(.vertical, 6)
                                    .background(Capsule().fill(Theme.primary.opacity(0.15)))
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                }
            }

            if !prepaidItems.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: "Prepayments", subtitle: "\(prepaidItems.count) advance payments",
                                  systemImage: "arrow.up.circle.fill")
                    ForEach(prepaidItems) { e in ExpenseRow(expense: e) }
                }
            }
        }
    }
}
