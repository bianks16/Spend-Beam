//
//  ReceiptsView.swift
//  SpendBeam
//
//  (09) Gallery of receipt photos, each linked to its expense. Tap to open the
//  expense for review or editing.
//

import SwiftUI

struct ReceiptsView: View {
    @EnvironmentObject var store: BudgetStore
    @State private var editingExpense: Expense?

    private var receipts: [Expense] { store.expensesWithReceipts }
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScreenScaffold(title: "Receipts", subtitle: "\(receipts.count) attached", showBack: true) {
            if receipts.isEmpty {
                EmptyStateView(systemImage: "photo.on.rectangle",
                               title: "No receipts",
                               message: "Attach a photo when logging an expense and it will appear here.")
            } else {
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(receipts) { e in
                        Button(action: { editingExpense = e }) {
                            thumbnail(e)
                        }.buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
        .sheet(item: $editingExpense) { e in
            AddExpenseView(editing: e).environmentObject(store)
        }
    }

    private func thumbnail(_ e: Expense) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                if let img = store.photos.loadImage(named: e.receiptPhotoName) {
                    Image(uiImage: img)
                        .resizable().scaledToFill()
                        .frame(height: 130)
                        .clipped()
                } else {
                    Rectangle().fill(Theme.bgSoft).frame(height: 130)
                        .overlay(Image(systemName: "photo").foregroundColor(Theme.textInactive))
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(store.money(e.amount)).font(Theme.mono(14)).foregroundColor(Theme.textPrimary)
                Text(store.sectionName(e.sectionID)).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
                    .lineLimit(1)
                Text(Formatters.shortDate(e.date)).font(Theme.caption(10)).foregroundColor(Theme.textInactive)
            }
            .padding(10)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
    }
}
