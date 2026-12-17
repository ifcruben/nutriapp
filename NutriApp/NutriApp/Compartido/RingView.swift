import SwiftUI

// Este archivo debe pertenecer a los targets de la app Y del widget.

struct RingView: View {
    let title: String
    let value: Double
    let goal: Double
    let unit: String
    let color: Color
    var size: CGFloat = 60

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                Circle().stroke(color.opacity(0.2), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: min(value / max(goal, 1), 1))
                    .stroke(color, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(Int(value))")
                    .font(.system(.footnote, design: .rounded).bold())
            }
            .frame(width: size, height: size)
            Text(title).font(.caption2.bold())
            Text("/ \(Int(goal))\(unit)").font(.caption2).foregroundStyle(.secondary)
        }
    }
}
