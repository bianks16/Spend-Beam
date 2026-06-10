//
//  BeamMetaphor.swift
//  SpendBeam
//
//  The app's signature visual: a horizontal load-bearing "budget beam".
//  It fills left→right as money is spent, the fill colour walks green→amber→red
//  with status, and once spend passes the budget mark the beam visibly sags
//  (parabolic deflection) under the overrun. Reused full-size on the Beam screen,
//  in the forecast (as a ghost projection), and as mini-beams per section.
//

import SwiftUI

// MARK: - Shapes

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// A horizontal plank whose centreline sags by `deflection` points at the middle.
struct BeamPlankShape: Shape {
    var deflection: CGFloat
    var thickness: CGFloat

    var animatableData: CGFloat {
        get { deflection }
        set { deflection = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let centerY = rect.midY
        let topY = centerY - thickness / 2
        let botY = centerY + thickness / 2
        // Quadratic control offset of 2*d puts the curve's midpoint at depth d.
        p.move(to: CGPoint(x: 0, y: topY))
        p.addQuadCurve(to: CGPoint(x: w, y: topY), control: CGPoint(x: w / 2, y: topY + 2 * deflection))
        p.addLine(to: CGPoint(x: w, y: botY))
        p.addQuadCurve(to: CGPoint(x: 0, y: botY), control: CGPoint(x: w / 2, y: botY + 2 * deflection))
        p.closeSubpath()
        return p
    }
}

struct CoinView: View {
    var size: CGFloat = 18
    var body: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Color(hex: 0xFFE9A8), Color(hex: 0xF5B731)],
                                         startPoint: .top, endPoint: .bottom))
            Circle().stroke(Color(hex: 0xC98A14), lineWidth: 1)
            Text("$").font(.system(size: size * 0.55, weight: .heavy, design: .rounded))
                .foregroundColor(Color(hex: 0x7A5208))
        }
        .frame(width: size, height: size)
        .shadow(color: Theme.shadow, radius: 2, x: 0, y: 1)
    }
}

// MARK: - The Beam

struct BeamView: View {
    /// Spend as a fraction of beam capacity (0...1 for fill; clamps visually).
    var fillFraction: Double
    /// Where the base budget sits along the beam (0...1). A line is drawn here.
    var budgetMark: Double
    /// 0 = level, up to ~1.4 = fully sagging under overrun.
    var overrunRatio: Double
    var status: BudgetStatus
    var thickness: CGFloat = 28
    var showSupports: Bool = true
    var showCoins: Bool = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let deflection = CGFloat(min(max(overrunRatio, 0), 1.4)) * (h * 0.26)
            let fillW = CGFloat(max(0, min(fillFraction, 1))) * w
            let plank = BeamPlankShape(deflection: deflection, thickness: thickness)

            ZStack {
                // Supports under each end
                if showSupports {
                    let baseY = h / 2 + thickness / 2 + 2
                    Triangle()
                        .fill(Theme.border)
                        .frame(width: 18, height: 16)
                        .position(x: 16, y: baseY + 8)
                    Triangle()
                        .fill(Theme.border)
                        .frame(width: 18, height: 16)
                        .position(x: w - 16, y: baseY + 8)
                }

                // Empty track
                plank.fill(Theme.bgDeep)

                // Reserve / buffer zone (everything right of the budget mark)
                if budgetMark < 1 {
                    plank
                        .fill(Theme.amber.opacity(0.16))
                        .mask(
                            HStack(spacing: 0) {
                                Spacer(minLength: 0)
                                Rectangle().frame(width: (1 - CGFloat(budgetMark)) * w)
                            }
                        )
                }

                // The load fill
                plank
                    .fill(status.gradient)
                    .mask(
                        HStack(spacing: 0) {
                            Rectangle().frame(width: fillW)
                            Spacer(minLength: 0)
                        }
                    )

                // Outline
                plank.stroke(status == .overrun ? Theme.red.opacity(0.7) : Theme.border, lineWidth: 1.5)

                // Budget mark line
                if budgetMark > 0.02 && budgetMark < 0.99 {
                    let x = CGFloat(budgetMark) * w
                    let dipAtMark = 2 * deflection * (CGFloat(budgetMark) * (1 - CGFloat(budgetMark))) * 2
                    Rectangle()
                        .fill(Theme.textPrimary.opacity(0.6))
                        .frame(width: 1.5, height: thickness + 12)
                        .position(x: x, y: h / 2 + dipAtMark)
                }

                // Resting coins along the load
                if showCoins && fillW > 24 {
                    let count = max(1, Int(fillFraction * 5))
                    ForEach(0..<count, id: \.self) { i in
                        let t = CGFloat(i + 1) / CGFloat(count + 1)
                        let cx = t * fillW
                        let dip = 2 * deflection * (t * (1 - t)) * 2
                        CoinView(size: 16)
                            .position(x: cx, y: h / 2 - thickness / 2 - 6 + dip)
                    }
                }
            }
            .animation(.spring(response: 0.6, dampingFraction: 0.7), value: overrunRatio)
            .animation(.spring(response: 0.6, dampingFraction: 0.8), value: fillFraction)
        }
        .glow(status == .overrun ? Theme.overrunGlow : Theme.greenGlow, radius: 16)
    }
}

// MARK: - Beam display math on the store

extension BudgetStore {
    /// Full beam length = budget + contingency buffer (so the reserve is visible).
    var beamCapacity: Double { hardLimit > 0 ? hardLimit : max(totalSpent, 1) }
    var beamFillFraction: Double { beamCapacity > 0 ? totalSpent / beamCapacity : 0 }
    var beamBudgetMark: Double { beamCapacity > 0 ? min(totalBudget / beamCapacity, 1) : 1 }
}

/// Convenience to drive a mini-beam from a section roll-up.
extension SectionRollup {
    var beamCapacity: Double { max(planned, actual, 1) }
    var beamFillFraction: Double { actual / beamCapacity }
    var beamBudgetMark: Double { planned > 0 ? min(planned / beamCapacity, 1) : 1 }
    var beamOverrunRatio: Double {
        guard actual > planned, planned > 0 else { return 0 }
        return min((actual - planned) / planned, 1.4)
    }
}
