import SwiftUI
import WidgetKit

struct Day:TimelineEntry { var date:Date }
struct Days:TimelineProvider {
    func placeholder(in context:Context) -> Day { Day(date:Date()) }
    func getSnapshot(in context:Context,completion:@escaping(Day)->Void) { completion(placeholder(in:context)) }
    func getTimeline(in context:Context,completion:@escaping(Timeline<Day>)->Void) {
        let now = Date()
        let next = Calendar.current.date(byAdding:.day,value:1,to:Calendar.current.startOfDay(for:now))!
        completion(Timeline(entries:[Day(date:now)],policy:.after(next)))
    }
}
struct QuickStudy:View {
    let day:Day
    @Environment(\.widgetFamily) var family
    var body:some View {
        VStack(alignment:.leading) {
            Label("N O E S I S",systemImage:"water.waves").font(.caption.bold()).foregroundStyle(.mint)
            Text(day.date,format:.dateTime.weekday(.wide).month(.abbreviated).day()).font(.system(.headline,design:.serif))
            Spacer()
            if family == .systemMedium {
                HStack {
                    Link("Learn",destination:URL(string:"noesis-study://learn")!)
                    Spacer()
                    Link("Practice",destination:URL(string:"noesis-study://practice")!)
                    Spacer()
                    Link("Review",destination:URL(string:"noesis-study://review")!)
                }.font(.headline).foregroundStyle(.cyan)
            } else {
                Label("Review",systemImage:"book").foregroundStyle(.cyan)
            }
        }.frame(maxWidth:.infinity,alignment:.leading).foregroundStyle(.white)
        .containerBackground(Color(red:0.03,green:0.09,blue:0.17),for:.widget)
        .widgetURL(URL(string:"noesis-study://review"))
    }
}
@main struct StudyWidget:Widget {
    var body:some WidgetConfiguration {
        StaticConfiguration(kind:"local.noesis.study.quick",provider:Days()) { QuickStudy(day:$0) }
            .configurationDisplayName("NOESIS shortcuts").description("Open a study workspace without displaying personal records.")
            .supportedFamilies([.systemSmall,.systemMedium])
    }
}
