# 📚 Қазақ әдебиеті дүкені — Kazakh Classic Book Shop

[![Flutter CI](https://github.com/Nurs8t/Bookstore/actions/workflows/flutter.yml/badge.svg)](https://github.com/Nurs8t/Bookstore/actions/workflows/flutter.yml)

Қазақ классикалық әдебиетін сатып алуға арналған Flutter мобильді қолданбасы.
Narxoz University · Cross-Platform Mobile Development · **Capstone Project**

## 💡 Питч
**Мәселе:** Қазақ классикасын (Әуезов, Есенберлин, Мүсірепов, Нұршайықов…) онлайн тауып,
сипаттамасын оқып, бірден сатып алатын ыңғайлы қазақ тіліндегі қолданба аз.
**Қолданушы:** студенттер, мұғалімдер және қазақ әдебиетін оқығысы келетін кез келген оқырман.
**Шешім:** Қазақ тіліндегі кітап каталогы — санат, таңдаулылар, себет, тапсырыстар; интернетсіз де жұмыс істейді.

## 📱 Скриншоттар
| Танысу (onboarding) | Кіру | Каталог |
|:---:|:---:|:---:|
| <img src="docs/screenshots/01_onboarding.jpg" width="230"> | <img src="docs/screenshots/02_login.jpg" width="230"> | <img src="docs/screenshots/03_catalog.jpg" width="230"> |
| **Тапсырыс беру** | **Профиль** | **Оқырман күнделігі (GPS)** |
| <img src="docs/screenshots/04_checkout.jpg" width="230"> | <img src="docs/screenshots/05_profile.jpg" width="230"> | <img src="docs/screenshots/06_diary.jpg" width="230"> |

*iPhone-да түсірілген (release build).*

## ✨ Мүмкіндіктер

**🔐 Кіру (AuthCubit)**
- Кіру экраны: `BlocConsumer<AuthCubit, AuthState>` — `listener` қатеде қызыл SnackBar шығарады және сәтті кіргенде каталогқа өтеді, `builder` жүктелу кезінде батырманың орнына спиннер көрсетеді
- Күйлер (Equatable): `AuthInitial`, `AuthLoading`, `AuthSuccess(username, email)`, `AuthError(message)`
- Кіру экранынан тіркелуге болады; тіркелген email мен құпиясөз арқылы қайта кіру. Құпиясөздің өзі сақталмайды — тек тұзды SHA-256 хэші
- «Қонақ ретінде жалғастыру» мүмкіндігі бар
- Secure Vault: сессия токені `flutter_secure_storage`-те (Keychain / KeyStore) шифрланып сақталады — қолданбаны қайта ашқанда кіру экраны шықпайды

**📖 Кітап каталогы**
- Тізім ↔ тор көрінісі (телефонда 2, планшетте 3, ПК-да 4 баған)
- Санат бойынша сүзгі
- Атауы немесе авторы бойынша іздеу (300 мс debounce — әр әріпке емес, теріп болғанда бір рет); нәтиже жоқ болса «Ештеңе табылмады» және «Іздеуді тазалау»
- Сұрыптау: танымал, бағасы (өсу / кему), рейтингі, атауы (А–Я)
- Pull-to-Refresh — каталог серверден қайта жүктеледі
- Swipe-to-Delete және «UNDO» арқылы кітапты орнына қайтару
- Каталог бос болса — «Қалпына келтіру» батырмасы серверден қайта жүктейді

**📘 Кітап мәліметтері**
- Мұқаба, «Бестселлер» баннері және бетбелгі
- Рейтинг, санат пен тақырып белгілері, толық сипаттама
- Төменде тұрақты «Себетке қосу» батырмасы

**☁️ REST API**
- Каталог кітаптарды өз API-ымыздан жүктейді: [`api/books.json`](api/books.json) (`http.get`, 10 с timeout, 200/404/500 өңдеу)
- **Open Library REST API** ([openlibrary.org](https://openlibrary.org/dev/docs/api/search)) — нағыз бұлттық API: кітап бетіндегі «Open Library-де» бөлімі `GET /search.json?author=…` арқылы автордың әлемдік каталогтағы шығармаларын (мұқаба, жылы, басылым саны, қазақша басылымы бар ма) көрсетеді; қазақша аты-жөні латынға транслитерацияланады, табылмаса — тегімен қайта іздейді; 3 күй: спиннер → мұқабалар тізімі → қате + «Қайта көру»
- Type-safe `Product.fromJson`: null-safe fallback, `(json['price'] as num).toDouble()`; int, double, String бағалар
- 3 күй (`CatalogBloc`): `CatalogLoading` → `CatalogLoaded` (Pull-to-Refresh) → `CatalogError` және «Қайта қосылу»
- Кітапты басқанда `Hero` анимациясы, фото-карусель (1 / 3 санағыш, анимацияланған нүктелер)
- Бөлісу: Deep Link `narxoz://store/product/{id}` және көшіру батырмасы

**📴 Офлайн режим**
- API-дан келген кітаптар SQLite кэшіне жазылады
- Интернет жоқ болса, каталог кэштен көрсетіледі: «Офлайн режим · Соңғы жаңарту» белгісі және «Қайта қосылу»
- Кэш бос болса (бірінші ашылу) — қате экраны және «Қайта қосылу»

**🛍 Себет пен таңдаулылар**
- Глобал себет — `CartBloc`: `AddProductEvent`, `RemoveProductEvent`, `DecrementProductEvent`, `ClearCartEvent` → `CartState(items, totalPrice, count)`; барлық экранда бірден жаңарады
- Себет пен таңдаулылар SQLite-та сақталады — қолданбаны жауып ашқанда орнында
- AppBar мен төменгі мәзірдегі тірі badge — `BlocBuilder<CartBloc, CartState>`
- Санын −/+ өзгерту, жеке өшіру, жалпы сома, «Тазалау»
- «Рәсімдеу» тапсырыс формасын ашады, тапсырыс «Профиль → Тапсырыстар тарихы» бөлімінде көрінеді

**🧾 Тапсырыс беру формасы**
- `Form` + `GlobalKey<FormState>`: аты-жөні, телефон, қала, мекенжай, пікір — әр өрістің өз валидаторы (`utils/validators.dart`)
- Телефон маскасы `+7 (701) 123-45-67` (`TextInputFormatter`); «8 701…» қойылса да дұрыс түзетіледі
- Жеткізу: курьер (1 000 ₸, 10 000 ₸-ден бастап тегін) немесе өзі алып кету — мекенжай өрістері тек курьерде көрінеді және тексеріледі
- Төлем тәсілі: картамен алған кезде / қолма-қол (карта деректері енгізілмейді)
- «Келесі жолы есте сақтау»: телефон мен мекенжай шифрланған қоймада, келесі тапсырыста форма өзі толады
- Қателер бірінші «Растау»-дан кейін ғана көрінеді, жіберу кезінде батырмада спиннер
- Жеткізу мәліметтері тапсырыспен бірге SQLite-қа жазылады (дерекқор v2, миграция ескі тапсырыстарды сақтайды)
- Таңдаулы кітаптар тізімі

**📸 Оқырман күнделігі (камера + GPS)**
- Кітаптың немесе оқыған жердің суреті: **камера** (`ImageSource.camera`) немесе **галерея** (`ImageSource.gallery`) — батырмалар немесе төменгі парақ (bottom sheet)
- Сығымдау: `imageQuality: 80`, `maxWidth: 1080`; алдын ала қарау `ClipRRect` + `Image.file(File(path))`, сурет жоқ болса — камера белгішесі
- GPS (`geolocator`): ендік, бойлық, дәлдік (± м), биіктік, уақыт; іздеу кезінде спиннер; сурет түскен соң координаттар автоматты түрде алынады
- **Мекенжай** (`geocoding`, reverse geocoding): координаттар «Жандосов көшесі, 55, Алматы» сияқты мекенжайға айналады; жазбамен бірге сақталады (дерекқор v4), тізімде, картада және жазба бетінде көрінеді; интернет болмаса — координаттар қалады
- Рұқсаттар: GPS өшірулі болса — `Geolocator.openLocationSettings()` терезесі; бас тартса — жазба координатсыз сақталады; «Қайта сұрамау» — қолданба баптауларын ашу (`openAppSettings`)
- Жазбаға кітап байланыстыруға болады (таңдаулылар мен сатып алынғандардан); кітап бетіндегі 📷 батырмасы күнделікті сол кітаппен ашады
- Офлайн: сурет `Documents/diary_photos` папкасына көшіріледі, метадеректер (файл аты, жазба, координаттар, уақыт) — SQLite `diary_entries` (дерекқор v3)
- Тізім: шағын сурет, жазба, `43.2389° N, 76.8897° E`, уақыт; басса — толық бет (Hero), солға сырғытса — өшіру
- **Оқу картасы** (`flutter_map`): координаттары бар жазбалар картада сурет-маркер ретінде
  - **Карта / Спутник** ауыстырғышы: OpenStreetMap немесе Esri спутниктік суреттері + жер атаулары (тегін, API кілтісіз)
  - Төмендегі **карусель**: сырғытса — карта сол нүктеге анимациямен «ұшады»; маркерді басса — карусель сол жазбаға ауысады
  - Масштаб батырмалары және «Барлық жазбаларды көрсету»
  - **Маршрут**: нүктені **Apple Maps**, **Google Maps** немесе **2GIS**-те ашу (`url_launcher`, https сілтемелері)
  - Жазба бетінде де «Картада көру» және «Маршрут» батырмалары

**🔐 Face ID / Touch ID** (`local_auth`)
- Баптаулар → Қауіпсіз қойма → «Face ID арқылы қорғау»: қосу да, өшіру де алдымен Face ID-мен расталады
- Қосулы болса, қолданба ашылғанда құлып экраны: Face ID сәтті → каталог; сәтсіз → қайталау; «Құпиясөзбен кіру» → сессия жабылып, кіру экраны
- Биометрия жоқ немесе тым көп сәтсіз әрекет болса — түсінікті хабар, қолданба құламайды
- Сессия токені бәрібір Keychain / KeyStore-да; Face ID — оған қосымша қорғау қабаты

**🔗 Deep Linking** (`app_links`)
- `narxoz://store/product/{id}` сілтемесі қолданбаны ашып, сол кітаптың бетін көрсетеді (қолданба жабық болса да, ашық болса да)
- iOS: `CFBundleURLSchemes` (Info.plist), Android: `intent-filter` (AndroidManifest.xml)
- Face ID құлпы тұрса, сілтеме құлып ашылғанша күтеді; кітап табылмаса немесе сілтеме қате болса — хабар
- Тексеру: `xcrun simctl openurl booted "narxoz://store/product/2"` (iOS симуляторы) немесе `adb shell am start -a android.intent.action.VIEW -d "narxoz://store/product/2"` (Android)

**🎨 Белгіше және ашылу экраны**
- Өз белгішеміз: ашық кітап және шаңырақ (`flutter_launcher_icons`, Android adaptive icon)
- Ашылу экраны: `flutter_native_splash` (жарық / қараңғы, Android 12+)
- Бастапқы суреттер — `assets/branding/`; нативті файлдарды GitHub Actions генерациялайды

**👤 Профиль**
- Тіркелу формасы: аты-жөні, email, құпиясөз және растау, рөл таңдау, хабарлама, шарттарды қабылдау
- Әр өрісті тексеру (валидация) және сәтті тіркелу диалогы
- «Мені есте сақта»: профиль `shared_preferences`-те сақталады; «Шығу» оны өшіреді
- Тапсырыстар тарихы: күні, сомасы, ішіндегі кітаптар

**⚙️ Баптаулар мен оқу жазбалары (офлайн)**
- Қараңғы тақырып: `shared_preferences` (`app_theme_dark_mode`), `runApp()`-тан бұрын жүктеледі — ақ экран жыпылықтамайды
- Көрсетілетін ат (`user_display_name`), әдепкі мән — «Guest User»
- Қаріп өлшемі: Кіші / Қалыпты / Үлкен / Өте үлкен (`app_text_size`) — бүкіл қолданбаға `MediaQuery.textScaler` арқылы, жүйе баптауына көбейтіледі
- Деректер: тапсырыстар тарихын және сақталған мекенжайды растаумен тазалау
- Оқу жазбалары: `NoteItem` → `toJson()` → `jsonEncode()` → бір кілт (`notes_list`); қосу, белгілеу, өшіру (+UNDO)
- Деректер қолданбаны толық жауып ашқанда (cold restart) бірден қалпына келеді

**🧭 Навигация**
- Төменгі мәзір: Кітаптар / Таңдаулылар / Себет / Профиль
- Деталь экранына толық объектіні беру, «артқа» батырмалары

## 🏗 Архитектура
```
UI (screens, widgets)
   │ BlocBuilder / BlocConsumer / context.read<…>().add(Event)
   │ context.watch / context.read (Provider)
   ▼
BLoC: Auth, Cart, Catalog, Favorites, Orders  +  Providers ─┐
   │                                     │
   ▼                                     ▼
BookRepository                     DatabaseHelper (SQLite)   SharedPreferences
   ├─▶ BookApiService ──▶ REST API         ▲                        ▲
   └─▶ SQLite кэш ─────────────────────────┘                        │
                                   Cart / Favorites / Orders   Settings / Notes / User
```
- **UI** деректің қайдан келетінін білмейді: тек провайдерден оқиды және әрекет жібереді.
- **Repository** API мен кэшті біріктіреді: интернет бар — API, жоқ — SQLite.
- **BLoC / Cubit** (кіру, себет, каталог, таңдаулылар, тапсырыстар): UI тек оқиға жібереді, күйді BLoC өзгертеді; күйлер өзгермейтін (immutable) және Equatable.
- **Clean Architecture**: UI → `CatalogBloc` → `BookRepository` → API / SQLite.
- **Provider** (баптаулар, жазбалар, профиль): shared_preferences-тегі қарапайым мәндер үшін.
- **Optimistic update**: себет пен таңдаулылар жадта бірден өзгереді, дерекқорға фонда жазылады.

## 💾 Деректерді сақтау
| Не | Қайда | Кесте / кілт |
|---|---|---|
| Себет | SQLite | `cart_items` |
| Таңдаулылар | SQLite | `favorites` |
| Тапсырыстар (жеткізу мәліметтерімен) | SQLite | `orders` (v2: `delivery_json`, `delivery_fee`) |
| Кітаптар кэші (офлайн) | SQLite | `products_cache` |
| Қараңғы тақырып | SharedPreferences | `app_theme_dark_mode` |
| Көрсетілетін ат | SharedPreferences | `user_display_name` |
| Оқу жазбалары (JSON) | SharedPreferences | `notes_list` |
| Тіркелген қолданушы (JSON) | SharedPreferences | `user_profile` |
| Аккаунттар (тұзды хэш) | **Keychain / KeyStore** (шифрланған; iOS-та қолданба қайта орнатылса да сақталады) | `accounts_v2` |
| Кіру сессиясының токені | **Keychain / KeyStore** (шифрланған) | `auth_session` |
| Соңғы жеткізу мекенжайы мен телефон | **Keychain / KeyStore** (шифрланған) | `last_delivery` |
| Қаріп өлшемі | SharedPreferences | `app_text_size` |
| Face ID қорғауы қосулы ма | SharedPreferences | `biometric_lock` |
| Күнделік жазбалары (координаттармен) | SQLite | `diary_entries` |
| Күнделік суреттері | Файл жүйесі | `Documents/diary_photos/*.jpg` |
| Бұлттағы аккаунт | **Firebase Authentication** (email + құпиясөз) | — |
| Пайдаланушы профилі | **Cloud Firestore** | `users/{uid}` |
| Тапсырыстар (бұлттағы көшірме) | **Cloud Firestore** | `users/{uid}/orders` |

Құпиясөздің өзі ешқайда сақталмайды — тек тұзды SHA-256 хэші. Сессия токені сияқты құпия деректер шифрланбаған SharedPreferences-те емес, Keychain / KeyStore-да (`flutter_secure_storage`).

**Firebase:** кіру мен тіркелу алдымен Firebase Auth арқылы өтеді; профиль мен тапсырыстар Cloud Firestore-ға жазылады. `firestore.rules` әр пайдаланушыға тек өз `users/{uid}` деректерін ашады. Интернет жоқ болса немесе Firebase бапталмаса, қолданба жергілікті режимде (SQLite + Keychain) жұмыс істей береді.

## 🗂 Папка құрылымы
```
api/books.json                 # кітаптар API-ы (JSON)
lib/
├── main.dart                  # SharedPreferences алдын ала жүктеу → MultiBlocProvider + MultiProvider → MaterialApp
├── blocs/                     # auth/, cart/, catalog/, favorites/, orders/, diary/
├── models/                    # Book, Product, CartItem, OrderRecord, NoteItem, UserProfile
├── providers/                 # User, Settings, Notes
├── repositories/              # BookRepository (API + офлайн кэш)
├── services/                  # BookApiService, OpenLibraryService (http), DatabaseHelper (SQLite), FirebaseAuthGateway, FirestoreCloudStore, DeepLinkService…
├── screens/                   # login, root, catalog, book_detail, favorites, cart, checkout, orders, profile, registration, settings, diary
├── widgets/                   # BookListTile, BookGridCard, BookCover, TagChip, EmptyState, ErrorState, ShareLinkSheet, CartBadgeButton…
└── utils/                     # AppTheme (жарық/қараңғы), formatPrice
test/                          # модельдер, API, SQLite, BLoC (bloc_test), провайдерлер
```

## 🛠 Технологиялар
Flutter · Dart 3 · `flutter_bloc` + `equatable` · `provider` · `http` · `sqflite` · `shared_preferences` · `flutter_secure_storage` · `crypto` · `image_picker` · `geolocator` · `permission_handler` · `path_provider` · `local_auth` · `flutter_map` · `latlong2` · `url_launcher` · `geocoding` · `app_links` · `firebase_core` · `firebase_auth` · `cloud_firestore` · `flutter_launcher_icons` · `flutter_native_splash` · `flutter_test` + `bloc_test` + `sqflite_common_ffi`

## ▶️ Іске қосу
```bash
flutter pub get
flutter run
flutter test        # барлық тесттер
```
Кітап мұқабалары API арқылы GitHub-тан жүктеледі. Сурет жоқ немесе интернет болмаса, қолданба құламайды — placeholder көрсетіледі.

## ✅ Қолмен тексеру
**Overflow тесті:** `flutter test test/overflow_test.dart` — 11 экран 4 құрылғыда (iPhone SE 320×568, iPhone 15, көлденең телефон, iPad) қалыпты және ×1.3 қаріппен, сондай-ақ каталог торы мен қараңғы тақырып. «RenderFlex overflowed» шықса, тест құлайды.

**CI (GitHub Actions):** `.github/workflows/flutter.yml` — әр `git push` сайын GitHub өз серверінде `flutter pub get`, `flutter analyze` және `flutter test` іске қосады. Нәтижесі жоғарыдағы белгіде (badge) және репозиторийдің **Actions** қойындысында.

**Cold restart:** себетке кітап қосу, ♡ басу, тіркелу («Мені есте сақта»), қараңғы тақырыпты қосу, жазба қосу → қолданбаны толық жабу → қайта ашу: барлығы орнында, қолданба бірден қараңғы ашылады.

**Ұшақ режимі:** интернетпен бір рет ашу → Wi-Fi өшіріп қайта ашу: каталог «Офлайн режим» белгісімен кэштен көрсетіледі → Wi-Fi қосып «Қайта қосылу»: тізім серверден жаңарады.

## 🛣 Жоспар
- [x] UI, навигация, себет (Provider)
- [x] REST API, 3 UI күйі, Hero, карусель, Deep Link
- [x] SQLite, офлайн кэш, тапсырыстар тарихы, SharedPreferences
- [x] BLoC: AuthCubit (кіру), CartBloc (себет)
- [x] Каталог CatalogBloc-та: Fetch / Refresh / FilterCategory / Remove / Restore
- [x] Іздеу (debounce) және сұрыптау — `SearchBooksEvent`, `SortBooksEvent`
- [x] Тапсырыс беру формасы (мекенжай, телефон валидациясы, жеткізу ақысы)
- [x] Overflow тесті: кішкентай / үлкен экран, үлкен қаріп
- [x] Баптаулар: қаріп өлшемі, деректерді тазалау, мекенжайды есте сақтау
- [x] Оқырман күнделігі: камера / галерея, GPS, рұқсаттар (Android + iOS)
- [x] Face ID / Touch ID құлпы, күнделік картасы
- [x] CI: әр push сайын GitHub Actions `flutter analyze` және `flutter test` іске қосады
