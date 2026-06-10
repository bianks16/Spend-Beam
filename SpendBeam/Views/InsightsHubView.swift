//
//  InsightsHubView.swift
//  SpendBeam
//
//  Hub linking the analysis & utility screens (06–12): estimate vs actual,
//  payments, materials vs labor, receipts, savings, reports and history.
//

import SwiftUI

struct InsightsHubView: View {
    @EnvironmentObject var store: BudgetStore

    private var owedCount: Int { store.expenses.filter { $0.paymentStatus == .owed }.count }
    private var receiptCount: Int { store.expensesWithReceipts.count }

    var body: some View {
        ScreenScaffold(title: "Insights", subtitle: "Where the money really goes") {

            HStack(spacing: 10) {
                StatTile(value: store.money(store.totalSaved), label: "Saved vs plan",
                         systemImage: "leaf.fill", tint: Theme.primary)
                StatTile(value: store.money(store.totalOwed), label: "Still owed",
                         systemImage: "clock.fill", tint: owedCount > 0 ? Theme.amber : Theme.textSecondary)
            }

            VStack(spacing: 10) {
                NavRow(icon: "arrow.left.arrow.right", title: "Estimate vs Actual",
                       subtitle: "Where the budget drifted", tint: Theme.spending) {
                    EstimateVsActualView()
                }
                NavRow(icon: "creditcard.fill", title: "Payments",
                       subtitle: "Paid · owed · prepaid", tint: Theme.amber,
                       trailingText: owedCount > 0 ? "\(owedCount) owed" : nil) {
                    PaymentsView()
                }
                NavRow(icon: "chart.pie.fill", title: "Materials vs Labor",
                       subtitle: "Cost breakdown", tint: Theme.primaryHi) {
                    MaterialsVsLaborView()
                }
                NavRow(icon: "photo.on.rectangle.angled", title: "Receipts",
                       subtitle: "Photo gallery", tint: Theme.spending,
                       trailingText: receiptCount > 0 ? "\(receiptCount)" : nil) {
                    ReceiptsView()
                }
                NavRow(icon: "leaf.fill", title: "Savings Wins",
                       subtitle: "Where you beat the estimate", tint: Theme.primary) {
                    SavingsWinsView()
                }
                NavRow(icon: "doc.text.fill", title: "Reports",
                       subtitle: "Burn-down · export PDF / CSV", tint: Theme.textSecondary) {
                    ReportsView()
                }
                NavRow(icon: "clock.arrow.circlepath", title: "History",
                       subtitle: "Added · paid · overrun", tint: Theme.spending) {
                    HistoryView()
                }
            }
        }
    }
}
