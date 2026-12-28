import DesignSystem
import Domain
import SwiftUI

/// When reminders come, and which one is next. The next one follows every choice, so the owner sees what it does.
struct ReminderCard: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Text("Reminders").font(.cardTitle).accessibilityAddTraits(.isHeader)
            status
            if app.remindersAreOff { TurnOnReminders() }
            VStack(alignment: .leading, spacing: Space.s3) {
                question(Text("First reminder"), detail: Text("This many days before something is due, so there is time to book."))
                Choices(ReminderSettings.leads, chosen: app.settings.reminders.leadDays, narrowest: 68) { Text("\($0) days") } choose: { days in
                    app.change { $0.reminders.choose(lead: days, today: app.today) }
                }
                Text("Then one the day before, one on the day, and one every week until it is recorded.").font(.detail).foregroundStyle(Color.textQuiet)
            }
            Beside {
                question(Text("Time of day"), detail: nil).frame(maxWidth: .infinity, alignment: .leading)
                hours
            }
            if app.permission == .on {
                VStack(alignment: .leading, spacing: Space.s1) {
                    Text("Sound, banners and turning reminders off are in the phone’s own settings, under Notifications.").font(.detail).foregroundStyle(Color.textQuiet)
                    PhoneSettingsButton(kind: .quiet)
                }
            }
        }
        .card()
    }

    @ViewBuilder private var status: some View {
        if app.remindersAreOff {
            Labelled(badge: SymbolBadge("bell.slash", color: .ink, fill: .inkSoft)) {
                Text("Reminders are off").font(.rowTitle)
                (app.permission == .notAsked ? Text("The phone will not tell you when something is due.") : Text("You can turn them on in the phone’s settings, under Notifications."))
                    .font(.detail).foregroundStyle(Color.textQuiet)
            }
            .accessibilityElement(children: .combine)
        } else if app.permission == .on {
            Labelled(badge: SymbolBadge("bell.fill", color: .ink, fill: .inkSoft)) {
                if let next = app.nextReminder {
                    Text("Next: \(next.day.visit) at \(app.usualHour)").font(.rowTitle)
                    Text(verbatim: next.notice(hour: app.settings.reminders.hour) { _ in nil }.title).font(.detail).foregroundStyle(Color.textQuiet)
                } else {
                    Text("Reminders are on").font(.rowTitle)
                    Text("None is waiting, because nothing has a next date.").font(.detail).foregroundStyle(Color.textQuiet)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func question(_ title: Text, detail: Text?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            title.font(.rowTitle)
            detail?.font(.detail).foregroundStyle(Color.textQuiet)
        }
    }

    private var hours: some View {
        MenuChip("Time of day", chosen: app.usualHour) {
            Picker("Time of day", selection: Binding { app.settings.reminders.hour } set: { hour in app.change { $0.reminders.choose(hour: hour) } }) {
                ForEach(0..<24, id: \.self) { Text(verbatim: ReminderSettings.words(for: $0)).tag($0) }
            }
        }
    }
}

/// The phone asks only once. After a no, only its own settings can change it.
struct TurnOnReminders: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        if app.permission == .notAsked {
            Button("Turn on reminders") { Task { await app.answerOffer(turnOn: true) } }.buttonStyle(.wide(.second))
        } else {
            PhoneSettingsButton(kind: .second)
        }
    }
}

struct PhoneSettingsButton: View {
    let kind: WideButtonStyle.Kind
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button("Open the phone’s settings") { if let url = PhoneSettings.notifications { openURL(url) } }.buttonStyle(.wide(kind))
    }
}
