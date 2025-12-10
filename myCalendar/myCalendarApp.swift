//
//  myCalendarApp.swift
//  myCalendar
//
//  Created by İclal Horuz on 29.11.2025.
//

import SwiftUI
import WidgetKit // Widget'ı yenilemek için gerekli
import EventKit  // Takvimi dinlemek için gerekli

// GÖZCÜ SINIFI (Takvimi izler)
class AppDelegate: NSObject, NSApplicationDelegate {
    let store = EKEventStore()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 1. Takvim veritabanına bağlan
        // (İzin zaten var ama bağlantıyı aktif tutmak için bunu çağırıyoruz)
        store.requestFullAccessToEvents { _, _ in }

        // 2. DİNLEME CİHAZINI KUR
        // Sistemde takvimle ilgili bir şey değişirse 'calendarDidChange' fonksiyonunu çalıştır.
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(calendarDidChange),
            name: .EKEventStoreChanged,
            object: store
        )
    }

    // Takvim değişince burası çalışır
    @objc func calendarDidChange() {
        // Widget'a "Hemen Yenilen!" emri gönder
        WidgetCenter.shared.reloadAllTimelines()
        print("🔔 Takvim değişti, Widget yenileniyor...")
    }
}

@main
struct myCalendarApp: App {
    // Gözcüyü uygulamaya bağlıyoruz
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
