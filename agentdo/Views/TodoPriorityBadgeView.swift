import SwiftUI

struct TodoPriorityBadgeView: View {
    let priority: TodoPriority
    var size: CGFloat = 18
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        priorityIcon
            .frame(width: size, height: size, alignment: .center)
            .accessibilityLabel(priority.rawValue)
            .help(priority.rawValue)
    }

    @ViewBuilder
    private var priorityIcon: some View {
        switch priority {
        case .p0:
            ZStack {
                RoundedRectangle(cornerRadius: glyphSize * 0.27, style: .continuous)
                    .fill(inactiveColor)
                    .frame(width: glyphSize, height: glyphSize)

                VStack(spacing: max(glyphSize * 0.08, 1)) {
                    Capsule(style: .continuous)
                        .fill(activeColor)
                        .frame(width: max(glyphSize * 0.12, 1.4), height: glyphSize * 0.42)

                    Circle()
                        .fill(activeColor)
                        .frame(width: glyphSize * 0.12, height: glyphSize * 0.12)
                }
                .frame(width: glyphSize, height: glyphSize, alignment: .center)
            }
            .frame(width: glyphSize, height: glyphSize, alignment: .center)

        case .p1:
            priorityBars(activeCount: 3)

        case .p2:
            priorityBars(activeCount: 2)

        case .p3:
            priorityBars(activeCount: 1)
        }
    }

    private func priorityBars(activeCount: Int) -> some View {
        ZStack(alignment: .bottomLeading) {
            ForEach(0..<3, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1.1, style: .continuous)
                    .fill(index < activeCount ? activeColor : inactiveColor)
                    .frame(width: barWidth, height: CGFloat(5 + index * 3) * scale)
                    .offset(x: CGFloat(index) * (barWidth + barGap))
            }
        }
        .frame(width: glyphSize, height: glyphSize, alignment: .bottomLeading)
    }

    private var glyphSize: CGFloat {
        size * 0.72
    }

    private var scale: CGFloat {
        glyphSize / 13
    }

    private var barWidth: CGFloat {
        max(2 * scale, 1.4)
    }

    private var barGap: CGFloat {
        2.2 * scale
    }

    private var activeColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.62) : Color.black.opacity(0.58)
    }

    private var inactiveColor: Color {
        colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.09)
    }
}
