//
//  ContentView.swift
//  SpendBeam
//
//  RootView — the Splash → Onboarding (first launch only) → Main state machine.
//  No auth, no welcome gate: returning users go straight to the main app.
//

import SwiftUI

enum AppPhase { case splash, onboarding, main }

struct RootView: View {
    @EnvironmentObject var store: BudgetStore
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false
    @State private var phase: AppPhase = .splash

    var body: some View {
        ZStack {
            switch phase {
            case .splash:
                SplashView {
                    withAnimation(.easeInOut(duration: 0.5)) {
                        phase = hasCompletedOnboarding ? .main : .onboarding
                    }
                }
                .transition(.opacity)

            case .onboarding:
                OnboardingView {
                    hasCompletedOnboarding = true
                    withAnimation(.easeInOut(duration: 0.5)) { phase = .main }
                }
                .transition(.opacity)

            case .main:
                RootTabView()
                    .transition(.opacity)
            }
        }
    }
}
