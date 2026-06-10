//
//  SettingsView.swift
//  SpendBeam
//
//  (14) Currency, contingency buffer, project length, theme (live), section
//  presets, reminders, backup (export / import JSON), CSV export, and reset.
//  Every control writes through to BudgetStore / @AppStorage with real effect.
//

import SwiftUI
import UniformTypeIdentifiers

private enum SettingsSheet: Identifiable {
    case share, importDoc
    var id: Int { self == .share ? 0 : 1 }
}

struct SettingsView: View {
    @EnvironmentObject var store: BudgetStore
    @EnvironmentObject var notifications: NotificationManager

    @AppStorage("appearance") private var appearanceRaw = AppAppearance.dark.rawValue

    @State private var activeSheet: SettingsSheet?
    @State private var shareItems: [Any] = []
    @State private var showResetAlert = false
    @State private var showImportResult = false
    @State private var importSucceeded = false

    private var appearanceBinding: Binding<AppAppearance> {
        Binding(get: { AppAppearance(rawValue: appearanceRaw) ?? .dark },
                set: { appearanceRaw = $0.rawValue })
    }
    private var nameBinding: Binding<String> {
        Binding(get: { store.project.name },
                set: { var p = store.project; p.name = $0; store.updateProject(p) })
    }
    private var budgetBinding: Binding<Double> {
        Binding(get: { store.project.totalBudget }, set: { store.setBudget($0) })
    }
    private var contingencyBinding: Binding<Double> {
        Binding(get: { store.project.contingencyPercent }, set: { store.setContingency($0) })
    }
    private var durationBinding: Binding<Int> {
        Binding(get: { store.project.expectedDurationDays }, set: { store.setDuration($0) })
    }

    var body: some View {
        ScreenScaffold(title: "Settings", subtitle: "Spend Beam") {

            projectCard
            appearanceCard
            bufferCard
            navCards
            backupCard
            dangerCard

            Text("Spend Beam · v1.0\nLocal only — your data never leaves this device.")
                .font(Theme.caption(11)).foregroundColor(Theme.textInactive)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .share:
                ShareSheet(items: shareItems)
            case .importDoc:
                DocumentPicker { data in
                    importSucceeded = store.importJSON(data)
                    showImportResult = true
                }
            }
        }
        .alert(isPresented: $showResetAlert) {
            Alert(title: Text("Reset everything?"),
                  message: Text("This clears the project, all sections and expenses. This cannot be undone."),
                  primaryButton: .destructive(Text("Reset")) { store.resetAll() },
                  secondaryButton: .cancel())
        }
    }

    // MARK: Project

    private var projectCard: some View {
        CardView {
            SectionHeader(title: "Project", systemImage: "house.fill").padding(.bottom, 10)
            LabeledField(label: "Name", text: nameBinding, placeholder: "Project name")
            LabeledNumberField(label: "Total budget", value: budgetBinding, suffix: store.symbol)
                .padding(.top, 10)

            VStack(alignment: .leading, spacing: 6) {
                Text("CURRENCY").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                Menu {
                    ForEach(CurrencyCatalog.all) { opt in
                        Button(action: { store.setCurrency(opt) }) {
                            Text("\(opt.symbol)  \(opt.name) (\(opt.code))")
                        }
                    }
                } label: {
                    HStack {
                        Text("\(store.project.currencySymbol)  \(CurrencyCatalog.option(for: store.project.currencyCode).name)")
                            .foregroundColor(Theme.textPrimary)
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 12)).foregroundColor(Theme.textSecondary)
                    }
                    .font(Theme.body(15))
                    .padding(12)
                    .background(Theme.bgSoft)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.border, lineWidth: 1))
                }
            }
            .padding(.top, 10)

            HStack {
                Text("PROJECT LENGTH").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                Spacer()
                Stepper(value: durationBinding, in: 7...720, step: 1) {
                    Text("\(store.project.expectedDurationDays) days")
                        .font(Theme.mono(14)).foregroundColor(Theme.textPrimary)
                }
            }
            .padding(.top, 12)
        }
    }

    // MARK: Appearance (live theme)

    private var appearanceCard: some View {
        CardView {
            SectionHeader(title: "Theme", subtitle: "Applies instantly", systemImage: "paintpalette.fill")
                .padding(.bottom, 10)
            OptionPicker(options: AppAppearance.allCases, selection: appearanceBinding,
                         label: { $0.displayName }, icon: { $0.icon })
        }
    }

    // MARK: Buffer

    private var bufferCard: some View {
        CardView {
            HStack {
                SectionHeader(title: "Contingency buffer", systemImage: "shield.lefthalf.fill")
                Spacer()
                Text("\(Int(store.project.contingencyPercent))%")
                    .font(Theme.monoBold(20)).foregroundColor(Theme.amber)
            }
            .padding(.bottom, 8)
            Slider(value: contingencyBinding, in: 0...30, step: 1).accentColor(Theme.amber)
            InfoRow(label: "Reserve amount", value: store.money(store.contingencyBuffer), valueColor: Theme.amber)
            InfoRow(label: "Protected ceiling", value: store.money(store.hardLimit), valueColor: Theme.primary)
        }
    }

    // MARK: Nav cards

    private var navCards: some View {
        VStack(spacing: 10) {
            NavRow(icon: "rectangle.stack.fill", title: "Sections",
                   subtitle: "\(store.sections.count) presets", tint: Theme.spending) {
                ManageSectionsView()
            }
            NavRow(icon: "bell.fill", title: "Reminders",
                   subtitle: notifications.isAuthorized ? "Notifications on" : "Set up alerts", tint: Theme.primary) {
                RemindersView()
            }
        }
    }

    // MARK: Backup / export

    private var backupCard: some View {
        CardView {
            SectionHeader(title: "Backup & export", systemImage: "externaldrive.fill").padding(.bottom, 12)
            VStack(spacing: 10) {
                ActionButton(title: "Export Backup (JSON)", systemImage: "square.and.arrow.up", kind: .secondary) {
                    exportBackup()
                }
                ActionButton(title: "Import Backup", systemImage: "square.and.arrow.down", kind: .secondary) {
                    activeSheet = .importDoc
                }
                ActionButton(title: "Export Expenses (CSV)", systemImage: "doc.plaintext", kind: .secondary) {
                    exportCSV()
                }
            }
        }
        .alert(isPresented: $showImportResult) {
            Alert(title: Text(importSucceeded ? "Backup restored" : "Import failed"),
                  message: Text(importSucceeded ? "Your data has been replaced from the backup."
                                                : "That file wasn't a valid Spend Beam backup."),
                  dismissButton: .default(Text("OK")))
        }
    }

    // MARK: Danger

    private var dangerCard: some View {
        VStack(spacing: 10) {
            ActionButton(title: "Load Demo Data", systemImage: "wand.and.stars", kind: .ghost) {
                store.loadDemo()
            }
            ActionButton(title: "Reset All Data", systemImage: "trash", kind: .danger) {
                showResetAlert = true
            }
        }
    }

    // MARK: Export helpers

    private func tempURL(_ name: String) -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(name)
    }
    private func exportBackup() {
        guard let data = store.exportJSON() else { return }
        let url = tempURL("SpendBeam-Backup.json")
        try? data.write(to: url, options: .atomic)
        shareItems = [url]
        activeSheet = .share
    }
    private func exportCSV() {
        let url = tempURL("SpendBeam-Expenses.csv")
        try? store.csvExport().data(using: .utf8)?.write(to: url, options: .atomic)
        shareItems = [url]
        activeSheet = .share
    }
}

// MARK: - Manage sections

private enum ManageSheet: Identifiable {
    case add
    case edit(EstimateSection)
    var id: String {
        switch self {
        case .add: return "add"
        case .edit(let s): return s.id.uuidString
        }
    }
}

struct ManageSectionsView: View {
    @EnvironmentObject var store: BudgetStore
    @State private var activeSheet: ManageSheet?

    var body: some View {
        ScreenScaffold(title: "Sections", subtitle: "Tap to edit", showBack: true,
                       actionIcon: "plus", action: { activeSheet = .add }) {
            if store.sections.isEmpty {
                EmptyStateView(systemImage: "rectangle.stack", title: "No sections",
                               message: "Add your first estimate section.")
            } else {
                ForEach(store.sections) { s in
                    Button(action: { activeSheet = .edit(s) }) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 9).fill(s.color.opacity(0.18)).frame(width: 38, height: 38)
                                Image(systemName: s.kind.icon).foregroundColor(s.color)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(s.name).font(Theme.heading(15)).foregroundColor(Theme.textPrimary)
                                Text("Plan \(store.money(s.plannedAmount))")
                                    .font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                            }
                            Spacer()
                            Image(systemName: "pencil").foregroundColor(Theme.textInactive)
                        }
                        .padding(12)
                        .background(Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
                    }.buttonStyle(PlainButtonStyle())
                }
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .add: SectionEditView().environmentObject(store)
            case .edit(let s): SectionEditView(editing: s).environmentObject(store)
            }
        }
    }
}

// MARK: - Document picker (import backup)

struct DocumentPicker: UIViewControllerRepresentable {
    let onPick: (Data) -> Void

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.json])
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onPick) }

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: (Data) -> Void
        init(_ onPick: @escaping (Data) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            if let data = try? Data(contentsOf: url) {
                DispatchQueue.main.async { self.onPick(data) }
            }
        }
    }
}
