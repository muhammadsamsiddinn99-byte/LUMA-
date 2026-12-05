# Luma Flutter v0.8.0

Bu sürüm v0.4.0 ritim altyapısını sağlamlaştırır.

## Bu sürüm
- Dönem kapanışı yalnızca gerçekten sona ermiş geçmiş dönemlerde yapılır.
- Tamamlanan görev olaylarında idempotency kontrolü bulunur; aynı görev aynı dönemde ikinci kez tamamlanamaz.
- Achievement ilerlemesi tek noktadan güncellenir.
- Ritim dönemleri geçmiş kayıtları korunarak ilerler.
- MISSED tarihsel olay, RESTING aktif durum olarak ayrı tutulur.
- Telafi görevleri kaynak görevle ilişkilidir.

## Çalıştırma
Flutter SDK bulunan bilgisayarda proje klasöründe:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk --release
```

Bu çalışma ortamında Flutter/Dart SDK bulunmadığı için APK derlemesi burada doğrulanmış değildir.

## v0.6.0
- Progress rules moved into `lib/domain/progress_engine.dart`.
- World growth rules moved into `lib/domain/world_engine.dart`.
- Completed periods are explicitly protected from task completion/postponement/makeup/shrink mutations.
- Makeup creation is idempotent: the same postponed task cannot generate multiple makeup tasks.
- Failure no longer grants the recovery achievement by itself; the return achievement is awarded only on actual `resumeFromRest`.
- Pubspec version is `0.6.0+6`.

This version is still source-level verified only because the current environment does not contain the Flutter SDK.

## v0.7.0
- Domain modelleri `lib/domain/models.dart` içine ayrıldı; motorlar artık `main.dart`'a bağlı değil.
- `RewardEngine` eklendi.
- Günlük, haftalık, geri dönüş ve kilometre taşı sandıkları için tekrar üretilemez ödül kimlikleri kullanıldı.
- Ödül sistemi her görevi ayrı ayrı ödüllendirmek yerine anlamlı ilerlemeyi esas alır.
- Sandık açma durumu kalıcı olarak saklanır.
- Başarılar ve sandıklar ana ekranda görünür.

## v0.8.0
- `LumaAssetCatalog` eklendi; dünya nesnesi ile ödül/discovery görsel kimliği aynı `assetId` üzerinden bağlanıyor.
- Ödül sandıkları artık hangi dünya nesnesini temsil ettiğini `assetId` ile taşıyor.
- Geçmiş ekranı eklendi; olay kayıtları kullanıcıya görünür hale getirildi.
- Dünya nesnesi ayrıntısında katalog açıklaması kullanılmaya başlandı.
- Proje sürümü `0.8.0+8`.

## v0.9.0
- Görev planlama için temel UI eklendi.
- Son 14 gün için basit ilerleme takvimi eklendi.
- Ayrıntılı ritim geçmişi ekranı eklendi; finalized/missed dönemler ayrı gösterilir.
- Sandık açıldığında aynı `assetId` üzerinden dünya nesnesi keşfi yapılır; tekrar eden aynı tür dünyaya ikinci kez eklenmez.
- Tür koleksiyonu başarısı keşfedilen benzersiz `assetId` sayısından hesaplanır.
- Yerel state anahtarı `luma_state_v090` ve proje sürümü `0.9.0+9` oldu.


## v0.10.0 — Foundation / Domain expansion
Bu sürüm v0.9 davranışlarını koruyarak yeni modüller için temel katmanları ekler.

- Core/Domain ayrımı güçlendirildi.
- Focus/Time için `TimerTechnique`, `FocusTimerConfig` ve `FocusSession` eklendi.
- Pomodoro, Quick Start ve Flowtime aynı timer motorunu kullanabilecek teknik/preset modeliyle tanımlandı.
- Notes için metin/quick/brain-dump/voice'a açık temel model eklendi.
- Learning için Active Recall, Spaced Repetition, Feynman, Quiz ve Flashcards yöntemlerini taşıyabilen temel model eklendi.
- Notification/Reminder modeli notification, persistent ve alarm ayrımını taşıyor; gerçek platform alarmı daha sonra native/plugin katmanında uygulanabilir.
- Soundscape modeli timer'dan bağımsız tutuldu.
- AI'nin doğrudan veri katmanına erişmeden uygulama eylemleri isteyebilmesi için Tool/Action registry eklendi.
- My World için season/day-phase/atmosphere state eklendi; aynı temel asset'in durum/atmosfer varyantlarını yeniden kullanabilmesi hedeflendi.
- Asset metadata için tag, sezon varyantı, atmosfer varyantı, hikâye/anlam ve animasyon profili alanları eklendi.
- Kullanıcı ayarları için genişletilebilir `LumaSettings` yapısı eklendi.
- v0.9 yerel state anahtarı için geriye dönük okuma desteği bırakıldı; yeni state `luma_state_v010` altında tutuluyor.
- Gerçek Flutter analyze/test/build bu çalışma ortamında Flutter SDK bulunmadığı için henüz çalıştırılmamıştır.
