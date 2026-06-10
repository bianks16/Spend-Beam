//
//  BudgetStore.swift
//  SpendBeam
//
//  The single source of truth (MVVM view-model layer). Owns AppData, exposes
//  CRUD for sections & expenses, and computes every derived figure the UI shows:
//  totals, per-section roll-ups, payments, materials/labor split, savings, the
//  burn-down series, and the forecast engine (projected total, exhaustion date,
//  overrun risk). Mutations persist via PersistenceManager automatically.
//

import SwiftUI

final class BudgetStore: ObservableObject {

    @Published private(set) var data: AppData

    private let persistence = PersistenceManager.shared
    let photos = PhotoStore.shared

    init() {
        self.data = persistence.load()
    }

    // MARK: - Accessors

    var project: Project { data.project }
    var sections: [EstimateSection] { data.sections.sorted { $0.order < $1.order } }
    var expenses: [Expense] { data.expenses.sorted { $0.date > $1.date } }

    func section(_ id: UUID) -> EstimateSection? { data.sections.first { $0.id == id } }
    func sectionName(_ id: UUID) -> String { section(id)?.name ?? "Unassigned" }
    func expenses(for sectionID: UUID) -> [Expense] {
        data.expenses.filter { $0.sectionID == sectionID }.sorted { $0.date > $1.date }
    }

    /// Format a value using the project currency.
    func money(_ value: Double) -> String {
        Formatters.currency(value, code: project.currencyCode, symbol: project.currencySymbol)
    }
    func compactMoney(_ value: Double) -> String {
        Formatters.compactCurrency(value, symbol: project.currencySymbol)
    }
    var symbol: String { project.currencySymbol }

    // MARK: - Generic CRUD helpers

    private func upsert<T: Identifiable>(_ item: T, _ keyPath: WritableKeyPath<AppData, [T]>) where T.ID == UUID {
        if let i = data[keyPath: keyPath].firstIndex(where: { $0.id == item.id }) {
            data[keyPath: keyPath][i] = item
        } else {
            data[keyPath: keyPath].append(item)
        }
        save()
    }

    private func remove<T: Identifiable>(_ item: T, _ keyPath: WritableKeyPath<AppData, [T]>) where T.ID == UUID {
        data[keyPath: keyPath].removeAll { $0.id == item.id }
        save()
    }

    // MARK: - Project mutations

    func updateProject(_ p: Project) { data.project = p; save() }

    func setBudget(_ value: Double) { data.project.totalBudget = max(0, value); save() }
    func setContingency(_ percent: Double) { data.project.contingencyPercent = min(max(percent, 0), 100); save() }
    func setDuration(_ days: Int) { data.project.expectedDurationDays = max(1, days); save() }

    func setCurrency(_ option: CurrencyOption) {
        data.project.currencyCode = option.code
        data.project.currencySymbol = option.symbol
        save()
    }

    // MARK: - Section CRUD

    func addSection(_ s: EstimateSection) {
        var section = s
        if section.order == 0 { section.order = (data.sections.map { $0.order }.max() ?? -1) + 1 }
        upsert(section, \.sections)
    }

    func updateSection(_ s: EstimateSection) { upsert(s, \.sections) }

    func deleteSection(_ s: EstimateSection) {
        // Cascade: drop expenses (and their receipt photos) in this section.
        for e in expenses(for: s.id) { photos.delete(named: e.receiptPhotoName) }
        data.expenses.removeAll { $0.sectionID == s.id }
        remove(s, \.sections)
    }

    func addSectionKind(_ kind: SectionKind) {
        let order = (data.sections.map { $0.order }.max() ?? -1) + 1
        addSection(EstimateSection(name: kind.displayName, kind: kind,
                                   plannedAmount: 0, colorHex: kind.defaultColorHex, order: order))
    }

    // MARK: - Expense CRUD

    func addExpense(_ e: Expense) { upsert(e, \.expenses) }
    func updateExpense(_ e: Expense) { upsert(e, \.expenses) }

    func deleteExpense(_ e: Expense) {
        photos.delete(named: e.receiptPhotoName)
        remove(e, \.expenses)
    }

    func markPaid(_ e: Expense) {
        var copy = e; copy.paymentStatus = .paid; upsert(copy, \.expenses)
    }

    // MARK: - Onboarding apply

    /// Replaces the project & sections from the onboarding flow and starts fresh
    /// (no expenses) — a brand-new renovation project.
    func applyOnboarding(totalBudget: Double, contingencyPercent: Double,
                         currency: CurrencyOption, sectionKinds: [SectionKind],
                         projectName: String) {
        var project = Project.blank
        project.name = projectName.isEmpty ? "My Renovation" : projectName
        project.totalBudget = max(0, totalBudget)
        project.contingencyPercent = contingencyPercent
        project.currencyCode = currency.code
        project.currencySymbol = currency.symbol
        project.startDate = Date()

        let kinds = sectionKinds.isEmpty ? [.demolition, .roughWork, .materials, .finishing] : sectionKinds
        let perSection = kinds.isEmpty ? 0 : (project.totalBudget / Double(kinds.count))
        let newSections = kinds.enumerated().map { idx, kind in
            EstimateSection(name: kind.displayName, kind: kind,
                            plannedAmount: (perSection * 100).rounded() / 100,
                            colorHex: kind.defaultColorHex, order: idx)
        }

        data = AppData(project: project, sections: newSections, expenses: [])
        save()
    }

    // MARK: - Whole-project derived figures

    var totalBudget: Double { project.totalBudget }
    var contingencyBuffer: Double { project.totalBudget * project.contingencyPercent / 100 }
    var hardLimit: Double { totalBudget + contingencyBuffer }

    var totalPlanned: Double { data.sections.reduce(0) { $0 + $1.plannedAmount } }
    var totalSpent: Double { data.expenses.reduce(0) { $0 + $1.amount } }
    var remaining: Double { totalBudget - totalSpent }

    /// Spent as a fraction of the base budget (can exceed 1 on overrun).
    var beamFraction: Double { totalBudget > 0 ? totalSpent / totalBudget : (totalSpent > 0 ? 1 : 0) }
    var bufferFraction: Double { totalBudget > 0 ? contingencyBuffer / totalBudget : 0 }
    var percentConsumed: Double { totalBudget > 0 ? (totalSpent / totalBudget) * 100 : (totalSpent > 0 ? 100 : 0) }
    var remainingPercent: Double { max(0, 100 - percentConsumed) }

    var status: BudgetStatus {
        if totalBudget <= 0 { return totalSpent > 0 ? .overrun : .norm }
        let p = percentConsumed
        if p > 100 { return .overrun }
        if p >= 90 { return .nearLimit }
        if p >= 60 { return .spending }
        return .norm
    }

    /// How far past the budget we are, measured against the contingency buffer.
    /// 0 while on budget, 1 when the whole buffer is consumed (drives beam bend).
    var overrunRatio: Double {
        guard totalSpent > totalBudget, totalBudget > 0 else { return 0 }
        let over = totalSpent - totalBudget
        let denom = contingencyBuffer > 0 ? contingencyBuffer : totalBudget * 0.2
        return min(over / denom, 1.4)
    }

    // MARK: - Section roll-ups

    func planned(for sectionID: UUID) -> Double { section(sectionID)?.plannedAmount ?? 0 }
    func actual(for sectionID: UUID) -> Double {
        data.expenses.filter { $0.sectionID == sectionID }.reduce(0) { $0 + $1.amount }
    }
    func rollup(for s: EstimateSection) -> SectionRollup {
        SectionRollup(id: s.id, section: s, planned: s.plannedAmount, actual: actual(for: s.id))
    }
    var rollups: [SectionRollup] { sections.map { rollup(for: $0) } }

    // MARK: - Payments

    func total(of status: PaymentStatus) -> Double {
        data.expenses.filter { $0.paymentStatus == status }.reduce(0) { $0 + $1.amount }
    }
    var totalPaid: Double { total(of: .paid) }
    var totalOwed: Double { total(of: .owed) }
    var totalPrepaid: Double { total(of: .prepaid) }

    /// Who you owe, aggregated by vendor (only unpaid/credit expenses).
    func owedByVendor() -> [(vendor: String, amount: Double)] {
        let owed = data.expenses.filter { $0.paymentStatus == .owed }
        var map: [String: Double] = [:]
        for e in owed {
            let key = e.vendor.isEmpty ? "Unknown vendor" : e.vendor
            map[key, default: 0] += e.amount
        }
        return map.map { ($0.key, $0.value) }.sorted { $0.amount > $1.amount }
    }

    // MARK: - Materials vs Labor

    func total(of type: CostType) -> Double {
        data.expenses.filter { $0.costType == type }.reduce(0) { $0 + $1.amount }
    }
    var materialsTotal: Double { total(of: .materials) }
    var laborTotal: Double { total(of: .labor) }

    func costSplit(for sectionID: UUID) -> (materials: Double, labor: Double) {
        let items = data.expenses.filter { $0.sectionID == sectionID }
        let m = items.filter { $0.costType == .materials }.reduce(0) { $0 + $1.amount }
        let l = items.filter { $0.costType == .labor }.reduce(0) { $0 + $1.amount }
        return (m, l)
    }

    // MARK: - Savings (where you beat the estimate)

    /// Sections finished under plan, sorted by largest saving.
    func savingsWins() -> [SectionRollup] {
        rollups.filter { $0.actual > 0 && $0.actual < $0.planned }
            .sorted { ($0.planned - $0.actual) > ($1.planned - $1.actual) }
    }
    var totalSaved: Double {
        rollups.reduce(0) { $0 + max(0, $1.planned - $1.actual) }
    }

    // MARK: - Receipts

    var expensesWithReceipts: [Expense] {
        data.expenses.filter { $0.receiptPhotoName != nil }.sorted { $0.date > $1.date }
    }

    // MARK: - Forecast engine

    var daysElapsed: Int {
        let days = Calendar.current.dateComponents([.day], from: project.startDate, to: Date()).day ?? 0
        return max(1, days)
    }
    /// Average daily spend so far.
    var burnRate: Double { totalSpent / Double(daysElapsed) }

    /// Projected final spend if the current pace holds for the planned duration.
    var projectedTotal: Double {
        guard totalSpent > 0 else { return 0 }
        let elapsed = Double(daysElapsed)
        let duration = Double(max(project.expectedDurationDays, daysElapsed))
        return burnRate * max(duration, elapsed)
    }
    var projectedOverrun: Double { projectedTotal - totalBudget }
    var isProjectedOver: Bool { projectedOverrun > 0 }

    /// Date the base budget runs out at the current pace (nil if no spend yet
    /// or pace won't exhaust the budget within the project window).
    var exhaustionDate: Date? {
        guard burnRate > 0, totalBudget > 0 else { return nil }
        let daysToZero = totalBudget / burnRate
        return Calendar.current.date(byAdding: .day, value: Int(daysToZero.rounded()), to: project.startDate)
    }

    /// 0...1 risk score combining pace and projected overrun.
    var overrunRisk: Double {
        guard totalBudget > 0 else { return 0 }
        let paceRisk = min(percentConsumed / 100, 1.5) / 1.5
        let projectionRisk = projectedTotal > 0 ? min(max(projectedOverrun / totalBudget, 0), 1) : 0
        let blended = (paceRisk * 0.45) + (projectionRisk * 0.55)
        return min(max(blended, 0), 1)
    }
    var riskLabel: String {
        switch overrunRisk {
        case ..<0.33: return "Low risk"
        case ..<0.66: return "Moderate risk"
        default:      return "High risk"
        }
    }
    var riskColor: Color {
        switch overrunRisk {
        case ..<0.33: return Theme.primary
        case ..<0.66: return Theme.amber
        default:      return Theme.red
        }
    }

    /// Per-section forecast at the section's own pace.
    func projectedActual(for s: EstimateSection) -> Double {
        let actualNow = actual(for: s.id)
        guard actualNow > 0 else { return 0 }
        let elapsed = Double(daysElapsed)
        let duration = Double(max(project.expectedDurationDays, daysElapsed))
        return (actualNow / elapsed) * duration
    }

    // MARK: - Burn-down series

    /// Cumulative spend per day since project start (for the burn-down chart).
    func burnDownSeries() -> [BurnPoint] {
        let cal = Calendar.current
        let dayCount = daysElapsed
        let sorted = data.expenses.sorted { $0.date < $1.date }
        var points: [BurnPoint] = []
        var running = 0.0
        var idx = 0
        for d in 0...dayCount {
            guard let dayDate = cal.date(byAdding: .day, value: d, to: project.startDate) else { continue }
            while idx < sorted.count && sorted[idx].date <= cal.date(byAdding: .day, value: 1, to: dayDate)! {
                running += sorted[idx].amount
                idx += 1
            }
            points.append(BurnPoint(day: d, spent: running))
        }
        return points
    }

    // MARK: - History

    func historyEvents() -> [HistoryEvent] {
        var events: [HistoryEvent] = []

        for e in data.expenses {
            events.append(HistoryEvent(id: e.id, date: e.date, kind: .added,
                                       title: "Added to \(sectionName(e.sectionID))",
                                       detail: e.vendor.isEmpty ? (e.note.isEmpty ? "Expense logged" : e.note) : e.vendor,
                                       amount: e.amount))
            if e.paymentStatus == .paid {
                events.append(HistoryEvent(id: UUID(), date: e.createdAt, kind: .paid,
                                           title: "Paid \(sectionName(e.sectionID))",
                                           detail: e.vendor.isEmpty ? "Settled" : e.vendor,
                                           amount: e.amount))
            }
        }

        // Detect the moment each section crossed its plan.
        for s in sections where s.plannedAmount > 0 {
            let items = expenses(for: s.id).sorted { $0.date < $1.date }
            var running = 0.0
            for e in items {
                let before = running
                running += e.amount
                if before <= s.plannedAmount && running > s.plannedAmount {
                    events.append(HistoryEvent(id: UUID(), date: e.date, kind: .overrun,
                                               title: "\(s.name) went over plan",
                                               detail: "Crossed \(money(s.plannedAmount))",
                                               amount: running - s.plannedAmount))
                    break
                }
            }
        }

        return events.sorted { $0.date > $1.date }
    }

    // MARK: - Export

    func csvExport() -> String {
        var rows = ["Date,Section,Vendor,Note,Amount,Payment,Type"]
        let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
        for e in expenses {
            let fields = [
                df.string(from: e.date),
                sectionName(e.sectionID),
                e.vendor,
                e.note,
                Formatters.plain(e.amount),
                e.paymentStatus.displayName,
                e.costType.displayName
            ].map { csvEscape($0) }
            rows.append(fields.joined(separator: ","))
        }
        rows.append("")
        rows.append("Summary")
        rows.append("Total Budget,\(Formatters.plain(totalBudget))")
        rows.append("Total Spent,\(Formatters.plain(totalSpent))")
        rows.append("Remaining,\(Formatters.plain(remaining))")
        rows.append("Projected Total,\(Formatters.plain(projectedTotal))")
        return rows.joined(separator: "\n")
    }

    private func csvEscape(_ s: String) -> String {
        if s.contains(",") || s.contains("\"") || s.contains("\n") {
            return "\"\(s.replacingOccurrences(of: "\"", with: "\"\""))\""
        }
        return s
    }

    func exportJSON() -> Data? { persistence.exportData(data) }

    @discardableResult
    func importJSON(_ jsonData: Data) -> Bool {
        guard let decoded = persistence.decode(jsonData) else { return false }
        data = decoded
        save()
        return true
    }

    // MARK: - Reset

    func resetAll() {
        for e in data.expenses { photos.delete(named: e.receiptPhotoName) }
        data = SampleData.empty()
        save()
    }

    func loadDemo() {
        data = SampleData.make()
        save()
    }

    // MARK: - Lifecycle

    private func save() { persistence.save(data) }
    func flush() { persistence.flush(data) }
}
