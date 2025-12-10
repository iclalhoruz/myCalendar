import WidgetKit
import SwiftUI
import EventKit
import AppIntents

// --- 1. AYARLAR ---
// Takvim adını buraya yaz (Büyük/küçük harf duyarlı)
let izinVerilenTakvimler: [String] = ["Deadline"]

// --- 2. HAFIZA VE INTENTLER ---
struct WidgetStorage {
    static var monthOffset: Int {
        get { UserDefaults.standard.integer(forKey: "currentMonthOffset") }
        set { UserDefaults.standard.set(newValue, forKey: "currentMonthOffset") }
    }
}

struct NextMonthIntent: AppIntent {
    static var title: LocalizedStringResource = "Sonraki Ay"
    func perform() async throws -> some IntentResult {
        WidgetStorage.monthOffset += 1
        return .result()
    }
}

struct PrevMonthIntent: AppIntent {
    static var title: LocalizedStringResource = "Önceki Ay"
    func perform() async throws -> some IntentResult {
        WidgetStorage.monthOffset -= 1
        return .result()
    }
}

// --- 3. PROVIDER (AKILLI VERİ MERKEZİ) ---
struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(date: Date(), upcomingEvents: [], allEventsInMonthCount: 0, nextEvent: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        completion(SimpleEntry(date: Date(), upcomingEvents: [], allEventsInMonthCount: 0, nextEvent: nil))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> ()) {
        let store = EKEventStore()
        let offset = WidgetStorage.monthOffset
        
        // Seçilen Ayı Hesapla
        var components = Calendar.current.dateComponents([.year, .month], from: Date())
        components.day = 1
        let startOfCurrentMonth = Calendar.current.date(from: components)!
        let selectedDate = Calendar.current.date(byAdding: .month, value: offset, to: startOfCurrentMonth) ?? Date()
        
        // Değişkenler
        var upcomingEvents: [EKEvent] = []
        var allEventsInMonthCount: Int = 0
        var nextUpcomingEvent: EKEvent? = nil
        
        // --- GÜNCELLEME: macOS 14+ İÇİN GÜVENLİ İZİN KONTROLÜ ---
        var hasAccess = false
        if #available(macOS 14.0, *) {
            hasAccess = EKEventStore.authorizationStatus(for: .event) == .fullAccess
        } else {
            hasAccess = EKEventStore.authorizationStatus(for: .event) == .authorized
        }
        // ---------------------------------------------------------
        
        if hasAccess {
            // A. SEÇİLEN AYIN VERİLERİ
            let startOfMonth = selectedDate
            let endOfMonth = Calendar.current.date(byAdding: .month, value: 1, to: startOfMonth)!
            let predicate = store.predicateForEvents(withStart: startOfMonth, end: endOfMonth, calendars: nil)
            let rawEvents = store.events(matching: predicate)
            
            // Filtreleme
            let filteredEvents = rawEvents.filter { event in
                if izinVerilenTakvimler.isEmpty { return true }
                return izinVerilenTakvimler.contains(event.calendar.title)
            }
            
            allEventsInMonthCount = filteredEvents.count
            
            // Gelecek Görevleri Ayıkla
            let todayStart = Calendar.current.startOfDay(for: Date())
            upcomingEvents = filteredEvents.filter { event in
                if selectedDate < startOfCurrentMonth { return false } // Geçmiş ay
                if selectedDate > startOfCurrentMonth { return true }  // Gelecek ay
                return event.startDate >= todayStart // Şu anki ay
            }.sorted { $0.startDate < $1.startDate }
            
            // B. GELECEKTEKİ İLK GÖREVİ BUL
            if upcomingEvents.isEmpty {
                let searchStart = endOfMonth
                let searchEnd = Calendar.current.date(byAdding: .year, value: 1, to: Date())!
                let nextPredicate = store.predicateForEvents(withStart: searchStart, end: searchEnd, calendars: nil)
                let futureRaw = store.events(matching: nextPredicate)
                
                let validFuture = futureRaw.filter { event in
                    if !izinVerilenTakvimler.isEmpty {
                        return izinVerilenTakvimler.contains(event.calendar.title)
                    }
                    return true
                }.sorted { $0.startDate < $1.startDate }
                
                nextUpcomingEvent = validFuture.first
            }
        }
        
        let entry = SimpleEntry(date: selectedDate, upcomingEvents: upcomingEvents, allEventsInMonthCount: allEventsInMonthCount, nextEvent: nextUpcomingEvent)
        
        // 5 Dakikada bir yenile
        let refreshDate = Calendar.current.date(byAdding: .minute, value: 5, to: Date())!
        let timeline = Timeline(entries: [entry], policy: .after(refreshDate))
        
        completion(timeline)
    }
}

struct SimpleEntry: TimelineEntry {
    let date: Date
    let upcomingEvents: [EKEvent]
    let allEventsInMonthCount: Int
    let nextEvent: EKEvent?
}

// --- 4. GÖRÜNÜM ---
struct MyCalendarWidgetEntryView : View {
    var entry: Provider.Entry
    
    let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)
    let weekDays = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]

    var body: some View {
        VStack(spacing: 0) {
            
            // 1. ÜST BAR
            HStack {
                Button(intent: PrevMonthIntent()) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color(red: 0.55, green: 0.1, blue: 0.15))
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer()
                
                Text(entry.date.formatted(.dateTime.month(.wide).year()))
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(Color(red: 0.55, green: 0.1, blue: 0.15))
                    .id(entry.date)
                    .transition(.push(from: .top).combined(with: .opacity))
                    .animation(.easeInOut, value: entry.date)
                
                Spacer()
                
                Button(intent: NextMonthIntent()) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(Color(red: 0.55, green: 0.1, blue: 0.15))
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 15)
            .padding(.top, 18)
            .frame(height: 50)
            
            // 2. TAKVİM
            VStack(spacing: 2) {
                LazyVGrid(columns: columns) {
                    ForEach(weekDays, id: \.self) { day in
                        Text(day)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color(red: 0.45, green: 0.1, blue: 0.1).opacity(0.7))
                    }
                }
                
                LazyVGrid(columns: columns, spacing: 0) {
                    let days = generateDays(for: entry.date)
                    ForEach(0..<days.count, id: \.self) { index in
                        if let date = days[index] {
                            dayCell(date: date, events: entry.upcomingEvents)
                        } else {
                            Text("")
                        }
                    }
                }
            }
            .padding(.horizontal, 10)
            .id(entry.date)
            .animation(.easeInOut, value: entry.date)
            
            Spacer(minLength: 5)
            
            // 3. AKILLI ETKİNLİK ALANI (Mission Complete & Liste)
            VStack(alignment: .leading, spacing: 0) {
                
                // GÖREV VARSA
                if !entry.upcomingEvents.isEmpty {
                    HStack {
                        Text("Bu Ayın Deadlineları 🫣")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color(red: 0.55, green: 0.1, blue: 0.15))
                        Spacer()
                    }
                    .padding(.bottom, 6)
                    
                    VStack(alignment: .leading, spacing: 3) {
                        // İlk 3 etkinliği al
                        let limit = 3
                        let shownEvents = Array(entry.upcomingEvents.prefix(limit))
                        
                        // İndeks ile döngü kuruyoruz ki son satırı yakalayalım
                        ForEach(shownEvents.indices, id: \.self) { idx in
                            let event = shownEvents[idx]
                            
                            HStack(spacing: 8) {
                                // Tarih Yuvarlağı
                                Text(event.startDate.formatted(.dateTime.day()))
                                    .font(.system(size: 11, weight: .heavy))
                                    .foregroundStyle(.white)
                                    .frame(width: 22, height: 22)
                                    .background(Circle().fill(Color(red: 0.55, green: 0.1, blue: 0.15)))
                                
                                // Etkinlik Adı
                                Text(event.title)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(.black.opacity(0.9))
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                
                                Spacer()
                                
                                // --- KRİTİK NOKTA BURASI ---
                                // Eğer bu son gösterilen satırsa (idx == 2) VE arkada daha etkinlik varsa (+3)
                                // O zaman satırın sonuna "+2" kutucuğunu koy.
                                if idx == 2 && entry.upcomingEvents.count > limit {
                                    Text("+\(entry.upcomingEvents.count - limit)")
                                        .font(.caption2.bold())
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(Color(red: 0.55, green: 0.1, blue: 0.15)))
                                        .layoutPriority(1)
                                }
                            }
                        }
                    }
                }
                // GÖREV YOKSA (Mission Complete / Rahat Mod)
                else {
                    VStack(alignment: .leading, spacing: 4) {
                        
                        if entry.allEventsInMonthCount == 0 {
                            Text("Rahattasın cano bu aya deadline yok 🫠")
                                .font(.system(size: 13, weight: .medium))
                                .italic()
                                .foregroundStyle(.black.opacity(0.9))
                        } else {
                            HStack {
                                Text("Mission Completed Asker 💃🏻")
                                    .font(.system(size: 13, weight: .black))
                                    .foregroundStyle(Color(red: 0.05, green: 0.45, blue: 0.15))
                                    .shadow(color: .white.opacity(1.0), radius: 1, x: 0, y: 1)
                                Spacer()
                            }
                        }
                        
                        // Sonraki Görev
                        if let next = entry.nextEvent {
                            Spacer().frame(height: 4)
                            Text("Sıradaki Deadline:")
                                .font(.caption2)
                                .foregroundStyle(.black.opacity(0.9))
                                .textCase(.uppercase)
                            
                            HStack(spacing: 6) {
                                Text(next.startDate.formatted(.dateTime.day().month()))
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Color(red: 0.55, green: 0.1, blue: 0.15)))
                                
                                Text(next.title)
                                    .font(.caption)
                                    .fontWeight(.medium)
                                    .foregroundStyle(.black.opacity(0.9))
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 13)
            .padding(.top, 14)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: 130, alignment: .topLeading)
            .background(.ultraThinMaterial.opacity(0.65))
        }
        .containerBackground(for: .widget) {
            Image("background")
                .resizable()
                .scaledToFill()
                .overlay(Color.white.opacity(0.25))
        }
    }
    
    // Hücre (Sadece gelecek etkinliklerde nokta var)
    func dayCell(date: Date, events: [EKEvent]) -> some View {
        let isToday = Calendar.current.isDateInToday(date)
        let hasEvent = events.contains { event in
            return Calendar.current.isDate(event.startDate, inSameDayAs: date)
        }
        
        return VStack(spacing: 1) {
            Text("\(Calendar.current.component(.day, from: date))")
                .font(.system(size: 14, weight: isToday ? .black : .medium))
                .foregroundStyle(isToday ? .white : .black.opacity(0.55))
                .frame(width: 28, height: 28)
                .background(isToday ? Circle().fill(Color(red: 0.55, green: 0.1, blue: 0.15)) : nil)
            
            Circle()
                .fill(hasEvent ? (isToday ? .white : Color(red: 0.55, green: 0.1, blue: 0.15)) : .clear)
                .frame(width: 6, height: 6)
        }
        .frame(height: 34)
    }
    
    func generateDays(for date: Date) -> [Date?] {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.year, .month], from: date)
        guard let startOfMonth = calendar.date(from: components) else { return [] }
        guard let range = calendar.range(of: .day, in: .month, for: startOfMonth) else { return [] }
        
        let firstWeekday = calendar.component(.weekday, from: startOfMonth)
        let emptySlots = (firstWeekday + 5) % 7
        
        var days: [Date?] = Array(repeating: nil, count: emptySlots)
        for day in 1...range.count {
            if let d = calendar.date(byAdding: .day, value: day - 1, to: startOfMonth) {
                days.append(d)
            }
        }
        return days
    }
}

@main
struct MyCalendarWidget: Widget {
    // V9: İsim değişikliği cache temizler, temiz kurulum sağlar
    let kind: String = "MyCalendar2.5"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            MyCalendarWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Deadline Takvim (2.5)")
        .description("Tam Erişim, Akıllı Liste.")
        .supportedFamilies([.systemLarge])
        .contentMarginsDisabled()
    }
}
