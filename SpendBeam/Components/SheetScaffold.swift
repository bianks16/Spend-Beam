//
//  SheetScaffold.swift
//  SpendBeam
//
//  Themed wrapper for modal sheets (Add Expense, Edit Section): a Cancel / title /
//  Save top bar over a scrolling content area, styled to match the dark palette
//  instead of the default Form look.
//

import SwiftUI

struct SheetScaffold<Content: View>: View {
    let title: String
    var saveTitle: String
    var saveEnabled: Bool
    let onCancel: () -> Void
    let onSave: () -> Void
    let content: () -> Content

    init(title: String, saveTitle: String = "Save", saveEnabled: Bool = true,
         onCancel: @escaping () -> Void, onSave: @escaping () -> Void,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.saveTitle = saveTitle
        self.saveEnabled = saveEnabled
        self.onCancel = onCancel
        self.onSave = onSave
        self.content = content
    }

    var body: some View {
        ZStack {
            Theme.bgGradient.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button("Cancel", action: onCancel)
                        .font(Theme.body(15))
                        .foregroundColor(Theme.textSecondary)
                    Spacer()
                    Text(title).font(Theme.heading(16)).foregroundColor(Theme.textPrimary)
                    Spacer()
                    Button(action: onSave) {
                        Text(saveTitle)
                            .font(Theme.heading(15))
                            .foregroundColor(saveEnabled ? Theme.primary : Theme.textInactive)
                    }
                    .disabled(!saveEnabled)
                }
                .padding(.horizontal, Theme.Space.m)
                .padding(.vertical, Theme.Space.m)
                .background(Theme.card.opacity(0.6))
                .overlay(Rectangle().fill(Theme.border).frame(height: 1), alignment: .bottom)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: Theme.Space.m) {
                        content()
                    }
                    .padding(Theme.Space.m)
                }
            }
        }
    }
}
