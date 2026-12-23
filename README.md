# Yeşil Adım — İMÜ Yeşil Kampüs

İstanbul Medeniyet Üniversitesi kampüsü için sürdürülebilirlik ihbar uygulaması.
Flutter + Supabase (Postgres/Auth/Storage/Realtime/Edge Functions) + Firebase Cloud Messaging.

## Özellikler

- Okul numarası ile kayıt/giriş (`okulno@ismu.edu.tr`)
- Kategorili ihbar oluşturma, fotoğraf ekleme (yüklemeden önce otomatik KB sıkıştırma)
- Kampüs akışı, filtreler, ihbar detayı ve topluluk doğrulaması
- Puan sistemi, fakülte/bireysel liderlik tablosu, İMÜKART puan aktarımı
- Yeni ihbar anında: uygulama içi animasyonlu banner (Realtime) + FCM bildirimi (`all_users` konusu)

## Gereksinimler

- Flutter 3.47+ / Dart 3.13+
- JDK 17 (`JAVA_HOME`), Android SDK Platform 37 (`android-37`)
- Supabase projesi ve Edge Function secret'ları

> Not: Proje yolu Türkçe karakter içerdiği için `android/gradle.properties` içinde
> `android.overridePathCheck=true` açıktır. `flutter_local_notifications` 23, `compileSdk 37`
> istediğinden SDK'daki `android-37.0` klasörüne `android-37` bağlantısı gerekebilir.

## Kurulum

```bash
flutter pub get
flutter run -d chrome        # Web (bildirimler hariç tüm akış)
flutter run -d <device>      # Android/iOS
```

### Supabase

- Proje: `appddyvhyjcjqezoiots`
- Tablolar, RPC'ler, RLS, `report-photos` bucket ve realtime yayını hazır.
- Edge Functions:
  - `register-user` — okul numarasından e-posta üretip `service_role` ile kullanıcı açar.
  - `push-broadcast` — `broadcasts` insert tetikleyicisinden `pg_net` ile çağrılır, FCM'e gönderir.

### FCM (önemli)

`push-broadcast` fonksiyonunun çalışması için Supabase Dashboard → Edge Functions → Secrets
altına `FCM_SERVICE_ACCOUNT` adıyla Firebase servis hesabı JSON'unun **tamamı** tek satır olarak eklenmelidir.

Servis hesabı dosyası bu makinede:
`C:\Users\ASUS\Desktop\surdurulebilir-kampus-firebase-adminsdk-fbsvc-6079ef159d.json`

Bu dosya uygulama paketine **konmaz**; yalnızca Supabase secret'ı olarak durur.

## Firebase

- Proje: `surdurulebilir-kampus`
- Android paketi: `com.imu.yesiladim`
- `google-services.json` → `android/app/`
- `FirebaseOptions` koda gömülü (`lib/core/app_config.dart`) — Gradle Google Services eklentisi kullanılmıyor.

## Derleme

```bash
set JAVA_HOME=C:\Users\ASUS\dev-tools\jdk-17
flutter build apk --release
```

Çıktı: `build/app/outputs/flutter-apk/app-release.apk`

## Test hesabı

- Okul no: `299999991`
- Şifre: `test1234`
