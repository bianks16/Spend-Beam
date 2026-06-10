//
//  ReportsView.swift
//  SpendBeam
//
//  (11) Burn-down chart, deviation and payment summaries, and working PDF / CSV
//  export via the system share sheet.
//

import SwiftUI
import UIKit

struct ReportsView: View {
    @EnvironmentObject var store: BudgetStore

    @State private var shareItems: [Any] = []
    @State private var showShare = false

    var body: some View {
        ScreenScaffold(title: "Reports", subtitle: "Burn-down & export", showBack: true) {

            CardView {
                SectionHeader(title: "Burn-down", subtitle: "Cumulative spend vs ideal pace",
                              systemImage: "chart.bar.fill")
                    .padding(.bottom, 10)
                BurnDownChart(points: store.burnDownSeries(),
                              budget: store.totalBudget,
                              durationDays: store.project.expectedDurationDays,
                              projected: store.projectedTotal,
                              lineColor: store.status.color)
                legendRow
            }

            CardView {
                SectionHeader(title: "Summary", systemImage: "list.bullet.rectangle")
                    .padding(.bottom, 8)
                InfoRow(label: "Total budget", value: store.money(store.totalBudget))
                InfoRow(label: "Total spent", value: store.money(store.totalSpent))
                InfoRow(label: "Remaining", value: store.money(store.remaining),
                        valueColor: store.remaining >= 0 ? Theme.primary : Theme.red)
                InfoRow(label: "Projected total", value: store.money(store.projectedTotal),
                        valueColor: store.isProjectedOver ? Theme.red : Theme.primary)
                Divider().background(Theme.border).padding(.vertical, 6)
                InfoRow(label: "Paid", value: store.money(store.totalPaid), valueColor: Theme.primary)
                InfoRow(label: "Owed", value: store.money(store.totalOwed), valueColor: Theme.amber)
                InfoRow(label: "Prepaid", value: store.money(store.totalPrepaid), valueColor: Theme.spending)
            }

            VStack(spacing: 10) {
                ActionButton(title: "Export PDF", systemImage: "doc.richtext") { exportPDF() }
                ActionButton(title: "Export CSV", systemImage: "doc.plaintext", kind: .secondary) { exportCSV() }
            }
        }
        .sheet(isPresented: $showShare) {
            ShareSheet(items: shareItems)
        }
    }

    private var legendRow: some View {
        HStack(spacing: 16) {
            legend("Actual", store.status.color)
            legend("Ideal pace", Theme.textInactive)
            legend("Budget", Theme.red)
        }
        .padding(.top, 10)
    }

    private func legend(_ label: String, _ color: Color) -> some View {
        HStack(spacing: 5) {
            Capsule().fill(color).frame(width: 14, height: 4)
            Text(label).font(Theme.caption(10)).foregroundColor(Theme.textSecondary)
        }
    }

    // MARK: - Export

    private func tempURL(_ name: String) -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(name)
    }

    private func exportCSV() {
        let url = tempURL("SpendBeam-Expenses.csv")
        do {
            try store.csvExport().data(using: .utf8)?.write(to: url, options: .atomic)
            shareItems = [url]
            showShare = true
        } catch { }
    }

    private func exportPDF() {
        guard let url = makePDF() else { return }
        shareItems = [url]
        showShare = true
    }

    private func makePDF() -> URL? {
        let pageW: CGFloat = 612, pageH: CGFloat = 792
        let margin: CGFloat = 40
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageW, height: pageH))
        let url = tempURL("SpendBeam-Report.pdf")

        func attr(_ size: CGFloat, _ weight: UIFont.Weight, _ color: UIColor) -> [NSAttributedString.Key: Any] {
            [.font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]
        }

        do {
            try renderer.writePDF(to: url) { ctx in
                ctx.beginPage()
                var y: CGFloat = margin

                func line(_ text: String, _ a: [NSAttributedString.Key: Any], gap: CGFloat = 20) {
                    (text as NSString).draw(at: CGPoint(x: margin, y: y), withAttributes: a)
                    y += gap
                }
                func row(_ left: String, _ right: String, _ rightColor: UIColor = .darkGray) {
                    (left as NSString).draw(at: CGPoint(x: margin, y: y), withAttributes: attr(12, .regular, .darkGray))
                    let rAttr = attr(12, .semibold, rightColor)
                    let size = (right as NSString).size(withAttributes: rAttr)
                    (right as NSString).draw(at: CGPoint(x: pageW - margin - size.width, y: y), withAttributes: rAttr)
                    y += 20
                }

                line("Spend Beam — Renovation Report", attr(22, .bold, .black), gap: 14)
                line(store.project.name, attr(13, .regular, .gray), gap: 26)

                line("Overview", attr(15, .semibold, .black), gap: 22)
                row("Total budget", store.money(store.totalBudget))
                row("Total spent", store.money(store.totalSpent))
                row("Remaining", store.money(store.remaining),
                    store.remaining >= 0 ? UIColor(hex: 0x10B981) : UIColor(hex: 0xDC2626))
                row("Projected total", store.money(store.projectedTotal),
                    store.isProjectedOver ? UIColor(hex: 0xDC2626) : UIColor(hex: 0x10B981))
                row("Overrun risk", Formatters.percent(store.overrunRisk * 100))
                y += 10

                line("Payments", attr(15, .semibold, .black), gap: 22)
                row("Paid", store.money(store.totalPaid))
                row("Owed", store.money(store.totalOwed))
                row("Prepaid", store.money(store.totalPrepaid))
                y += 10

                line("Sections", attr(15, .semibold, .black), gap: 22)
                for r in store.rollups {
                    row("\(r.section.name)  (plan \(store.money(r.planned)))",
                        "\(store.money(r.actual))  [\(Int(r.percent))%]",
                        r.isOver ? UIColor(hex: 0xDC2626) : .darkGray)
                }
            }
            return url
        } catch {
            return nil
        }
    }
}
