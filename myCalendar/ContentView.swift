import SwiftUI
import EventKit

struct ContentView: View {
    @State private var statusMessage = "İzin durumu kontrol ediliyor..."
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "calendar.badge.plus")
                .imageScale(.large)
                .foregroundStyle(.tint)
            Text("Widget Kurulumu")
                .font(.title)
            Text(statusMessage)
                .foregroundStyle(.secondary)
        }
        .padding()
        .onAppear {
            requestAccess()
        }
    }
    
    func requestAccess() {
        let store = EKEventStore()
        
        // macOS 14 (Sonoma) ve sonrası için tam erişim isteği
        store.requestFullAccessToEvents { granted, error in
            DispatchQueue.main.async {
                if granted {
                    statusMessage = "✅ İzin Verildi! Artık Widget ekleyebilirsin."
                } else {
                    statusMessage = "❌ İzin Reddedildi. Ayarlardan izin ver."
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
