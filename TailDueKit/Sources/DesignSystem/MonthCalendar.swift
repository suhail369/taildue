import SwiftUI

#if canImport(UIKit)
/// The phone's own calendar page. No day is chosen until the owner taps one, and days outside the range are grey.
/// A date wheel is not safe here: turned to a day outside the range, it springs back and reports that day as the answer.
public struct MonthCalendar: UIViewRepresentable {
    let chosen: DateComponents?
    let range: ClosedRange<Date>
    /// The month to open when nothing is chosen yet.
    let start: DateComponents
    let calendar: Calendar
    let choose: (DateComponents) -> Void

    public init(chosen: DateComponents?, range: ClosedRange<Date>, start: DateComponents, calendar: Calendar, choose: @escaping (DateComponents) -> Void) {
        (self.chosen, self.range, self.start, self.calendar, self.choose) = (chosen, range, start, calendar, choose)
    }

    public func makeUIView(context: Context) -> UICalendarView {
        let view = UICalendarView()
        view.calendar = calendar
        view.locale = calendar.locale ?? .autoupdatingCurrent
        view.fontDesign = .rounded
        view.tintColor = UIColor(Color.ink)
        view.availableDateRange = DateInterval(start: range.lowerBound, end: range.upperBound)
        view.visibleDateComponents = chosen ?? start
        view.selectionBehavior = UICalendarSelectionSingleDate(delegate: context.coordinator)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return view
    }

    public func updateUIView(_ view: UICalendarView, context: Context) {
        context.coordinator.choose = choose
        guard let selection = view.selectionBehavior as? UICalendarSelectionSingleDate, !isSame(selection.selectedDate, chosen) else { return }
        selection.setSelected(chosen, animated: false)
    }

    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: UICalendarView, context: Context) -> CGSize? {
        guard let width = proposal.width, width > 0, width.isFinite else { return nil }
        let fitting = uiView.systemLayoutSizeFitting(CGSize(width: width, height: 0), withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
        return CGSize(width: width, height: fitting.height)
    }

    public func makeCoordinator() -> Coordinator { Coordinator(choose: choose) }

    private func isSame(_ one: DateComponents?, _ other: DateComponents?) -> Bool {
        one?.year == other?.year && one?.month == other?.month && one?.day == other?.day
    }

    public final class Coordinator: NSObject, UICalendarSelectionSingleDateDelegate {
        var choose: (DateComponents) -> Void

        init(choose: @escaping (DateComponents) -> Void) { self.choose = choose }

        public func dateSelection(_ selection: UICalendarSelectionSingleDate, didSelectDate day: DateComponents?) {
            if let day { choose(day) }
        }
    }
}
#else
/// The package also builds on a Mac, so its tests can run without a simulator. No screen is shown there.
public struct MonthCalendar: View {
    public init(chosen: DateComponents?, range: ClosedRange<Date>, start: DateComponents, calendar: Calendar, choose: @escaping (DateComponents) -> Void) {}
    public var body: some View { EmptyView() }
}
#endif
