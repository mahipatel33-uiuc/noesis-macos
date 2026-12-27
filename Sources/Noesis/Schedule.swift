import SwiftUI
import EventKit
import UserNotifications

struct DeadlineActions:View {
    @Environment(Study.self) var s
    let event:Deadline
    @State var status = ""
    @State var add = false
    @State var busy = false
    static func cancel(_ id:UUID) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers:[id.uuidString])
        center.removeDeliveredNotifications(withIdentifiers:[id.uuidString])
    }
    func remind() async throws {
        let center = UNUserNotificationCenter.current()
        guard try await center.requestAuthorization(options:[.alert]) else { throw StorageIssue("Notifications are off. Check System Settings.") }
        let time = event.date.addingTimeInterval(-3600)
        guard time > Date() else { throw StorageIssue("Choose a deadline more than an hour away.") }
        let content = UNMutableNotificationContent()
        content.title = "Upcoming course deadline"
        content.body = "An assessment is due in one hour. Open NOESIS for details."
        let components = Calendar.current.dateComponents([.year,.month,.day,.hour,.minute,.second],from:time)
        try await center.add(UNNotificationRequest(identifier:event.id.uuidString,content:content,trigger:UNCalendarNotificationTrigger(dateMatching:components,repeats:false)))
        status = "Reminder scheduled for "+time.formatted()
    }
    func calendar() async throws {
        let store = EKEventStore()
        guard try await store.requestWriteOnlyAccessToEvents(),let calendar = store.defaultCalendarForNewEvents else { throw StorageIssue("Calendar access or a default calendar is unavailable.") }
        let item = EKEvent(eventStore:store)
        item.calendar = calendar
        item.title = event.title
        item.startDate = event.date
        item.endDate = event.date.addingTimeInterval(900)
        try store.save(item,span:.thisEvent)
        status = "Added to Calendar. Changes in NOESIS will not update that copy."
    }
    func run(_ action:@escaping () async throws -> Void) {
        busy = true
        Task {
            defer { busy = false }
            do { try await action() } catch { status = error.localizedDescription }
        }
    }
    var body:some View {
        OceanGlassCard {
            Button { s.sheet = .event(event) } label: {
                Label("\(event.title) · \(event.kind) · \(event.date.formatted())",systemImage:event.done ? "checkmark.circle" : "calendar")
            }
            if !event.done {
                HStack {
                    Button("Remind one hour before") { run(remind) }
                    Button("Cancel reminder") { Self.cancel(event.id); status = "Reminder removed" }
                    Button("Add to Calendar…") { add = true }
                }.disabled(busy)
                Text("Editing a deadline clears its reminder.").font(.caption)
            }
            if status.filled { Text(status).foregroundStyle(Color.sea) }
        }.alert("Copy this deadline to the default calendar?",isPresented:$add) {
            Button("Cancel",role:.cancel) {}
            Button("Add copy") { run(calendar) }
        } message: { Text(event.title+" · "+event.date.formatted()+". This calendar may sync or be shared. Each click adds a separate event.") }
    }
}
struct Availability:Codable,Equatable {
    var start = 17*60
    var length = 60
    func window(on day:Date,now:Date) -> (Date,Int) {
        let cal = Calendar.current
        let origin = cal.startOfDay(for:day)
        let open = cal.date(bySettingHour:start/60,minute:start%60,second:0,of:origin) ?? origin
        let close = min(cal.date(byAdding:.day,value:1,to:origin)!,open.addingTimeInterval(Double(length)*60))
        let actual = max(open,now)
        return (actual,max(0,Int(close.timeIntervalSince(actual)/60)))
    }
}
struct Slot:Identifiable {
    let topic:Topic
    let time:Date
    var id:UUID { topic.id }
}
extension Library {
    func windows(_ weekday:Int,fallback:Availability)->[Availability] {
        let raw = periods?[weekday] ?? [availability?[weekday] ?? fallback]
        var clean:[Availability] = []
        for w in raw.sorted(by:{$0.start<$1.start}) where (0..<1440).contains(w.start) && w.length>0 {
            let end = w.start+min(1440-w.start,w.length)
            if let last = clean.last,last.start+last.length>=w.start {
                clean[clean.count-1].length = max(last.length,end-last.start)
            } else { clean.append(Availability(start:w.start,length:end-w.start)) }
        }
        return clean
    }
    func slots(date:Date,minutes:Int,energy:Int,rest:Int) -> [[Slot]] {
        var used = Set<UUID>(), next = date
        let cal = Calendar.current
        return (0..<7).map { offset in
            let day = cal.date(byAdding:.day,value:offset,to:date)!
            let weekday = cal.component(.weekday,from:day)
            let fallback = Availability(start:offset == 0 ? min(1439,cal.component(.hour,from:date)*60+cal.component(.minute,from:date)+1) : 17*60,length:minutes)
            var result:[Slot] = []
            for period in windows(weekday,fallback:fallback) {
                var (time,left) = period.window(on:day,now:next)
                if left<=0 || used.count==topics.count { continue }
                for t in ranked(at:time,energy:energy) where !used.contains(t.id) && t.minutes>0 && t.minutes<=left {
                    result.append(Slot(topic:t,time:time)); used.insert(t.id)
                    let duration = t.minutes+max(rest,0)
                    time = time.addingTimeInterval(Double(duration)*60); left -= duration
                    next = time
                }
            }
            return result
        }
    }
}
struct Windows:View {
    @Environment(Study.self) var s
    let minutes:Int
    @State var weekday = Calendar.current.component(.weekday,from:Date())
    @State var hour = 17
    @State var minute = 0
    @State var length = 60
    var custom:Bool { s.library.periods?[weekday] != nil || s.library.availability?[weekday] != nil }
    var saved:[Availability] { s.library.windows(weekday,fallback:Availability(length:0)) }
    func set(_ periods:[Availability]?) {
        var map = s.library.periods ?? [:]
        map[weekday] = periods
        s.library.availability?[weekday] = nil
        s.library.periods = map
    }
    func clock(_ value:Int)->String { String(format:"%02d:%02d",value/60,value%60) }
    var body:some View {
        DisclosureGroup("Set recurring free time by weekday") {
            Picker("Weekday",selection:$weekday) {
                ForEach(1...7,id:\.self) { Text(Calendar.current.weekdaySymbols[$0-1]).tag($0) }
            }
            let saved = self.saved
            if saved.isEmpty { Text(custom ? "Day off":"Daily budget · next minute today, 17:00 on future days") }
            ForEach(saved.indices,id:\.self) { i in
                let w = saved[i]
                HStack {
                    Text(clock(w.start)+" – "+clock(w.start+w.length)).monospacedDigit()
                    Button("Copy settings") { hour = w.start/60; minute = w.start%60; length = w.length }
                    Button("Remove") { var rows = saved; rows.remove(at:i); set(rows) }
                        .accessibilityLabel("Remove period at "+clock(w.start))
                }
            }
            HStack {
                Stepper("Hour \(hour)",value:$hour,in:0...23)
                Stepper("Minute \(minute)",value:$minute,in:0...59)
                TextField("Minutes",value:$length,format:.number).frame(width:130)
            }
            HStack {
                Button("Add period") { set(saved+[Availability(start:hour*60+minute,length:length)]) }
                    .disabled(length<1 || length>1440-hour*60-minute)
                Button("Day off") { set([]) }
                Button("Use daily budget") { set(nil) }
            }
            Text("Periods replace the default budget. Overlaps merge. End by midnight. To move a period, copy its settings, remove it and add the new time.").font(.caption)
        }
    }
}
