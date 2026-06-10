//
//  Components.swift
//  SpendBeam
//
//  Reusable, theme-styled building blocks: buttons, cards, fields, chips, tiles,
//  pickers, the screen scaffold, plus UIKit bridges for the image picker and
//  share sheet. Every screen is composed from these so the look stays consistent.
//

import SwiftUI
import UIKit

// MARK: - Screen background

extension View {
    func screenBackground() -> some View {
        background(Theme.bgGradient.ignoresSafeArea())
    }
    /// Soft glow used on the beam and primary cards.
    func glow(_ color: Color, radius: CGFloat = 18) -> some View {
        shadow(color: color, radius: radius, x: 0, y: 0)
    }
}

// MARK: - Buttons

struct ActionButtonStyle: ButtonStyle {
    enum Kind { case primary, secondary, danger, ghost }
    var kind: Kind = .primary
    var fullWidth: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.heading(16))
            .foregroundColor(foreground)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, 15)
            .padding(.horizontal, 22)
            .background(background(configuration.isPressed))
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous)
                    .stroke(borderColor, lineWidth: kind == .ghost ? 1.2 : 0)
            )
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }

    private var foreground: Color {
        switch kind {
        case .primary:   return Theme.onPrimary
        case .secondary: return Theme.onSecondary
        case .danger:    return Theme.onDanger
        case .ghost:     return Theme.primary
        }
    }
    @ViewBuilder private func background(_ pressed: Bool) -> some View {
        switch kind {
        case .primary:   Theme.beamGradient.opacity(pressed ? 0.85 : 1)
        case .secondary: Theme.card.opacity(pressed ? 0.7 : 1)
        case .danger:    Theme.red.opacity(pressed ? 0.85 : 1)
        case .ghost:     Color.clear
        }
    }
    private var borderColor: Color { kind == .ghost ? Theme.primary.opacity(0.6) : .clear }
}

struct ActionButton: View {
    let title: String
    var systemImage: String? = nil
    var kind: ActionButtonStyle.Kind = .primary
    var fullWidth: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let img = systemImage { Image(systemName: img).font(.system(size: 15, weight: .bold)) }
                Text(title)
            }
        }
        .buttonStyle(ActionButtonStyle(kind: kind, fullWidth: fullWidth))
    }
}

// MARK: - Card

struct CardView<Content: View>: View {
    var padding: CGFloat = Theme.Space.m
    var tint: Color = Theme.border
    let content: () -> Content

    init(padding: CGFloat = Theme.Space.m, tint: Color = Theme.border, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding
        self.tint = tint
        self.content = content
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous)
                    .stroke(tint, lineWidth: 1)
            )
            .shadow(color: Theme.shadow, radius: 10, x: 0, y: 6)
    }
}

// MARK: - Section header (inside content)

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 10) {
            if let img = systemImage {
                Image(systemName: img)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Theme.primary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
                if let s = subtitle {
                    Text(s).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                }
            }
            Spacer()
        }
    }
}

// MARK: - Chip / badge

struct TagChip: View {
    let text: String
    var color: Color = Theme.primary
    var systemImage: String? = nil
    var filled: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            if let img = systemImage { Image(systemName: img).font(.system(size: 10, weight: .bold)) }
            Text(text).font(Theme.caption(11))
        }
        .foregroundColor(filled ? Theme.onPrimary : color)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(
            Capsule().fill(filled ? color : color.opacity(0.16))
        )
        .overlay(Capsule().stroke(color.opacity(filled ? 0 : 0.4), lineWidth: 1))
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let value: String
    let label: String
    var systemImage: String
    var tint: Color = Theme.primary
    var mono: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: systemImage)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(tint)
            Text(value)
                .font(mono ? Theme.mono(17) : Theme.heading(17))
                .foregroundColor(Theme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(Theme.caption(11))
                .foregroundColor(Theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous)
                .stroke(tint.opacity(0.25), lineWidth: 1)
        )
    }
}

// MARK: - Linear progress bar

struct ProgressBar: View {
    var fraction: Double         // 0...1 (values > 1 clamp visually)
    var tint: Color = Theme.primary
    var track: Color = Theme.bgDeep
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(tint)
                    .frame(width: max(0, min(CGFloat(fraction), 1)) * geo.size.width)
            }
        }
        .frame(height: height)
    }
}

// MARK: - Info row (label / mono value)

struct InfoRow: View {
    let label: String
    let value: String
    var valueColor: Color = Theme.textPrimary
    var mono: Bool = true
    var icon: String? = nil

    var body: some View {
        HStack {
            if let icon = icon {
                Image(systemName: icon).font(.system(size: 13, weight: .semibold)).foregroundColor(Theme.textSecondary)
            }
            Text(label).font(Theme.body(14)).foregroundColor(Theme.textSecondary)
            Spacer()
            Text(value)
                .font(mono ? Theme.mono(15) : Theme.body(15))
                .foregroundColor(valueColor)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Text fields

struct LabeledField: View {
    let label: String
    @Binding var text: String
    var placeholder: String = ""
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(Theme.caption(11))
                .foregroundColor(Theme.textSecondary)
            TextField(placeholder, text: $text)
                .font(Theme.body(16))
                .foregroundColor(Theme.textPrimary)
                .keyboardType(keyboard)
                .padding(12)
                .background(Theme.bgSoft)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.border, lineWidth: 1))
        }
    }
}

struct LabeledNumberField: View {
    let label: String
    @Binding var value: Double
    var suffix: String = ""
    var placeholder: String = "0"

    private var proxy: Binding<String> {
        Binding(
            get: { value == 0 ? "" : Formatters.plain(value) },
            set: { newVal in
                let cleaned = newVal.replacingOccurrences(of: ",", with: ".")
                    .filter { "0123456789.".contains($0) }
                value = Double(cleaned) ?? 0
            }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(Theme.caption(11))
                .foregroundColor(Theme.textSecondary)
            HStack {
                TextField(placeholder, text: proxy)
                    .font(Theme.mono(16))
                    .foregroundColor(Theme.textPrimary)
                    .keyboardType(.decimalPad)
                if !suffix.isEmpty {
                    Text(suffix).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                }
            }
            .padding(12)
            .background(Theme.bgSoft)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.border, lineWidth: 1))
        }
    }
}

// MARK: - Segmented option picker (custom, theme-styled)

struct OptionPicker<T: Hashable>: View {
    let options: [T]
    @Binding var selection: T
    let label: (T) -> String
    var icon: ((T) -> String)? = nil

    var body: some View {
        HStack(spacing: 6) {
            ForEach(options, id: \.self) { option in
                Button(action: {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) { selection = option }
                }) {
                    HStack(spacing: 5) {
                        if let icon = icon { Image(systemName: icon(option)).font(.system(size: 11, weight: .bold)) }
                        Text(label(option)).font(Theme.caption(12))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .foregroundColor(selection == option ? Theme.onPrimary : Theme.textSecondary)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous)
                            .fill(selection == option ? Theme.primary : Theme.bgSoft)
                    )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: Theme.Radius.s + 4).fill(Theme.bgDeep))
    }
}

// MARK: - Empty state

struct EmptyStateView: View {
    var systemImage: String = "tray"
    var title: String
    var message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 38, weight: .regular))
                .foregroundColor(Theme.textInactive)
            Text(title).font(Theme.heading(17)).foregroundColor(Theme.textPrimary)
            Text(message)
                .font(Theme.body(14))
                .foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 24)
    }
}

// MARK: - Screen scaffold

struct ScreenScaffold<Content: View>: View {
    let title: String
    var subtitle: String?
    var showBack: Bool
    var actionIcon: String?
    var action: (() -> Void)?
    let content: () -> Content

    @Environment(\.presentationMode) private var presentation

    init(title: String, subtitle: String? = nil, showBack: Bool = false,
         actionIcon: String? = nil, action: (() -> Void)? = nil,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.showBack = showBack
        self.actionIcon = actionIcon
        self.action = action
        self.content = content
    }

    var body: some View {
        ZStack(alignment: .top) {
            Theme.bgGradient.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: Theme.Space.m) {
                    header
                    content()
                }
                .padding(.horizontal, Theme.Space.m)
                .padding(.top, Theme.Space.s)
                .padding(.bottom, 120)
            }
        }
        .navigationBarHidden(true)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            if showBack {
                Button(action: { presentation.wrappedValue.dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(Theme.textPrimary)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Theme.card))
                        .overlay(Circle().stroke(Theme.border, lineWidth: 1))
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(Theme.title(26)).foregroundColor(Theme.textPrimary)
                if let s = subtitle {
                    Text(s).font(Theme.body(13)).foregroundColor(Theme.textSecondary)
                }
            }
            Spacer()
            if let icon = actionIcon, let action = action {
                Button(action: action) {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(Theme.onPrimary)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Theme.primary))
                        .glow(Theme.greenGlow, radius: 12)
                }
            }
        }
        .padding(.top, 8)
    }
}

// MARK: - Navigation row (hub lists)

struct NavRow<Destination: View>: View {
    let icon: String
    let title: String
    var subtitle: String = ""
    var tint: Color = Theme.primary
    var trailingText: String? = nil
    let destination: Destination

    init(icon: String, title: String, subtitle: String = "", tint: Color = Theme.primary,
         trailingText: String? = nil, @ViewBuilder destination: () -> Destination) {
        self.icon = icon; self.title = title; self.subtitle = subtitle
        self.tint = tint; self.trailingText = trailingText; self.destination = destination()
    }

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(tint.opacity(0.16))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon).foregroundColor(tint).font(.system(size: 18, weight: .semibold))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                    if !subtitle.isEmpty {
                        Text(subtitle).font(Theme.caption(12)).foregroundColor(Theme.textSecondary)
                    }
                }
                Spacer()
                if let t = trailingText {
                    Text(t).font(Theme.mono(13)).foregroundColor(Theme.textSecondary)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Theme.textInactive)
            }
            .padding(14)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - UIKit bridges

/// UIImagePickerController bridge for attaching a receipt photo.
struct ImagePicker: UIViewControllerRepresentable {
    var sourceType: UIImagePickerController.SourceType = .photoLibrary
    let onPick: (UIImage) -> Void
    @Environment(\.presentationMode) private var presentation

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(sourceType) ? sourceType : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage { parent.onPick(image) }
            parent.presentation.wrappedValue.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentation.wrappedValue.dismiss()
        }
    }
}

/// UIActivityViewController bridge for exporting CSV / PDF / JSON backups.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
