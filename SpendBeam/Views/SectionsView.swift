//
//  SectionsView.swift
//  SpendBeam
//
//  (02) Estimate sections: plan / actual / remaining and % consumed per stage,
//  each with its own mini budget-beam. Add and edit sections here.
//

import SwiftUI

struct SectionsView: View {
    @EnvironmentObject var store: BudgetStore
    var onAddExpense: () -> Void

    @State private var showAddSection = false

    private var unallocated: Double { store.totalBudget - store.totalPlanned }

    var body: some View {
        ScreenScaffold(title: "Sections", subtitle: "Plan vs actual by stage",
                       actionIcon: "plus", action: { showAddSection = true }) {

            allocationCard

            if store.sections.isEmpty {
                EmptyStateView(systemImage: "rectangle.stack",
                               title: "No sections yet",
                               message: "Add demolition, rough work, materials and more to split your budget.")
            } else {
                ForEach(store.rollups) { rollup in
                    NavigationLink(destination: SectionDetailView(section: rollup.section)) {
                        SectionRow(rollup: rollup)
                    }.buttonStyle(PlainButtonStyle())
                }
            }

            ActionButton(title: "Log Expense", systemImage: "plus.circle.fill", kind: .secondary) {
                onAddExpense()
            }
            .padding(.top, 4)
        }
        .sheet(isPresented: $showAddSection) {
            SectionEditView()
                .environmentObject(store)
        }
    }

    private var allocationCard: some View {
        CardView {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("ALLOCATED").font(Theme.caption(10)).foregroundColor(Theme.textInactive)
                    Text(store.money(store.totalPlanned))
                        .font(Theme.monoBold(22)).foregroundColor(Theme.textPrimary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 3) {
                    Text(unallocated >= 0 ? "UNALLOCATED" : "OVER-ALLOCATED")
                        .font(Theme.caption(10)).foregroundColor(Theme.textInactive)
                    Text(store.money(abs(unallocated)))
                        .font(Theme.mono(18))
                        .foregroundColor(unallocated >= 0 ? Theme.spending : Theme.amber)
                }
            }
            ProgressBar(fraction: store.totalBudget > 0 ? store.totalPlanned / store.totalBudget : 0,
                        tint: Theme.spending)
                .padding(.top, 12)
            Text("of \(store.money(store.totalBudget)) total budget")
                .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                .padding(.top, 6)
        }
    }
}

// MARK: - Add / edit a section

struct SectionEditView: View {
    @EnvironmentObject var store: BudgetStore
    @Environment(\.presentationMode) private var presentation

    var editing: EstimateSection? = nil

    @State private var name: String = ""
    @State private var kind: SectionKind = .demolition
    @State private var planned: Double = 0

    private var isValid: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        SheetScaffold(title: editing == nil ? "New Section" : "Edit Section",
                      saveEnabled: isValid,
                      onCancel: { presentation.wrappedValue.dismiss() },
                      onSave: save) {

            Text("STAGE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(SectionKind.allCases) { k in
                    Button(action: { selectKind(k) }) {
                        VStack(spacing: 6) {
                            Image(systemName: k.icon).font(.system(size: 18, weight: .semibold))
                            Text(k.displayName).font(Theme.caption(10)).lineLimit(1)
                        }
                        .foregroundColor(kind == k ? Theme.onPrimary : Color(hex: k.defaultColorHex))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(kind == k ? Color(hex: k.defaultColorHex) : Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s)
                            .stroke(kind == k ? .clear : Theme.border, lineWidth: 1))
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }

            LabeledField(label: "Name", text: $name, placeholder: "Section name")
            LabeledNumberField(label: "Planned amount", value: $planned, suffix: store.symbol)

            if editing != nil {
                ActionButton(title: "Delete Section", systemImage: "trash", kind: .danger) {
                    if let e = editing { store.deleteSection(e) }
                    presentation.wrappedValue.dismiss()
                }
                .padding(.top, 8)
            }
        }
        .onAppear(perform: load)
    }

    private func selectKind(_ k: SectionKind) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            kind = k
            if name.isEmpty || SectionKind.allCases.map({ $0.displayName }).contains(name) {
                name = k.displayName
            }
        }
    }

    private func load() {
        guard let e = editing else { name = kind.displayName; return }
        name = e.name; kind = e.kind; planned = e.plannedAmount
    }

    private func save() {
        if var e = editing {
            e.name = name; e.kind = kind; e.plannedAmount = planned; e.colorHex = kind.defaultColorHex
            store.updateSection(e)
        } else {
            store.addSection(EstimateSection(name: name, kind: kind, plannedAmount: planned,
                                             colorHex: kind.defaultColorHex, order: 0))
        }
        presentation.wrappedValue.dismiss()
    }
}
