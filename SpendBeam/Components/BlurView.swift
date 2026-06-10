//
//  BlurView.swift
//  SpendBeam
//
//  UIVisualEffectView bridge for the frosted custom tab bar (iOS 14 safe —
//  predates the SwiftUI .ultraThinMaterial backgrounds).
//

import SwiftUI

struct BlurView: UIViewRepresentable {
    var style: UIBlurEffect.Style = .systemThinMaterialDark

    func makeUIView(context: Context) -> UIVisualEffectView {
        UIVisualEffectView(effect: UIBlurEffect(style: style))
    }
    func updateUIView(_ uiView: UIVisualEffectView, context: Context) {
        uiView.effect = UIBlurEffect(style: style)
    }
}
