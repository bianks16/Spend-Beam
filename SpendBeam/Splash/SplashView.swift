//
//  SplashView.swift
//  SpendBeam
//
//  Thematic launch animation: a budget beam flexes under dropping coins, then
//  springs back to balance, while the title and caption make a spring entrance.
//  Three simultaneously-animated layers (gradient shift, beam+coins loop, logo
//  entrance), a single coordinator timer, and a clean onDisappear teardown so no
//  looping animation leaks into the app.
//

import SwiftUI

struct SplashView: View {
    let onFinish: () -> Void

    // Loop teardown guard
    @State private var isVisible = true

    // Looping layers
    @State private var bgShift = false
    @State private var loadCycle = false     // drives both coin drop and beam bend
    @State private var shimmer = false

    // Staged reveals
    @State private var showBeam = false
    @State private var showLogo = false
    @State private var exiting = false

    // Coordinator timer
    @State private var timer: Timer?
    @State private var elapsed: Double = 0

    private let maxBend: CGFloat = 16
    private let beamWidth: CGFloat = 260
    private let beamThickness: CGFloat = 18

    var body: some View {
        ZStack {
            background
            shimmerLayer
            beamLayer
            logoLayer
        }
        .onAppear { start() }
        .onDisappear { teardown() }
    }

    // MARK: Layer 1 — background gradient shift

    private var background: some View {
        LinearGradient(colors: [Color(hex: 0x0E1714), Color(hex: 0x08110E), Color(hex: 0x12211B)],
                       startPoint: bgShift ? .topLeading : .bottomTrailing,
                       endPoint: bgShift ? .bottomTrailing : .topLeading)
            .ignoresSafeArea()
            .overlay(
                RadialGradient(colors: [Theme.greenGlow.opacity(0.5), .clear],
                               center: .center, startRadius: 10, endRadius: 320)
                    .ignoresSafeArea()
                    .opacity(showBeam ? 1 : 0)
            )
    }

    // MARK: Layer 2 — shimmer sweep

    private var shimmerLayer: some View {
        LinearGradient(colors: [.clear, Theme.primaryHi.opacity(0.10), .clear],
                       startPoint: .leading, endPoint: .trailing)
            .frame(width: 260)
            .rotationEffect(.degrees(18))
            .offset(x: shimmer ? 280 : -280)
            .ignoresSafeArea()
            .opacity(showBeam ? 1 : 0)
            .blendMode(.screen)
    }

    // MARK: Layer 2b — beam + dropping coins

    private var beamLayer: some View {
        let bend: CGFloat = loadCycle ? maxBend : 2
        return ZStack {
            // Coins dropping onto the beam
            ForEach(0..<3, id: \.self) { i in
                let spread: CGFloat = CGFloat(i - 1) * 46
                CoinView(size: 26)
                    .offset(x: spread,
                            y: (loadCycle ? -beamThickness / 2 - 10 : -110) + bend * 0.6)
                    .opacity(showBeam ? 1 : 0)
            }

            // The beam itself
            BeamPlankShape(deflection: bend, thickness: beamThickness)
                .fill(Theme.beamGradient)
                .frame(width: beamWidth, height: beamThickness + maxBend * 2 + 8)
                .glow(Theme.greenGlow, radius: 18)
                .overlay(
                    BeamPlankShape(deflection: bend, thickness: beamThickness)
                        .stroke(Theme.primaryHi.opacity(0.5), lineWidth: 1)
                        .frame(width: beamWidth, height: beamThickness + maxBend * 2 + 8)
                )
                .scaleEffect(showBeam ? 1 : 0.7)
                .opacity(showBeam ? 1 : 0)

            // Supports
            HStack(spacing: beamWidth - 16) {
                Triangle().fill(Theme.border).frame(width: 16, height: 14)
                Triangle().fill(Theme.border).frame(width: 16, height: 14)
            }
            .offset(y: beamThickness / 2 + 18)
            .opacity(showBeam ? 1 : 0)
        }
        .offset(y: -36)
    }

    // MARK: Layer 3 — logo + title + caption

    private var logoLayer: some View {
        VStack(spacing: 14) {
            Spacer()
            VStack(spacing: 10) {
                Text("SPEND BEAM")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundColor(Theme.textPrimary)
                Text("Keep the budget from bending.")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(Theme.textSecondary)
            }
            .scaleEffect(showLogo ? (exiting ? 1.5 : 1) : 0.5)
            .opacity(showLogo ? (exiting ? 0 : 1) : 0)
            .padding(.bottom, 90)
        }
    }

    // MARK: - Coordinator

    private func start() {
        isVisible = true

        withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) {
            bgShift = true
        }
        withAnimation(.linear(duration: 2.2).repeatForever(autoreverses: false)) {
            shimmer = true
        }

        elapsed = 0
        let t = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { _ in
            elapsed += 0.05
            tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard isVisible else { return }

        if elapsed >= 0.1 && !showBeam {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { showBeam = true }
            // Begin the coin-drop / beam-bend loop
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                loadCycle = true
            }
        }
        if elapsed >= 1.4 && !showLogo {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { showLogo = true }
        }
        if elapsed >= 2.2 && !exiting {
            withAnimation(.easeIn(duration: 0.5)) { exiting = true }
        }
        if elapsed >= 2.75 {
            timer?.invalidate(); timer = nil
            onFinish()
        }
    }

    private func teardown() {
        isVisible = false
        timer?.invalidate(); timer = nil
        // Reset every looping/staged flag so nothing animates after dismissal.
        bgShift = false
        shimmer = false
        loadCycle = false
        showBeam = false
        showLogo = false
        exiting = false
        elapsed = 0
    }
}
