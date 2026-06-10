//
//  Charts.swift
//  SpendBeam
//
//  Lightweight custom charts drawn with Path/Shape (no third-party deps,
//  iOS 14 safe): the burn-down chart, a donut for materials vs labor, and a
//  diverging deviation bar for estimate-vs-actual.
//

import SwiftUI

// MARK: - Burn-down chart

struct BurnDownChart: View {
    let points: [BurnPoint]      // cumulative spend per day (day 0...N)
    let budget: Double
    let durationDays: Int
    var projected: Double = 0
    var lineColor: Color = Theme.primary

    private func x(_ day: Int, _ maxDay: Int, _ w: CGFloat) -> CGFloat {
        w * CGFloat(day) / CGFloat(max(maxDay, 1))
    }
    private func y(_ val: Double, _ maxY: Double, _ h: CGFloat) -> CGFloat {
        h - h * CGFloat(val / maxY)
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let maxDay = max(durationDays, points.last?.day ?? 1, 1)
            let peak = max(budget, points.map { $0.spent }.max() ?? 0, projected)
            let maxY = peak > 0 ? peak * 1.12 : 1

            ZStack {
                // Budget ceiling
                Path { p in
                    p.move(to: CGPoint(x: 0, y: y(budget, maxY, h)))
                    p.addLine(to: CGPoint(x: w, y: y(budget, maxY, h)))
                }
                .stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                .foregroundColor(Theme.red.opacity(0.7))

                // Ideal pace line (0 → budget over duration)
                Path { p in
                    p.move(to: CGPoint(x: 0, y: y(0, maxY, h)))
                    p.addLine(to: CGPoint(x: x(maxDay, maxDay, w), y: y(budget, maxY, h)))
                }
                .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [2, 5]))
                .foregroundColor(Theme.textInactive)

                if points.count > 1 {
                    // Area under actual
                    Path { p in
                        p.move(to: CGPoint(x: x(points[0].day, maxDay, w), y: y(0, maxY, h)))
                        for pt in points { p.addLine(to: CGPoint(x: x(pt.day, maxDay, w), y: y(pt.spent, maxY, h))) }
                        p.addLine(to: CGPoint(x: x(points[points.count - 1].day, maxDay, w), y: y(0, maxY, h)))
                        p.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [lineColor.opacity(0.28), lineColor.opacity(0.02)],
                                         startPoint: .top, endPoint: .bottom))

                    // Actual cumulative line
                    Path { p in
                        p.move(to: CGPoint(x: x(points[0].day, maxDay, w), y: y(points[0].spent, maxY, h)))
                        for pt in points.dropFirst() { p.addLine(to: CGPoint(x: x(pt.day, maxDay, w), y: y(pt.spent, maxY, h))) }
                    }
                    .stroke(lineColor, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                    // Head dot
                    if let last = points.last {
                        Circle().fill(lineColor)
                            .frame(width: 8, height: 8)
                            .position(x: x(last.day, maxDay, w), y: y(last.spent, maxY, h))
                    }
                }
            }
        }
        .frame(height: 170)
    }
}

// MARK: - Donut

struct DonutChart: View {
    struct Segment: Identifiable {
        let id = UUID()
        let value: Double
        let color: Color
        let label: String
    }

    let segments: [Segment]
    var lineWidth: CGFloat = 24
    var centerTitle: String = ""
    var centerSubtitle: String = ""

    private var total: Double { max(segments.reduce(0) { $0 + $1.value }, 0.0001) }

    var body: some View {
        ZStack {
            Circle().stroke(Theme.bgDeep, lineWidth: lineWidth)

            ForEach(Array(cumulative().enumerated()), id: \.offset) { _, item in
                Circle()
                    .trim(from: item.start, to: item.end)
                    .stroke(item.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }

            VStack(spacing: 2) {
                Text(centerTitle).font(Theme.mono(18)).foregroundColor(Theme.textPrimary)
                Text(centerSubtitle).font(Theme.caption(11)).foregroundColor(Theme.textSecondary)
            }
        }
        .padding(lineWidth / 2)
    }

    private func cumulative() -> [(start: CGFloat, end: CGFloat, color: Color)] {
        var result: [(CGFloat, CGFloat, Color)] = []
        var running: Double = 0
        for s in segments where s.value > 0 {
            let start = CGFloat(running / total)
            running += s.value
            let end = CGFloat(running / total)
            result.append((start, end, s.color))
        }
        return result
    }
}

// MARK: - Deviation bar (diverging)

/// `variance` is signed: positive = over plan (red, grows right),
/// negative = under plan (green, grows left). `scale` normalises width.
struct DeviationBar: View {
    let variance: Double
    let scale: Double          // max abs variance across the set (for normalisation)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let half = w / 2
            let frac = scale > 0 ? CGFloat(min(abs(variance) / scale, 1)) : 0
            let barW = frac * half
            ZStack(alignment: .center) {
                Capsule().fill(Theme.bgDeep).frame(height: 10)
                Rectangle().fill(Theme.border).frame(width: 1, height: 16)   // zero line
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                        .frame(width: variance < 0 ? half - barW : half)
                    Capsule()
                        .fill(variance > 0 ? Theme.overrunGradient : Theme.beamGradient)
                        .frame(width: barW, height: 10)
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(height: 16)
    }
}
