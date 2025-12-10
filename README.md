# 📅 Deadline Tracker Widget (myCalendar)

**myCalendar**, Apple Takvim (Calendar) verilerinizi kullanarak yaklaşan teslim tarihlerini (deadline) ana ekranınızda şık ve eğlenceli bir şekilde görmenizi sağlayan bir Widget uygulamasıdır.

Bu proje **SwiftUI**, **WidgetKit** ve **EventKit** teknolojileri kullanılarak geliştirilmiştir.

## 🚀 Özellikler

* **🎯 Odaklanmış Takip:** Sadece **"Deadline"** ismindeki takviminize eklediğiniz etkinlikleri filtreler ve gösterir.
* **interactive Widget:** Uygulamayı açmadan, doğrudan Widget üzerinden **önceki ay** ve **sonraki ay** butonlarıyla takvimde gezinebilirsiniz (AppIntents).
* **⚡️ Anlık Güncelleme:** Takviminize yeni bir etkinlik eklediğinizde Widget kendini otomatik olarak yeniler.
* **💬 Eğlenceli Durum Mesajları:**
    * Eğer o ay hiç deadline yoksa: *"Rahattasın cano bu aya deadline yok 🫠"*
    * Tüm işler bittiyse: *"Mission Completed Asker 💃🏻"*
    * Yaklaşan işler varsa listeler ve kalan sayısını gösterir.
* **🎨 Dinamik Tasarım:** Güncel günü ve etkinlik olan günleri belirtir.

## 🛠 Kullanılan Teknolojiler

* **Dil:** Swift 5
* **Arayüz:** SwiftUI
* **Widget:** WidgetKit & AppIntents (Interactivity)
* **Veri:** EventKit (Apple Calendar Access)

## ⚙️ Kurulum ve Kullanım

1.  Projeyi Xcode ile açın.
2.  Target olarak "myCalendar"ı seçip çalıştırın.
3.  Uygulama açıldığında **Takvim Erişim İzni** isteyecektir, buna izin verin.
4.  **Önemli:** Apple Takvim uygulamanızda ismine tam olarak **"Deadline"** dediğiniz yeni bir takvim oluşturun (Kod bu isme duyarlıdır).
5.  Masaüstünüze veya ana ekranınıza Widget'ı ekleyin.

## 📝 Notlar

* Proje macOS 14.0 (Sonoma) ve üzeri güvenlik izinlerine (Full Access) uygun olarak kodlanmıştır.
* Arka plan görseli için `Assets` klasöründe "background" isimli bir görsel bulunmalıdır.

---
**Geliştirici:** İclal Horuz
