//
//  RootTabView.swift
//  SpendBeam
//
//  Main app shell: five tabs over a custom blurred tab bar, plus the global
//  Add Expense sheet reachable from the Beam and Sections screens.
//

import SwiftUI

struct RootTabView: View {
    @EnvironmentObject var store: BudgetStore
    @EnvironmentObject var notifications: NotificationManager

    @State private var tab: AppTab = .beam
    @State private var showAddExpense = false

    private var owedCount: Int {
        store.expenses.filter { $0.paymentStatus == .owed }.count
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.bg.ignoresSafeArea()

            Group {
                switch tab {
                case .beam:
                    nav { BudgetBeamView(switchTab: { tab = $0 }, onAddExpense: { showAddExpense = true }) }
                case .sections:
                    nav { SectionsView(onAddExpense: { showAddExpense = true }) }
                case .forecast:
                    nav { ForecastView() }
                case .insights:
                    nav { InsightsHubView() }
                case .settings:
                    nav { SettingsView() }
                }
            }

            CustomTabBar(selection: $tab, owedBadge: owedCount)
        }
        .sheet(isPresented: $showAddExpense) {
            AddExpenseView(preselectedSectionID: nil)
                .environmentObject(store)
                .environmentObject(notifications)
        }
    }

    private func nav<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        NavigationView { content() }
            .navigationViewStyle(StackNavigationViewStyle())
    }
}
