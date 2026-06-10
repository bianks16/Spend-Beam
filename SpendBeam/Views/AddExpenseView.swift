//
//  AddExpenseView.swift
//  SpendBeam
//
//  (03) Log or edit an expense: section, amount, date, vendor, note, receipt
//  photo, paid/on-credit/prepaid, and materials vs labor. Validates and writes
//  straight to BudgetStore so the beam, sections and forecast update instantly.
//

import SwiftUI

struct AddExpenseView: View {
    @EnvironmentObject var store: BudgetStore
    @Environment(\.presentationMode) private var presentation

    var preselectedSectionID: UUID? = nil
    var editing: Expense? = nil

    @State private var sectionID: UUID? = nil
    @State private var amount: Double = 0
    @State private var date: Date = Date()
    @State private var vendor: String = ""
    @State private var note: String = ""
    @State private var paymentStatus: PaymentStatus = .paid
    @State private var costType: CostType = .materials

    @State private var pickedImage: UIImage? = nil
    @State private var existingPhotoName: String? = nil
    @State private var showImagePicker = false
    @State private var imageSource: UIImagePickerController.SourceType = .photoLibrary
    @State private var showSourceDialog = false

    private var isValid: Bool { amount > 0 && sectionID != nil }

    private var amountProxy: Binding<String> {
        Binding(
            get: { amount == 0 ? "" : Formatters.plain(amount) },
            set: { amount = Double($0.replacingOccurrences(of: ",", with: ".").filter { "0123456789.".contains($0) }) ?? 0 }
        )
    }

    var body: some View {
        SheetScaffold(title: editing == nil ? "Add Expense" : "Edit Expense",
                      saveEnabled: isValid,
                      onCancel: { presentation.wrappedValue.dismiss() },
                      onSave: save) {

            if store.sections.isEmpty {
                EmptyStateView(systemImage: "rectangle.stack",
                               title: "No sections",
                               message: "Add a section in the Sections tab before logging an expense.")
            } else {
                amountField
                sectionPicker
                receiptField

                LabeledField(label: "Vendor / merchant", text: $vendor, placeholder: "e.g. BuildDepot")
                LabeledField(label: "Note", text: $note, placeholder: "What was it for?")

                VStack(alignment: .leading, spacing: 6) {
                    Text("DATE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    DatePicker("", selection: $date, displayedComponents: .date)
                        .datePickerStyle(CompactDatePickerStyle())
                        .labelsHidden()
                        .accentColor(Theme.primary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("PAYMENT").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    OptionPicker(options: PaymentStatus.allCases, selection: $paymentStatus,
                                 label: { $0.displayName }, icon: { $0.icon })
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("COST TYPE").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
                    OptionPicker(options: CostType.allCases, selection: $costType,
                                 label: { $0.displayName }, icon: { $0.icon })
                }

                if editing != nil {
                    ActionButton(title: "Delete Expense", systemImage: "trash", kind: .danger) {
                        if let e = editing { store.deleteExpense(e) }
                        presentation.wrappedValue.dismiss()
                    }
                    .padding(.top, 8)
                }
            }
        }
        .onAppear(perform: load)
        .actionSheet(isPresented: $showSourceDialog) { sourceDialog }
        .sheet(isPresented: $showImagePicker) {
            ImagePicker(sourceType: imageSource) { image in pickedImage = image }
        }
    }

    // MARK: Amount

    private var amountField: some View {
        VStack(spacing: 4) {
            Text("AMOUNT").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            HStack(spacing: 4) {
                Text(store.symbol).font(Theme.monoBold(28)).foregroundColor(Theme.textSecondary)
                TextField("0", text: amountProxy)
                    .font(Theme.monoBold(34))
                    .foregroundColor(Theme.textPrimary)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.center)
                    .fixedSize()
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.m, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.m).stroke(Theme.border, lineWidth: 1))
        }
    }

    // MARK: Section

    private var sectionPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("SECTION").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            Menu {
                ForEach(store.sections) { s in
                    Button(action: { selectSection(s) }) {
                        Label(s.name, systemImage: s.kind.icon)
                    }
                }
            } label: {
                HStack {
                    if let id = sectionID, let s = store.section(id) {
                        Image(systemName: s.kind.icon).foregroundColor(s.color)
                        Text(s.name).foregroundColor(Theme.textPrimary)
                    } else {
                        Text("Choose a section").foregroundColor(Theme.textInactive)
                    }
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down").font(.system(size: 12)).foregroundColor(Theme.textSecondary)
                }
                .font(Theme.body(16))
                .padding(12)
                .background(Theme.bgSoft)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.border, lineWidth: 1))
            }
        }
    }

    // MARK: Receipt

    private var receiptField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("RECEIPT").font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            Button(action: { showSourceDialog = true }) {
                HStack(spacing: 12) {
                    if let img = currentImage {
                        Image(uiImage: img)
                            .resizable().scaledToFill()
                            .frame(width: 54, height: 54)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        Text("Receipt attached").font(Theme.body(14)).foregroundColor(Theme.textPrimary)
                        Spacer()
                        Image(systemName: "arrow.triangle.2.circlepath").foregroundColor(Theme.primary)
                    } else {
                        Image(systemName: "camera.fill").font(.system(size: 18)).foregroundColor(Theme.primary)
                            .frame(width: 54, height: 54)
                            .background(Theme.bgSoft).clipShape(RoundedRectangle(cornerRadius: 8))
                        Text("Attach receipt photo").font(Theme.body(14)).foregroundColor(Theme.textSecondary)
                        Spacer()
                        Image(systemName: "plus").foregroundColor(Theme.primary)
                    }
                }
                .padding(10)
                .background(Theme.card)
                .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.s, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.s).stroke(Theme.border, lineWidth: 1))
            }
            .buttonStyle(PlainButtonStyle())
        }
    }

    private var currentImage: UIImage? {
        pickedImage ?? store.photos.loadImage(named: existingPhotoName)
    }

    private var sourceDialog: ActionSheet {
        var buttons: [ActionSheet.Button] = [
            .default(Text("Photo Library")) { imageSource = .photoLibrary; showImagePicker = true }
        ]
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            buttons.append(.default(Text("Camera")) { imageSource = .camera; showImagePicker = true })
        }
        if currentImage != nil {
            buttons.append(.destructive(Text("Remove Receipt")) {
                pickedImage = nil; existingPhotoName = nil
            })
        }
        buttons.append(.cancel())
        return ActionSheet(title: Text("Receipt photo"), buttons: buttons)
    }

    // MARK: Load / save

    private func selectSection(_ s: EstimateSection) {
        sectionID = s.id
        if editing == nil { costType = s.kind.defaultCostType }
    }

    private func load() {
        if let e = editing {
            sectionID = e.sectionID
            amount = e.amount
            date = e.date
            vendor = e.vendor
            note = e.note
            paymentStatus = e.paymentStatus
            costType = e.costType
            existingPhotoName = e.receiptPhotoName
        } else {
            sectionID = preselectedSectionID ?? store.sections.first?.id
            if let id = sectionID, let s = store.section(id) { costType = s.kind.defaultCostType }
        }
    }

    private func save() {
        guard let sectionID = sectionID, amount > 0 else { return }

        // Resolve the receipt photo: new pick replaces, removal clears.
        var photoName = existingPhotoName
        if let newImage = pickedImage {
            store.photos.delete(named: existingPhotoName)
            photoName = store.photos.save(newImage)
        }

        if var e = editing {
            e.sectionID = sectionID
            e.amount = amount
            e.date = date
            e.vendor = vendor
            e.note = note
            e.paymentStatus = paymentStatus
            e.costType = costType
            e.receiptPhotoName = photoName
            store.updateExpense(e)
        } else {
            let e = Expense(sectionID: sectionID, amount: amount, date: date,
                            vendor: vendor, note: note, receiptPhotoName: photoName,
                            paymentStatus: paymentStatus, costType: costType)
            store.addExpense(e)
        }
        presentation.wrappedValue.dismiss()
    }
}
