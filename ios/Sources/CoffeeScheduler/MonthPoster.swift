import CoffeeCore
import SwiftUI

/// The month as a poster to share: a roomier grid than the Schedule
/// screen's, with each bag's name and roaster on its bar, in small type on
/// a bar only a day wide.
struct MonthPosterPicture: View {
    @Environment(AppModel.self) private var model
    /// First of the month.
    let month: String

    var body: some View {
        let events = MonthGrid.joined(
            CalendarSpans.events(schedule: model.schedule, skipRanges: model.skipRanges, overrides: model.consumptionOverrides)
        )
        let poster = MonthLabels.layout(events: events, month: month)
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                ForEach(Array(MonthGrid.weekdayLetters.enumerated()), id: \.offset) { _, letter in
                    Text(letter).frame(maxWidth: .infinity)
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.text3)
            .padding(.vertical, 8)
            ForEach(poster.weeks, id: \.monday) { week in
                Theme.weekLine.frame(height: 1)
                PosterWeek(week: week, month: month)
            }
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.cardRadius))
    }
}

private struct PosterWeek: View {
    @Environment(AppModel.self) private var model
    let week: MonthLabels.Week
    let month: String

    private static let dateHeight: CGFloat = 24
    private static let barHeight: CGFloat = 36
    private static let laneHeight: CGFloat = 40

    var body: some View {
        let lanes = max(1, (week.bars.map(\.segment.lane).max() ?? -1) + 1)
        GeometryReader { geometry in
            let column = geometry.size.width / 7
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { offset in
                        dateLabel(DateUtils.addDays(week.monday, offset)).frame(width: column, height: Self.dateHeight)
                    }
                }
                ForEach(week.bars, id: \.self) { bar in
                    let segment = bar.segment
                    let lead: CGFloat = segment.isStart ? 2 : 0
                    let trail: CGFloat = segment.isEnd ? 2 : 0
                    PosterBar(bar: bar, color: color(segment.event))
                        .frame(
                            width: max(0, column * CGFloat(segment.endColumn - segment.startColumn + 1) - lead - trail),
                            height: Self.barHeight
                        )
                        .offset(
                            x: column * CGFloat(segment.startColumn) + lead,
                            y: Self.dateHeight + CGFloat(segment.lane) * Self.laneHeight)
                }
            }
        }
        .frame(height: Self.dateHeight + CGFloat(lanes) * Self.laneHeight + 4)
    }

    private func color(_ event: CalendarEvent) -> Color {
        if case .bean(_, let roaster) = event.kind { return model.rail(roaster) }
        return Theme.dim
    }

    private func dateLabel(_ date: String) -> some View {
        Text(Format.dayNumber(date))
            .font(.system(size: 14, weight: .medium))
            .monospacedDigit()
            .foregroundStyle(DateUtils.firstOfMonth(date) == month ? Theme.text2 : Theme.dim)
    }
}

/// One bar: the bag over its roaster.
private struct PosterBar: View {
    let bar: MonthLabels.Bar
    let color: Color

    var body: some View {
        let shape = BarLook.shape(bar.segment, radius: 7)
        // Solid even for days to come, so a month shared at its start is all colour
        let look = BarLook(bar.segment.event, color: color, isStart: bar.segment.isStart, fillsProjected: true)
        label(look)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(shape.fill(look.fill))
            .overlay(shape.strokeBorder(look.stroke, style: look.isDashed ? Theme.dash : StrokeStyle(lineWidth: 1)))
    }

    @ViewBuilder
    private func label(_ look: BarLook) -> some View {
        switch bar.label {
        case .blank:
            // Not EmptyView, which would drop the bar's fill and outline with it
            Color.clear
        case .compact(let title, let subtitle):
            CompactLabel(title: title, subtitle: subtitle).foregroundStyle(look.text)
        case .text(let title, let subtitle):
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.system(size: 13, weight: .semibold))
                if let subtitle {
                    Text(subtitle).font(.system(size: 11, weight: .medium)).opacity(0.75)
                }
            }
            .lineLimit(1)
            .foregroundStyle(look.text)
            .padding(.horizontal, 7)
        }
    }
}

/// A day-wide bar's label: the name on one line with the roaster under it
/// when the name fits, otherwise the name alone over up to three lines.
private struct CompactLabel: View {
    let title: String
    let subtitle: String?

    var body: some View {
        ViewThatFits(in: .horizontal) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.system(size: 10, weight: .semibold)).lineLimit(1)
                if let subtitle {
                    // Cut short rather than counted, so only the name decides the fit
                    Text(subtitle)
                        .font(.system(size: 9, weight: .medium))
                        .lineLimit(1)
                        .opacity(0.75)
                        .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity, alignment: .leading)
                }
            }
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .lineLimit(3)
                .minimumScaleFactor(0.8)
                .lineSpacing(-1)
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
    }
}
