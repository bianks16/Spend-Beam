//
//  OnboardingView.swift
//  SpendBeam
//
//  Four interactive setup pages, each with a unique gesture:
//   O1 Total Budget  — TAP coin presets to load (grow) the beam
//   O2 Sections      — DRAG section tiles down onto the beam to add them
//   O3 Contingency   — SCROLL-driven parallax page hosting the reserve slider
//   O4 Currency      — horizontal SWIPE carousel to pick the currency
//
//  Custom GeometryReader pager (no inter-page swipe) so each page owns its
//  gesture cleanly. Writes results into BudgetStore and sets hasCompletedOnboarding.
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var store: BudgetStore
    let onComplete: () -> Void

    @State private var page = 0
    private let pageCount = 4

    // Collected configuration
    @State private var budget: Double = 20_000
    @State private var selectedKinds: [SectionKind] = [.demolition, .roughWork, .materials, .finishing]
    @State private var contingency: Double = 12
    @State private var currencyIndex = 0

    private var primaryTitle: String {
        switch page {
        case 0: return "Set Budget"
        case 1: return "Add Sections"
        case 2: return "Set Buffer"
        default: return "Start Tracking"
        }
    }

    var body: some View {
        ZStack {
            Theme.bgGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                pager
                controls
            }
        }
    }

    // MARK: Top bar (Skip always visible)

    private var topBar: some View {
        HStack {
            Text("Setup")
                .font(Theme.heading(16))
                .foregroundColor(Theme.textSecondary)
            Spacer()
            Button("Skip") { finish() }
                .font(Theme.body(15))
                .foregroundColor(Theme.textSecondary)
        }
        .padding(.horizontal, Theme.Space.m)
        .padding(.top, Theme.Space.m)
    }

    // MARK: Custom pager

    private var pager: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                BudgetPage(budget: $budget).frame(width: geo.size.width)
                SectionsPage(selected: $selectedKinds).frame(width: geo.size.width)
                ContingencyPage(contingency: $contingency, budget: budget,
                                symbol: currentCurrency.symbol).frame(width: geo.size.width)
                CurrencyPage(index: $currencyIndex).frame(width: geo.size.width)
            }
            .offset(x: -CGFloat(page) * geo.size.width)
            .animation(.spring(response: 0.5, dampingFraction: 0.85), value: page)
        }
    }

    // MARK: Dots + primary/back controls

    private var controls: some View {
        VStack(spacing: 14) {
            HStack(spacing: 8) {
                ForEach(0..<pageCount, id: \.self) { i in
                    Capsule()
                        .fill(i == page ? Theme.primary : Theme.border)
                        .frame(width: i == page ? 22 : 8, height: 8)
                        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: page)
                        .onTapGesture { withAnimation { page = i } }
                }
            }

            HStack(spacing: 12) {
                if page > 0 {
                    Button(action: { withAnimation { page -= 1 } }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Theme.onSecondary)
                            .frame(width: 52, height: 52)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
                    }
                }
                ActionButton(title: primaryTitle,
                             systemImage: page == pageCount - 1 ? "checkmark.circle.fill" : "arrow.right") {
                    advance()
                }
            }
        }
        .padding(.horizontal, Theme.Space.m)
        .padding(.bottom, Theme.Space.l)
        .padding(.top, Theme.Space.s)
    }

    // MARK: Navigation / completion

    private var currentCurrency: CurrencyOption { CurrencyCatalog.all[currencyIndex] }

    private func advance() {
        if page < pageCount - 1 {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { page += 1 }
        } else {
            finish()
        }
    }

    private func finish() {
        store.applyOnboarding(totalBudget: budget,
                              contingencyPercent: contingency,
                              currency: currentCurrency,
                              sectionKinds: selectedKinds,
                              projectName: "My Renovation")
        onComplete()
    }
}

// MARK: - O1 Budget (tap to load the beam)

private struct BudgetPage: View {
    @Binding var budget: Double
    @State private var coinPing = false
    @State private var lastAdded: Double = 0

    private let presets: [Double] = [1_000, 5_000, 10_000, 25_000]
    private var fill: Double { min(budget / 100_000, 1) }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                header("Total Budget", "Tap to load the beam — this sets how much weight it can carry.",
                       icon: "dollarsign.circle.fill")

                // Beam preview
                ZStack(alignment: .top) {
                    BeamView(fillFraction: fill, budgetMark: 1, overrunRatio: 0,
                             status: .norm, thickness: 24, showSupports: true, showCoins: true)
                        .frame(height: 80)
                    if coinPing {
                        CoinView(size: 28)
                            .offset(y: -30)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(height: 96)

                Text(money(budget))
                    .font(Theme.monoBold(34))
                    .foregroundColor(Theme.textPrimary)
                    .frame(maxWidth: .infinity)

                // Tap presets
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(presets, id: \.self) { amount in
                        Button(action: { add(amount) }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("\(symbolOnly())\(Int(amount))")
                                    .font(Theme.mono(15))
                            }
                            .foregroundColor(Theme.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.primary.opacity(0.3), lineWidth: 1))
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }

                HStack(spacing: 10) {
                    Button(action: { withAnimation { budget = 0 } }) {
                        Text("Reset").font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(Theme.card).clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s))
                    }.buttonStyle(PlainButtonStyle())
                    LabeledNumberField(label: "Custom amount", value: $budget, suffix: symbolOnly())
                }
            }
            .padding(.horizontal, Theme.Space.m)
            .padding(.top, Theme.Space.m)
        }
    }

    private func add(_ amount: Double) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            budget += amount
            coinPing = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            withAnimation { coinPing = false }
        }
    }
    private func money(_ v: Double) -> String { Formatters.currency(v, code: "USD", symbol: "$") }
    private func symbolOnly() -> String { "$" }
}

// MARK: - O2 Sections (drag tiles onto the beam)

private struct SectionsPage: View {
    @Binding var selected: [SectionKind]
    private let kinds = SectionKind.allCases.filter { $0 != .custom }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                header("Sections", "Drag a tile down onto the beam to load that part of the estimate.",
                       icon: "square.stack.3d.up.fill")

                // The beam (drop target) with selected segments
                beam

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(kinds) { kind in
                        DraggableTile(kind: kind, isSelected: selected.contains(kind)) {
                            toggle(kind)
                        }
                    }
                }
            }
            .padding(.horizontal, Theme.Space.m)
            .padding(.top, Theme.Space.m)
        }
    }

    private var beam: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let w = geo.size.width
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Theme.bgDeep)
                        .frame(height: 26)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.border, lineWidth: 1))
                    HStack(spacing: 3) {
                        ForEach(selected) { kind in
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color(hex: kind.defaultColorHex))
                                .frame(width: max(0, (w - 6) / CGFloat(max(selected.count, 1))) - 3, height: 22)
                                .overlay(Image(systemName: kind.icon).font(.system(size: 10, weight: .bold)).foregroundColor(Theme.onPrimary))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: selected.count)

                    if selected.isEmpty {
                        Text("Drop sections here")
                            .font(Theme.caption(12)).foregroundColor(Theme.textInactive)
                    }
                }
            }
            .frame(height: 30)
            HStack(spacing: 14) {
                Triangle().fill(Theme.border).frame(width: 14, height: 12)
                Spacer()
                Triangle().fill(Theme.border).frame(width: 14, height: 12)
            }
            .padding(.horizontal, 10)
        }
    }

    private func toggle(_ kind: SectionKind) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
            if let i = selected.firstIndex(of: kind) { selected.remove(at: i) }
            else { selected.append(kind) }
        }
    }
}

private struct DraggableTile: View {
    let kind: SectionKind
    let isSelected: Bool
    let onToggle: () -> Void

    @State private var offset: CGSize = .zero
    @State private var dragging = false

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: kind.icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(isSelected ? Theme.onPrimary : Color(hex: kind.defaultColorHex))
            Text(kind.displayName)
                .font(Theme.caption(13))
                .foregroundColor(isSelected ? Theme.onPrimary : Theme.textPrimary)
            HStack(spacing: 4) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "arrow.down.circle")
                    .font(.system(size: 11, weight: .bold))
                Text(isSelected ? "Added" : "Drag down")
                    .font(Theme.caption(10))
            }
            .foregroundColor(isSelected ? Theme.onPrimary.opacity(0.9) : Theme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(isSelected ? Color(hex: kind.defaultColorHex) : Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m)
            .stroke(isSelected ? .clear : Theme.border, lineWidth: 1))
        .scaleEffect(dragging ? 1.06 : 1)
        .offset(offset)
        .zIndex(dragging ? 1 : 0)
        .gesture(
            DragGesture()
                .onChanged { v in
                    dragging = true
                    offset = v.translation
                }
                .onEnded { v in
                    dragging = false
                    // A downward drag (or an upward drag to remove) toggles membership.
                    if abs(v.translation.height) > 40 || abs(v.translation.width) > 60 {
                        onToggle()
                    }
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { offset = .zero }
                }
        )
        // Tap fallback so the tile is always usable.
        .onTapGesture { onToggle() }
    }
}

// MARK: - O3 Contingency (scroll-driven parallax + slider)

private struct ScrollOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

private struct ContingencyPage: View {
    @Binding var contingency: Double
    let budget: Double
    let symbol: String

    @State private var scrollOffset: CGFloat = 0

    private var buffer: Double { budget * contingency / 100 }

    var body: some View {
        ScrollView(showsIndicators: false) {
            ZStack(alignment: .top) {
                // Parallax decorative layers
                Image(systemName: "shield.lefthalf.fill")
                    .font(.system(size: 150, weight: .thin))
                    .foregroundColor(Theme.primary.opacity(0.07))
                    .offset(x: 90, y: -scrollOffset * 0.45 + 10)
                Image(systemName: "arrow.up.and.down")
                    .font(.system(size: 90, weight: .thin))
                    .foregroundColor(Theme.amber.opacity(0.08))
                    .offset(x: -120, y: -scrollOffset * 0.25 + 60)

                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    GeometryReader { proxy in
                        Color.clear.preference(key: ScrollOffsetKey.self,
                                               value: proxy.frame(in: .named("contingency")).minY)
                    }
                    .frame(height: 0)

                    header("Contingency", "Set a reserve for the unexpected. Renovations almost always need one.",
                           icon: "shield.lefthalf.fill")
                        .offset(y: scrollOffset * 0.12)

                    // Beam with budget + buffer zone
                    BeamView(fillFraction: 0, budgetMark: budget + buffer > 0 ? budget / (budget + buffer) : 1,
                             overrunRatio: 0, status: .norm, thickness: 24, showSupports: true)
                        .frame(height: 70)

                    CardView {
                        HStack {
                            Text("Reserve").font(Theme.body(15)).foregroundColor(Theme.textSecondary)
                            Spacer()
                            Text("\(Int(contingency))%")
                                .font(Theme.monoBold(22)).foregroundColor(Theme.amber)
                        }
                        Slider(value: $contingency, in: 0...30, step: 1)
                            .accentColor(Theme.amber)
                        Divider().background(Theme.border).padding(.vertical, 6)
                        InfoRow(label: "Buffer amount", value: money(buffer), valueColor: Theme.amber)
                        InfoRow(label: "Protected ceiling", value: money(budget + buffer), valueColor: Theme.primary)
                    }

                    Text("A 10–15% buffer is typical. The beam shows your reserve as the amber zone before it bends red.")
                        .font(Theme.caption(12))
                        .foregroundColor(Theme.textSecondary)
                        .padding(.bottom, 30)
                }
                .padding(.horizontal, Theme.Space.m)
                .padding(.top, Theme.Space.m)
            }
        }
        .coordinateSpace(name: "contingency")
        .onPreferenceChange(ScrollOffsetKey.self) { scrollOffset = $0 }
    }

    private func money(_ v: Double) -> String { Formatters.currency(v, code: "USD", symbol: symbol) }
}

// MARK: - O4 Currency (horizontal swipe carousel)

private struct CurrencyPage: View {
    @Binding var index: Int
    @State private var dragX: CGFloat = 0

    private let items = CurrencyCatalog.all
    private let cardW: CGFloat = 180
    private let spacing: CGFloat = 16

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.l) {
            header("Currency", "Swipe to choose how every amount is shown.", icon: "creditcard.fill")
                .padding(.horizontal, Theme.Space.m)

            GeometryReader { geo in
                let center = (geo.size.width - cardW) / 2
                HStack(spacing: spacing) {
                    ForEach(Array(items.enumerated()), id: \.offset) { i, opt in
                        currencyCard(opt, focused: i == index)
                            .frame(width: cardW, height: 200)
                    }
                }
                .offset(x: center - CGFloat(index) * (cardW + spacing) + dragX)
                .gesture(
                    DragGesture()
                        .onChanged { v in dragX = v.translation.width }
                        .onEnded { v in
                            let threshold: CGFloat = cardW / 3
                            var newIndex = index
                            if v.translation.width < -threshold { newIndex = min(index + 1, items.count - 1) }
                            else if v.translation.width > threshold { newIndex = max(index - 1, 0) }
                            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                                index = newIndex
                                dragX = 0
                            }
                        }
                )
            }
            .frame(height: 210)

            HStack(spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.offset) { i, _ in
                    Circle()
                        .fill(i == index ? Theme.primary : Theme.border)
                        .frame(width: 6, height: 6)
                }
            }
            .frame(maxWidth: .infinity)

            CardView {
                InfoRow(label: "Selected", value: "\(items[index].name) (\(items[index].code))", mono: false)
                InfoRow(label: "Example", value: Formatters.currency(12500, code: items[index].code, symbol: items[index].symbol),
                        valueColor: Theme.primary)
            }
            .padding(.horizontal, Theme.Space.m)

            Spacer()
        }
        .padding(.top, Theme.Space.m)
    }

    private func currencyCard(_ opt: CurrencyOption, focused: Bool) -> some View {
        VStack(spacing: 12) {
            Text(opt.symbol)
                .font(.system(size: 64, weight: .heavy, design: .rounded))
                .foregroundColor(focused ? Theme.primary : Theme.textSecondary)
            Text(opt.code).font(Theme.mono(20)).foregroundColor(Theme.textPrimary)
            Text(opt.name).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(focused ? Theme.card : Theme.card.opacity(0.5))
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.l, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.l)
            .stroke(focused ? Theme.primary : Theme.border, lineWidth: focused ? 2 : 1))
        .scaleEffect(focused ? 1 : 0.88)
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: focused)
    }
}

// MARK: - Shared page header

private func header(_ title: String, _ subtitle: String, icon: String) -> some View {
    VStack(alignment: .leading, spacing: 8) {
        Image(systemName: icon)
            .font(.system(size: 30, weight: .semibold))
            .foregroundColor(Theme.primary)
        Text(title).font(Theme.title(28)).foregroundColor(Theme.textPrimary)
        Text(subtitle).font(Theme.body(15)).foregroundColor(Theme.textSecondary)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
}
