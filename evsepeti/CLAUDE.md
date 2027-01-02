# EvSepeti

## Prompt (aynen)

```text
Flutter geliştiricisisin. Aşağıdaki
uygulamayı aşama aşama yapacağız.

CLAUDE.md (ÖNCE BUNU YAP)
- Proje kökünde CLAUDE.md oluştur ve bu
  promptun tamamını içine yaz.
- Her aşamadan önce onu oku.
- Her aşamadan sonra ve her yeni kararda
  sormadan güncelle: biten aşamalar,
  kararlar, dosya yapısı, kurulum
  adımları, hatalar, sıradaki iş.
- Her şeyi yalnızca orada tut, başka
  not dosyası açma. Şifre/anahtar yazma.

UYGULAMA
EvSepeti: aynı evde yaşayanların ortak
market uygulaması. Çözdüğü sorunlar:
evde ne eksik bilinmiyor, ürünün önceki
fiyatı unutuluyor, kim ne ödedi
karışıyor.

EKRANLAR
- Giriş: isim yaz; ev oluştur veya
  süreli davet koduyla katıl.
- Liste: ortak ürünler. Ad ve miktarla
  ekle, işaretle, sil. Kim eklediği ve
  son fiyat görünsün. "Fiş tara" düğmesi.
- Fiş onayı: ürünler, fiyatlar, market,
  tarih, kim ödedi. Hepsi düzeltilebilsin.
  Tanınmayan satırda "Bu hangi ürün?"
  diye sor. Toplam tutmazsa uyar.
- Fiyatlar: son fiyat, önceki alıma göre
  fark, grafik, market ve tarih geçmişi,
  en ucuz alınan yer.
- Özet: aylık toplam, kimin ne ödediği,
  eşit bölüşüme göre kim kime ne verecek,
  fiyatı artan ürünler.

SENARYO
1. Mert süt ekler, Ayşe'de görünür.
2. Ayşe markette kaşarın yanında
   "Geçen ay 240 TL" yazısını görür.
3. Fişi okutur, "TAM YGL SÜT 1L" için
   "Süt" seçer; bir daha sorulmaz.
4. Onaylayınca alınanlar işaretlenir,
   fiyatlar kaydedilir.
5. Ay sonu: Ayşe 5.200, Mert 3.200 TL
   ödemiştir; Mert 1.000 TL verecektir.

GELİR
Liste, fiş okutma, son 3 ayın fiyatları
ücretsiz. Eski geçmiş ve raporlar
yıllık abonelikle.

TEKNİK
- Riverpod, Firestore, anonim giriş.
- google_mlkit_text_recognition ile
  cihazda okuma. Yapay zeka API'si yok.
- Verileri yalnızca evin üyeleri görsün.
- Paralar kuruş (int), arayüz Türkçe.
- Zemin #EEF1EC, yazı #17251E,
  ana renk #1F6B47, etiket #FFD84D,
  font Bricolage Grotesque.
- Paket sürümü uydurma;
  "flutter pub add" kullan.

KOTA
- Tek seferde tek aşama.
- Değişmeyen dosyayı yeniden yazma.
- Açıklama en fazla 3 satır.
- Proje dosyalarına yazamıyorsan güncel
  projeyi CLAUDE.md dahil zip olarak ver.

AŞAMALAR
1. İskelet, tema, üç sekme.
2. Giriş ve ortak liste.
3. Saf Dart fiş ayrıştırıcı ve testleri.
4. Kamera/galeri, ML Kit, fiş onayı.
5. Ürün eşleştirme ve fiyatlar.
6. Özet.
7. RevenueCat ile abonelik.

CLAUDE.md'yi oluştur, Aşama 1'i yap, dur.
```

## Durum
- Aşama 1-6 kodu yazıldı. GitHub çalışması #8 (31.12.2026) başarılı: APK,
  analiz ve testler geçti.
- Telefonda deneme (1.01.2027): kamerayla fiş "okunamadı" dedi. Düzeltme
  yapıldı, henüz derlenmedi ve denenmedi.
- Ek istek (1.01.2027): "Fiş tara" → "Fiş ekle" (Kamera, Galeri, Elle gir)
  ve "Fişler" sekmesi eklendi. Henüz derlenmedi ve denenmedi.
- Telefonda BİM fişi (1.01.2027): ürünler okundu; toplam okunmadı, KDV
  tablosu ürün sanıldı, KDV sütunu adlara karıştı. Ayrıştırıcı düzeltildi,
  telefonda henüz denenmedi.
- Aşama 2 (Firebase) 1.01.2027'de başladı. 2A (bağlantı) ve 2B (e-posta/şifre
  girişi) ve 2C (Firestore deposu, güvenlik kuralları) yazıldı; derlenmedi,
  telefonda denenmedi, kurallar sunucuda sınanmadı.
- Aşama 7: başlanmadı.
- Bildirimler (1.01.2027): iş çıkışı hatırlatması ve "Eve haber ver" düğmesi
  yazıldı; derlenmedi, telefonda denenmedi. Üyelere otomatik bildirim yok.

## Kararlar
- Firestore: `users/{uid}.homeId`, `homes/{id}` + `members`, `items`,
  `receipts`; `invites/{kod}` (24 saat). Üye kimliği = Auth uid.
- Liste yazmaları beklenmez (internetsiz çalışır); ev/davet işlemleri 20 sn
  sonra hata verir. Testler bellek içi depoyu kullanır.
- Kod adları İngilizce, arayüz Türkçe.
- Sekme durumu `Notifier` ile (Riverpod 2 ve 3'te çalışır).
- Font `assets/fonts` içine gömülü (google/fonts deposu, OFL lisansı).
- Paket sürümleri elle yazılmadı; `flutter pub add` ekleyecek.
- Hedef: Android ve iOS. Paket kimliği `com.evsepeti.evsepeti`
  (Firebase kurulumundan önce değiştirilebilir).
- Firebase ertelendi; sıra 1, 3, sonra 2.
- Ayrıştırıcı girdisi satır listesi (ad ve tutar aynı satırda).
- Ürün indirimi önceki ürüne, sepet/kart indirimi fiş geneline yazılır.
- Toplam okunamazsa da uyarı verilir.
- Veri erişimi `HomeRepository` arayüzünden; şimdilik bellek içi depo
  (uygulama kapanınca silinir, telefonlar arası paylaşım yok).
- Davet kodu 6 karakter, 24 saat geçerli. Miktar sayı + birim
  (9 aşamalı planın 3. aşamasından önce serbest metindi).
- Onaylanan fiş `Receipt` olarak depoya yazılır; fiyat ve özet bundan türetilecek.
- Eşleştirme hafızası ayrı tutulmaz; `isMatched` olan fiş satırlarından
  türetilir, son yanıt geçerlidir. Yanıtlanmayan satır yine sorulur.
- Fiş adı listedeki ürünle aynıysa sorulmadan eşleşir. Anahtar: Türkçe
  harfler sadeleştirilmiş büyük harf (`productKey`).
- Kayıtta alınan liste ürünleri işaretlenir (`saveReceipt` içinde).
- Fiyat = birim fiyat (adet ya da kg); ikisi birbiriyle karşılaştırılmaz.
  Son fiyat saklanmaz, fişlerden hesaplanır.
- Grafik paket kullanmadan `CustomPainter` ile.
- Özet: fiş tarihine göre ay; eşit bölüşüm evin tüm üyeleri arasında,
  artan kuruş en çok ödeyenlerin payına. "Artan ürün": son alımı o ayda
  olan ve önceki alıma göre pahalanan.
- Adı okunamayan satır boş adla gelir; ad yazılmadan kaydedilmez.
- Toplam uyarısı kaydetmeyi engellemez; kaydedilen toplam fiş toplamıdır.
- Ayrı okunan parçalar konum ve eğime göre satırlanır (`ocr_rows.dart`).
- Android: `android/app/proguard-rules.pro` release derlemesinde diğer
  alfabelerin eksik sınıf hatasını önler ve ML Kit sınıflarını R8'den
  korur. Kamera izni satırı gerekmez.

- Sekmeler: Liste, Fişler, Fiyatlar, Özet. "Fiş ekle" düğmesi Liste ve
  Fişler'de (prompttaki "Fiş tara" yerine).
- Elle giriş aynı onay ekranını kullanır (`isManual`): tek boş satır, bugünün
  tarihi; toplam boşsa satırlardan hesaplanır.
- Adsız/elle satırda "Kilo ile" seçilir (kg ve adet fiyatı karışmasın).
- Fişler sekmesi yalnız görüntüler (yeni tarihli üstte, dokununca detay);
  silme/düzenleme yok.

- "Ödenecek/Genel/KDV Dahil" satırı KDV içerse de toplamdır; KDV özeti,
  ödeme ve KDV tablosu ürün olmaz. Toplam yazısı yoksa kart/QR tutarı alınır.
- Addaki KDV sütunu artıkları (%1., 920, ., ) silinir; Ú/Ó → Ü/Ö.

- Özet (1.01.2027): tamamı ücretsiz, ücretli sürüm sonra konuşulacak.
  Toplam ve geçen ay, kısa bakış, artan/düşen fiyat, kategori, market, ürün.
  Paylaşım bölümleri yalnız birden çok üyede görünür (tek kişiye uygun).
- Kategori ürün adından anahtar sözcükle tahmin edilir
  (`lib/summary/category.dart`); tanınmayan "Diğer".

- Liste ürününe market seçilir (`ShoppingItem.market`, boş olabilir); seçim
  sonraki eklemede korunur, satırdaki dükkân simgesiyle değişir. Liste markete
  göre gruplanır. Seçici: `lib/widgets/market_picker.dart`.
- Fiyatlar'da ürün adına göre arama (Türkçe harfe duyarsız).
- Market ve arama değişikliği derlenmedi; bunlar için test yazılmadı.

- Açılış: kayan 4 tanıtım sayfası (`intro_screen`) → Kaydol/Giriş
  (`auth_screen`) → ev kur/katıl. Hesap Firebase Auth'ta
  (`lib/auth/firebase_auth_repository.dart`), oturum kalıcı. `main.dart`
  `authRepositoryProvider` ve `initialAccountProvider` değerlerini verir;
  testler bellek içi depoyu kullanır. Görünen ad `displayName`.
- 2B'de e-posta doğrulama ve şifre sıfırlama yok.
- İkon: `assets/icon/icon.png` (uygulama içi); başlatıcı, uyarlanabilir ikon ve
  açılış görseli `android/app/src/main/res` içinde (`flutter create` var olan
  dosyaların üstüne yazmaz; telefonda doğrulanmadı).
- Hatırlatma telefonda yerel kurulur (`lib/notifications/work_reminder.dart`),
  ayarı `shared_preferences`'ta. Yaklaşık zamanlı (tam alarm izni yok),
  birkaç dakika gecikebilir. Saat UTC ile kurulur (Türkiye'de yaz saati yok).
- "Eve haber ver" mesajı ve alınacakları panoya kopyalar (geçici çözüm).
- `flutter_local_notifications` 22'de sabit: 23, AGP 9 ve compileSdk 37 ister.
- Paketler ve Android ayarları `tool/prepare.sh` içinde; `apk.yml` onu çağırır.
- Üyelere otomatik bildirim Aşama 2'den sonra: Firebase Cloud Messaging +
  liste değişince çalışan Cloud Function (Blaze planı gerekir). Değişikliği
  yapana gitmez; art arda eklemeler tek bildirimde toplanır.


- Firebase aşamaları (her birinde CLAUDE.md güncellenir, zip verilir):
  2A `firebase_core` bağlantısı; 2B e-posta/şifre girişi, kalıcı oturum;
  2C Firestore deposu (ev, davet, liste, fiş) + güvenlik kuralları.
  Bildirimler (FCM) sonrasına.
- Giriş anonim değil e-posta/şifre (prompttaki anonim girişin yerine).
- Firebase Dart ayarlarıyla başlatılır (`lib/firebase_options.dart`);
  `google-services.json`, plist ve Gradle eklentisi kullanılmaz, çünkü
  `android/` her derlemede `flutter create` ile üretiliyor.
- Web Firebase ayarı kullanılmaz (hedef Android ve iOS). Aşama 9 ile değişti:
  web de hedef, `firebase_options.dart` içine web ayarı girildi (2.01.2027).

## Dosya yapısı
```text
pubspec.yaml
analysis_options.yaml
assets/fonts/          BricolageGrotesque.ttf, OFL.txt
lib/main.dart          ProviderScope ile başlatma
lib/app.dart           MaterialApp, Türkçe yerelleştirme
lib/firebase_options.dart  Firebase proje ayarları
lib/theme/app_theme.dart
lib/auth/              auth_repository, firebase_auth_repository
lib/screens/           home_shell, onboarding, list, receipts, prices,
                       price_detail, summary, scan_receipt, receipt_review
lib/widgets/           empty_state, add_item_bar, item_tile, product_picker,
                       price_change, price_chart
lib/data/              models, home_repository, in_memory_home_repository,
                       firestore_home_repository
firestore.rules        konsola elle yapıştırılır
lib/state/providers.dart
lib/format/            money, date, text
lib/products/          product_memory, price_history (saf Dart)
lib/summary/           month_summary (saf Dart)
lib/receipt/           parsed_receipt, receipt_parser, ocr_rows (saf Dart),
                       receipt_reader, device_receipt_reader
lib/ocr/               ocr_service + mobile (ML Kit), web (PaddleOCR), stub
web/                   index.html, paddleocr_bundle.js (üretilen dosya)
tool/web_ocr/          bundle kaynağı, prepare_web.sh, npm paketleri
test/                  widget, home_repository (+ para), receipt_parser,
                       ocr_rows, receipt_review, products, month_summary
android/app/proguard-rules.pro
lib/notifications/     work_reminder (+ screens/reminder_screen)
tool/prepare.sh        paketler, manifest, gradle
.github/workflows/apk.yml  telefondan APK derleme
```

## Kurulum
Proje klasöründe:
1-3. `bash tool/prepare.sh` (Windows'ta Git Bash).
4. `flutter analyze` ve `flutter test`
5. `flutter run`
6. Yalnız iOS (Mac gerekir): `ios/Runner/Info.plist` içine
   `NSCameraUsageDescription` ve `NSPhotoLibraryUsageDescription` ekle;
   iOS hedefini en az 15.0 yap.

## PC'siz kurulum (telefondan, GitHub Actions)
1. Private depo aç, `evsepeti.zip` dosyasını (adı tam bu olmalı) yükle.
2. `.github/workflows/apk.yml` dosyasını oluşturup projedeki içeriği yapıştır.
3. Actions → çalışma → Summary → Artifacts → `evsepeti-apk` indir; zip'i
   açıp `evsepeti.apk`'yı kur (yalnızca Android).
4. Yeni aşamada yalnızca zip'i yeniden yükle. Her derleme farklı debug
   anahtarıyla imzalanır: kurmadan önce eski uygulamayı kaldır.

## Hatalar / kısıtlar
- 2C: eski `Evden çık` artık üyeyi siler; son üye çıkarsa ev verisine
  davet kodu olmadan dönülemez. Fişler kalır, çıkan üye geçmiş ayların
  özetinde yalnız ödediği fiş varsa görünür.
- 2B: derlenmedi, test çalıştırılmadı. Ev ve liste hâlâ bellekte: uygulama
  kapanınca hesap kalır, ev/liste silinir (2C'de çözülecek).
- 2A: `firebase_core` 5 Android minSdk 24, iOS 15 ister (web'den bakıldı,
  derlenerek doğrulanmadı). `initializeApp` sunucuya bağlanmaz; gerçek
  bağlantı 2B'de kayıt olunca görülecek.
- Kodun yazıldığı ortamda Flutter yok; `pub.dev` ve Flutter indirme adresi
  kapalı. Komutların hiçbiri orada çalıştırılmadı.
- Dart da yok: ayrıştırıcının desenleri ve mantığı geçici bir JavaScript
  kopyasıyla denendi (5 senaryo geçti). Gerçek fişle denenmedi.
- Aşama 4'te kamera ve ML Kit gerçek telefonda, gerçek fişle denenmedi;
  testler sahte okuyucu kullanıyor.
- Android düşük bellekte kamera sırasında uygulamayı kapatırsa fotoğraf
  kaybolur (`retrieveLostData` eklenmedi).
- Ambalaj boyu ayrılmaz: 500 ml ve 1 L aynı ürüne bağlanırsa fark yanıltır
  (geçmişte fişteki ad görünür). Sepet indirimi birim fiyata dağıtılmaz.
- Grafik ekranda görülerek denenmedi.
- APK hatası: GitHub'daki `apk.yml` elle kopya; `flutter pub add` satırında
  `image_picker google_mlkit_text_recognition` eksikti. Paket eklenince
  oradaki satırı da güncellemesini kullanıcıya söyle.
- Sonradan katılan üye eski ayların bölüşümüne de girer (kullanıcıya soruldu).
  "Evden çık" üyeyi listeden silmez; Firebase aşamasında ele alınacak.

- Bellek içi depoda akışın `onCancel`'ı Future döndürürse widget testinde
  `watch...().first` tamamlanmaz (saf Dart + `fake_async` ile görüldü).

- APK hatası (#6): `image_picker_android:lintVitalAnalyzeRelease` içinde lint,
  `List.removeLast()` (Java 21) bulamayıp çöktü. Derleme JDK 21 ile yapılmalı.

- Telefonda fiş okuma hatası: muhtemel neden R8'in ML Kit sınıflarını
  silmesi (release'de bilinen sorun; hata metni görülmediği için
  doğrulanmadı). Hata metni artık ekranda yazıyor.

- "Fiş ekle" değişikliğinde yalnız sözdizimi denetlendi (conda-forge
  `dart-sdk`, `dart format --output=none`); Flutter yok, analiz/test yapılmadı.

- Rakam okuma hatası (64,50→64,60, 52,50→62,50) ayrıştırıcıda düzeltilmez;
  "Toplam tutmuyor" uyarısı yakalar.
- `receipt_parser` ve `ocr_rows` testleri geçici bir `expect` taklidiyle Dart
  3.14.5'te geçti. BİM dışı biçimler gerçek fiş fotoğrafıyla denenmedi
  (A101 ve eski yazarkasa örnekleri elle kuruldu).
- APK hatası (1.01.2027, 3 paket bulunamadı): depodaki `apk.yml` eskiydi,
  `tool/prepare.sh` çağrılmıyordu. Kullanıcıya doğru adım verildi.
- `tz.local` veritabanı başlatılmadan hata verir; hatırlatmada `tz.UTC`
  kullanıldı. Derlenmedi, telefonda denenmedi.

## Sıradaki iş
- 2C: konsol → Firestore Database → Rules → `firestore.rules` içeriğini
  yapıştır → Publish. Zip'i yükle, derle (`apk.yml` değişmedi). İki telefonla
  dene: ev kur, davetle katıl, ürün ekle, fiş kaydet, kapatıp aç.
- 2C sonrası: bildirimler (FCM, Blaze planı) ya da Aşama 7; kullanıcıya sor.
- Depodaki `apk.yml` "Projeyi hazirla" adımı: unzip, `cd evsepeti`,
  `bash tool/prepare.sh` (kullanıcı elle güncelleyecek). Derle; hatırlatmayı
  birkaç dakika sonrasına kurup telefonda dene.
- GitHub çalışması #12 (1.01.2027): APK ve analiz başarılı, 28 test geçti,
  "kimin kime vereceği" testi düştü (Özet uzayınca bölüm ekran dışında
  kalmış olmalı). Testin ekranı yükseltildi; yeniden çalıştırılmadı.
- 15:10'da "gene aynı" denildi (KDV tablosu ürün, toplam yok). Düzeltilmiş
  ayrıştırıcıda beklenmeyen bir sonuç; telefonda eski APK olabilir
  (doğrulanmadı). Onay ekranına "Okunan metin" düğmesi eklendi: düğme yoksa
  sürüm eskidir; varsa ve hata sürerse kopyalanan metin istenecek.
- Yedek kural: adlı ürünlerin toplamına %5 yakın adsız tutar fiş toplamıdır.
- Yeni zip'i depoya yükle, derle; elle fiş ve Fişler sekmesini telefonda dene.
- Aşama 7'de sor: Fişler sekmesindeki 3 aydan eski fişler de ücretli mi?
- Zip 1.01.2027'de kullanıcının isteğiyle depoya buradan yüklendi; APK
  telefonda fişle denenecek; yine hata
  verirse ekrandaki metnin görüntüsü istenecek.
- Depo: beraatuzunn/evsepeti (private; içinde `evsepeti.zip` ve
  `.github/workflows/apk.yml`). APK: Actions → çalışma → Summary → Artifacts.
  Buradan depoya izinsiz yazma; önce depodaki zip'i esas al.
- Aşama 7: RevenueCat. Başlamadan sor: Özet'in tamamı mı ücretli, yalnız
  eski aylar mı? Gerekenler: RevenueCat hesabı, mağazada yıllık abonelik
  ürünü. Anahtar dosyaya yazılmaz (`--dart-define`).
- Aşama 7'de: ücretsiz kullanıcıda fiyat geçmişi son 3 ayla sınırlanacak
  (yalnız gösterim; eşleştirme hafızası tüm fişleri kullanır).
- 2C'de dikkat: güvenlik kuralları ve davet kodu süresi sunucu tarafında
  denetlenmeli; hesabın evi Firestore'da tutulmalı (yeniden girişte ev gelsin).
  Firestore konumu sonradan değişmez (öneri: europe-west3).

## Özellikler
Yeni 9 aşamalı plan (1.01.2027; yukarıdaki eski aşama numaralarından ayrı).
Her aşamadan sonra onay beklenir. Sıra: alışveriş modu, reyon grupları,
miktar/birim ve tahmini toplam, sık alınanlar/şablon, görev atama, tarihli
listeler, ev bildirimi (FCM), hatırlatıcılar, web OCR.

- Aşama 1, alışveriş modu: Liste'de anahtar; satıra dokununca işaretlenir,
  alınanlar altta ve soluk, üstte alınan/toplam çubuğu. Modda sil/market
  düğmeleri gizli. Henüz analiz/test edilmedi (GitHub'da yapılacak).
- Karar: yeni `checked` yerine eski `isChecked` kaldı; `checkedAt` eklendi
  (eski kayıtta yok). `firestore.rules` değişmedi.
- Aşama 2, reyon grupları: Manav, Süt Ürünleri, Temizlik, Atıştırmalık,
  İçecek, Diğer. Liste market → reyon gruplanır, reyon başlığı açılır-kapanır;
  alınanlar altta tek grupta. Reyon eklerken, satır menüsünden ve fiş onayında
  seçilir. Henüz analiz/test edilmedi (kullanıcı bilgisayarında yapacak).
- Karar: Özet'in kategorileri değişmedi; `guessAisle` onlardan reyon önerir.
  Alan `category` (items ve fiş satırı); yoksa Diğer görünür. Hafıza ayrı
  tutulmaz (`ProductMemory.aisleFor`): listeden silinen ve hiç fişe girmeyen
  ürünün seçimi unutulur. `firestore.rules` değişmedi.
- Yeni dosyalar: `lib/products/aisle.dart`, `lib/widgets/aisle_picker.dart`,
  `test/aisle_test.dart`.
- Aşama 3, miktar ve tahmini toplam: `quantity` (sayı), `unit`
  (adet, paket, kg, g, lt, ml), `unitPrice` (TL, double; uygulamada kuruş).
  Satıra dokununca ya da menüden alt panel açılır. Üstte tahmini toplam;
  fiyatsız satır "?". Henüz analiz/test edilmedi.
- Karar: g ve ml'de birim fiyat kg ve lt başınadır. Toplama işaretliler de
  girer. Eski metin miktar okunur; anlaşılmazsa düzenlenene dek aynen görünür.
- Dikkat: `quantity` artık sayı yazıldığı için eski APK yeni ürünlü listeyi
  okuyamaz; evdeki telefonlar birlikte güncellenmeli.
- Yeni dosyalar: `lib/products/unit.dart`, `lib/products/estimate.dart`,
  `lib/format/quantity.dart`, `lib/widgets/amount_sheet.dart`,
  `test/amount_test.dart`.
- Aşama 4, sık alınanlar ve şablonlar: Liste'de saat simgesi (en çok
  eklenen 20 ürün, dokununca eklenir) ve yer imi simgesi (listeyi şablon
  olarak kaydet; şablonu listeye ekle ya da sil). Henüz analiz/test
  edilmedi.
- Yeni koleksiyonlar: `homes/{id}/products` (ürün sayacı: ad, `count`, son
  hali) ve `homes/{id}/templates` (`name`, `items`). `firestore.rules`
  güncellendi: konsola yeniden yapıştırılıp yayımlanmalı.
- Karar: birleştirmede listede alınmamış aynı ürün atlanır, miktarı
  değişmez. Sayaç yalnız bu aşamadan sonraki eklemeleri sayar. Reyon seçimi
  artık sayaçta da saklanır (silinen ürün unutulmaz).
- Yeni dosyalar: `lib/data/list_template.dart`,
  `lib/widgets/frequent_sheet.dart`, `lib/widgets/template_sheet.dart`,
  `test/template_test.dart`.
- Aşama 5, görev atama: `assignedTo` (üye kimliği). Satır menüsünde "Kişiye
  ata"; atanan kişi rozetle görünür, dokununca değişir. "Bana atananlar" çipi
  yalnız atama varken görünür; toplam ve ilerleme tüm listeyi sayar. Henüz
  analiz/test edilmedi. `firestore.rules` güncellendi: konsolda yayımlanmalı.
- Yeni dosyalar: `lib/widgets/assignee_picker.dart`, `test/assign_test.dart`.
- Aşama 6, tarihli çoklu listeler (plan 2.01.2027'de onaylandı):
  `homes/{id}/lists/{listId}` (title, date, createdAt, createdBy, status) ve
  altında `items`. `varsayilan` listesi belgesizdir, en üstte sabittir. Eski
  `items` yalnız kullanıcı dokununca taşınır. Fiş: açık liste, Fişler'den ise
  günü gelmiş aktif listeler. Liste silme yok. `note` henüz eklenmedi.
  Henüz analiz/test edilmedi; `firestore.rules` yeniden yayımlanmalı.
- Yeni dosyalar: `lib/data/shopping_list.dart`,
  `lib/screens/lists_screen.dart`, `test/lists_test.dart`.
- Aşama 7, ev bildirimi (FCM): iptal edildi (2.01.2027). Cloud Function,
  `functions/` ve `firebase_messaging` yok.
- Aşama 8, hatırlatıcılar: Listeler'de zil → "Bildirimlerim" (ekle, aç/kapat,
  düzenle, sil). Sabit: tek tarih-saat. Değişken: birden çok tarih-saat ve/veya
  tekrar (her gün, hafta içi, haftalık). Analiz/test edilmeden yazıldı
  (kullanıcının isteği); derlenmedi, telefonda denenmedi.
- Koleksiyon: `homes/{id}/reminders` (`title`, `createdBy`, `type`,
  `scheduledAt` ya da `times[{dateTime}]` + `recurrence{rule, days?, time}`,
  `isOn`). `firestore.rules` güncellendi: konsolda yayımlanmalı.
- Karar: hatırlatıcı kişiseldir, yalnız oluşturanın cihazında çalar. Saat
  yaklaşık (birkaç dakika sapabilir), UTC ile kurulur. En yakın 60 bildirim
  kurulur (iOS sınırı 64).
- Karar: web'de yalnız sekme açıkken bildirim (tarayıcı ileri tarihli bildirim
  kuramaz); ayrı service worker yazılmadı. Web henüz çalıştırılamaz: `web/`
  klasörü ve web Firebase ayarı yok (ikisi de Aşama 9'da eklendi).
- Eski "İş çıkışı" hatırlatması açıksa ilk açılışta tekrarlayan hatırlatıcıya
  taşınır. Evden ya da hesaptan çıkınca cihazdaki bildirimler silinir.
- Yeni dosyalar: `lib/reminders/`, `lib/widgets/reminder_keeper.dart`,
  `lib/screens/reminders_screen.dart`, `lib/screens/reminder_form_screen.dart`,
  `test/reminder_test.dart`, `test/reminders_screen_test.dart`.
  `screens/reminder_screen.dart` silindi.
- `proguard-rules.pro`: zamanlanan bildirimler release'de bozulmasın diye
  koruma kuralları eklendi (önlem, hata görülmedi).
- Sıradaki: kuralları yayımla → `apk.yml` ile derle, analiz ve testler (1-6 ve
  8) → telefonda 2 dakika sonrasına hatırlatıcı kurup uygulamayı kapatarak
  dene → onaydan sonra Aşama 9 (web OCR; web Firebase ayarı gerekir).
- Aşama 9, web OCR (2.01.2027, kullanıcı isteğiyle analizsiz): `OcrService`
  koşullu import ile telefonda ML Kit, web'de `flutter_paddle_ocr_v5` 0.0.3.
  Güveni 0,5 altındaki satır atılır. Dart derlenmedi, test çalıştırılmadı;
  web'de okuma hiç denenmedi.
- Karar: model PP-OCRv5 değil PP-OCRv6 (`lang: 'tr'`). paddleocr-js 0.4.2'de
  v5 Türkçe'yi reddediyor (Node'da denendi). Ayar `ocr_service_web.dart` içinde.
- Karar: web paketi `pubspec.yaml`'a yalnız `bash tool/prepare.sh web` ile
  eklenir (eklentinin Android/iOS yerel kodu APK'ya girmesin). Android
  hazırlığında `ocr_service_web.dart` analiz dışıdır.
- Bundle: `tool/web_ocr/prepare_web.sh` (paddleocr-js 0.4.2, onnxruntime-web
  1.24.3, esbuild 0.28.2; `npm install` yalnız bu klasörde serbest). Yaklaşık
  10 MB. Wasm jsDelivr'den, modeller Baidu CDN'den ilk okumada iner.
- Doğrulanmadı: eklentinin `window.PaddleOCR`'ı nasıl çağırdığı (kaynağı
  okunamadı; `create` ve `PaddleOCR.create` adlarının ikisi de veriliyor).
- Web denemesi: `bash tool/prepare.sh web` → `flutter run -d chrome`.
  `apk.yml` değişmedi; `ocr_service_web.dart`'ı derlemez ve analiz etmez.
- Sıradaki: Android için `apk.yml` ile derle, analiz ve testler (1-6, 8, 9) →
  web derlemesi ve denemesi → onaydan sonra son CLAUDE.md bölümleri
  (Firestore şeması, Cloud Functions: yok, değişen dosyalar, web, OCR).
