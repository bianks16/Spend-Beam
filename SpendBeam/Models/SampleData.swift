//
//  SampleData.swift
//  SpendBeam
//
//  Demo dataset used on very first launch (before onboarding) and when the user
//  skips onboarding, so the beam metaphor is immediately alive. Completing
//  onboarding replaces the project + sections and starts expenses fresh.
//

import Foundation

enum SampleData {

    static func make() -> AppData {
        let start = Calendar.current.date(byAdding: .day, value: -24, to: Date()) ?? Date()

        var project = Project.blank
        project.name = "Apartment Remodel"
        project.totalBudget = 28_000
        project.contingencyPercent = 12
        project.currencyCode = "USD"
        project.currencySymbol = "$"
        project.startDate = start
        project.expectedDurationDays = 75

        let sections: [EstimateSection] = [
            EstimateSection(name: "Demolition", kind: .demolition, plannedAmount: 3_000,  colorHex: SectionKind.demolition.defaultColorHex, order: 0),
            EstimateSection(name: "Rough Work", kind: .roughWork,  plannedAmount: 6_500,  colorHex: SectionKind.roughWork.defaultColorHex,  order: 1),
            EstimateSection(name: "Materials",  kind: .materials,  plannedAmount: 8_000,  colorHex: SectionKind.materials.defaultColorHex,  order: 2),
            EstimateSection(name: "Finishing",  kind: .finishing,  plannedAmount: 7_000,  colorHex: SectionKind.finishing.defaultColorHex,  order: 3),
            EstimateSection(name: "Furniture",  kind: .furniture,  plannedAmount: 3_500,  colorHex: SectionKind.furniture.defaultColorHex,  order: 4)
        ]

        func day(_ ago: Int) -> Date {
            Calendar.current.date(byAdding: .day, value: -ago, to: Date()) ?? Date()
        }

        let demo = sections[0].id
        let rough = sections[1].id
        let mats = sections[2].id
        let finish = sections[3].id

        let expenses: [Expense] = [
            Expense(sectionID: demo,  amount: 1_200, date: day(22), vendor: "DemoCrew Ltd",   note: "Wall removal",        receiptPhotoName: nil, paymentStatus: .paid,    costType: .labor),
            Expense(sectionID: demo,  amount: 2_100, date: day(20), vendor: "DemoCrew Ltd",   note: "Debris haul-away",    receiptPhotoName: nil, paymentStatus: .paid,    costType: .labor),
            Expense(sectionID: rough, amount: 2_800, date: day(17), vendor: "Volt Electric",  note: "Rewire kitchen",      receiptPhotoName: nil, paymentStatus: .paid,    costType: .labor),
            Expense(sectionID: rough, amount: 1_950, date: day(14), vendor: "AquaPlumb",      note: "New supply lines",    receiptPhotoName: nil, paymentStatus: .owed,    costType: .labor),
            Expense(sectionID: mats,  amount: 3_400, date: day(11), vendor: "BuildDepot",     note: "Tile + cement",       receiptPhotoName: nil, paymentStatus: .paid,    costType: .materials),
            Expense(sectionID: mats,  amount: 1_250, date: day(7),  vendor: "BuildDepot",     note: "Paint & primer",      receiptPhotoName: nil, paymentStatus: .paid,    costType: .materials),
            Expense(sectionID: finish, amount: 900,  date: day(4),  vendor: "FinishPro",      note: "Trim labor deposit",  receiptPhotoName: nil, paymentStatus: .prepaid, costType: .labor),
            Expense(sectionID: finish, amount: 1_600, date: day(2), vendor: "FloorWorks",     note: "Engineered flooring", receiptPhotoName: nil, paymentStatus: .owed,    costType: .materials)
        ]

        return AppData(project: project, sections: sections, expenses: expenses)
    }

    /// Empty project used by Settings → Reset.
    static func empty() -> AppData {
        AppData(project: .blank, sections: [], expenses: [])
    }
}
