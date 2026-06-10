//
//  CustomTabBar.swift
//  SpendBeam
//
//  Frosted, theme-styled bottom tab bar driving the five main sections.
//

import SwiftUI

enum AppTab: Int, CaseIterable, Identifiable {
    case beam, sections, forecast, insights, settings
    var id: Int { rawValue }

    var title: String {
        switch self {
        case .beam:     return "Beam"
        case .sections: return "Sections"
        case .forecast: return "Forecast"
        case .insights: return "Insights"
        case .settings: return "Settings"
        }
    }
    var icon: String {
        switch self {
        case .beam:     return "chart.bar.fill"
        case .sections: return "rectangle.stack.fill"
        case .forecast: return "binoculars.fill"
        case .insights: return "chart.pie.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct CustomTabBar: View {
    @Binding var selection: AppTab
    var owedBadge: Int = 0

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { selection = tab }
                }) {
                    VStack(spacing: 4) {
                        ZStack {
                            Image(systemName: tab.icon)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(selection == tab ? Theme.primary : Theme.textInactive)
                                .scaleEffect(selection == tab ? 1.14 : 1.0)
                            if tab == .insights && owedBadge > 0 {
                                Text("\(owedBadge)")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(4)
                                    .background(Circle().fill(Theme.red))
                                    .offset(x: 12, y: -10)
                            }
                        }
                        Text(tab.title)
                            .font(.system(size: 10, weight: selection == tab ? .bold : .medium, design: .rounded))
                            .foregroundColor(selection == tab ? Theme.primary : Theme.textInactive)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.top, 10)
        .padding(.bottom, 4)
        .padding(.horizontal, 6)
        .background(
            BlurView(style: .systemThinMaterialDark)
                .overlay(Theme.card.opacity(0.6))
                .overlay(Rectangle().fill(Theme.border).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}
