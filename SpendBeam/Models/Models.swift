//
//  Models.swift
//  SpendBeam
//
//  Codable data layer for the renovation budget tracker.
//  AppData is the single persisted root (project + sections + expenses).
//

import SwiftUI

// MARK: - Section kinds (estimate presets)

enum SectionKind: String, Codable, CaseIterable, Identifiable {
    case demolition, roughWork, materials, finishing, furniture, custom

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .demolition: return "Demolition"
        case .roughWork:  return "Rough Work"
        case .materials:  return "Materials"
        case .finishing:  return "Finishing"
        case .furniture:  return "Furniture"
        case .custom:     return "Custom"
        }
    }

    var icon: String {
        switch self {
        case .demolition: return "hammer.fill"
        case .roughWork:  return "wrench.and.screwdriver.fill"
        case .materials:  return "shippingbox.fill"
        case .finishing:  return "paintbrush.fill"
        case .furniture:  return "sofa.fill"
        case .custom:     return "square.grid.2x2.fill"
        }
    }

    var defaultColorHex: UInt {
        switch self {
        case .demolition: return 0xF59E0B
        case .roughWork:  return 0x38BDF8
        case .materials:  return 0x6EE7B7
        case .finishing:  return 0x34D399
        case .furniture:  return 0xA78BFA
        case .custom:     return 0x10B981
        }
    }

    /// Default cost nature used to pre-fill new expenses for this section.
    var defaultCostType: CostType {
        switch self {
        case .demolition, .roughWork, .finishing: return .labor
        case .materials, .furniture, .custom:      return .materials
        }
    }
}

// MARK: - Payment status

enum PaymentStatus: String, Codable, CaseIterable, Identifiable {
    case paid, owed, prepaid

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .paid:    return "Paid"
        case .owed:    return "On Credit"
        case .prepaid: return "Prepaid"
        }
    }
    var icon: String {
        switch self {
        case .paid:    return "checkmark.seal.fill"
        case .owed:    return "clock.fill"
        case .prepaid: return "arrow.up.circle.fill"
        }
    }
    var color: Color {
        switch self {
        case .paid:    return Theme.primary
        case .owed:    return Theme.amber
        case .prepaid: return Theme.spending
        }
    }
}

// MARK: - Cost nature

enum CostType: String, Codable, CaseIterable, Identifiable {
    case materials, labor

    var id: String { rawValue }
    var displayName: String { self == .materials ? "Materials" : "Labor" }
    var icon: String { self == .materials ? "shippingbox.fill" : "person.2.fill" }
    var color: Color { self == .materials ? Theme.spending : Theme.primaryHi }
}

// MARK: - Project

struct Project: Codable, Equatable {
    var name: String
    var totalBudget: Double
    var contingencyPercent: Double   // 0...100
    var currencyCode: String
    var currencySymbol: String
    var startDate: Date
    var expectedDurationDays: Int

    static var blank: Project {
        Project(name: "My Renovation",
                totalBudget: 0,
                contingencyPercent: 10,
                currencyCode: "USD",
                currencySymbol: "$",
                startDate: Date(),
                expectedDurationDays: 90)
    }
}

// MARK: - Estimate section (budget line)

struct EstimateSection: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var kind: SectionKind
    var plannedAmount: Double
    var colorHex: UInt
    var order: Int

    var color: Color { Color(hex: colorHex) }
}

// MARK: - Expense

struct Expense: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var sectionID: UUID
    var amount: Double
    var date: Date
    var vendor: String
    var note: String
    var receiptPhotoName: String?
    var paymentStatus: PaymentStatus
    var costType: CostType
    var createdAt: Date = Date()
}

// MARK: - Persisted root

struct AppData: Codable {
    var project: Project
    var sections: [EstimateSection]
    var expenses: [Expense]
}

// MARK: - Budget status (drives beam color & bend)

enum BudgetStatus {
    case norm, spending, nearLimit, overrun

    var color: Color {
        switch self {
        case .norm:      return Theme.norm
        case .spending:  return Theme.spending
        case .nearLimit: return Theme.nearLimit
        case .overrun:   return Theme.overrun
        }
    }
    var label: String {
        switch self {
        case .norm:      return "On budget"
        case .spending:  return "Spending"
        case .nearLimit: return "Near limit"
        case .overrun:   return "Over budget"
        }
    }
    var icon: String {
        switch self {
        case .norm:      return "checkmark.circle.fill"
        case .spending:  return "chart.bar.fill"
        case .nearLimit: return "exclamationmark.triangle.fill"
        case .overrun:   return "arrow.down.circle.fill"
        }
    }
    var gradient: LinearGradient {
        switch self {
        case .norm:      return Theme.beamGradient
        case .spending:  return Theme.spendingGradient
        case .nearLimit: return Theme.warningGradient
        case .overrun:   return Theme.overrunGradient
        }
    }
}

// MARK: - Derived, non-persisted aggregates

/// One row of section roll-up used across Sections, Estimate vs Actual, etc.
struct SectionRollup: Identifiable {
    let id: UUID
    let section: EstimateSection
    let planned: Double
    let actual: Double
    var remaining: Double { planned - actual }
    var variance: Double { actual - planned }      // + = over plan
    var percent: Double { planned > 0 ? (actual / planned) * 100 : (actual > 0 ? 100 : 0) }
    var isOver: Bool { actual > planned }
    var status: BudgetStatus {
        if planned <= 0 { return actual > 0 ? .spending : .norm }
        let p = (actual / planned) * 100
        if p > 100 { return .overrun }
        if p >= 90 { return .nearLimit }
        if p >= 60 { return .spending }
        return .norm
    }
}

/// A single timeline entry derived from expenses.
struct HistoryEvent: Identifiable {
    enum Kind { case added, paid, overrun
        var icon: String {
            switch self {
            case .added:   return "plus.circle.fill"
            case .paid:    return "checkmark.seal.fill"
            case .overrun: return "exclamationmark.triangle.fill"
            }
        }
        var color: Color {
            switch self {
            case .added:   return Theme.spending
            case .paid:    return Theme.primary
            case .overrun: return Theme.red
            }
        }
    }
    let id: UUID
    let date: Date
    let kind: Kind
    let title: String
    let detail: String
    let amount: Double?
}

/// Point in the burn-down series.
struct BurnPoint: Identifiable {
    let id = UUID()
    let day: Int
    let spent: Double
}
