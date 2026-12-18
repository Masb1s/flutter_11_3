# Практична робота 11 (Частина 3): Комплексний мережевий Flutter-додаток

## Варіант: 1 - Менеджер задач з командами та офлайн-режимом

## APIs: ReqRes (авторизація) + JSONPlaceholder (задачі)

## Опис

Flutter-додаток для управління задачами з JWT-авторизацією, збереженням токена
в захищеному сховищі, автоматичним входом при запуску та офлайн-режимом на базі Hive.
Авторизація виконується через ReqRes API, CRUD задач - через JSONPlaceholder API.
При відсутності мережі відображаються кешовані дані з Hive, а нові задачі створюються
локально з тимчасовим ID.

## Архітектура

```text
lib/
├── main.dart
├── core/
│   ├── error/
│   │   └── app_exception.dart
│   ├── network/
│   │   ├── api_endpoints.dart
│   │   ├── dio_client.dart
│   │   └── interceptors/
│   │       ├── auth_interceptor.dart
│   │       ├── error_interceptor.dart
│   │       └── logging_interceptor.dart
│   └── storage/
│       ├── cache_service.dart
│       └── token_storage.dart
├── features/
│   ├── auth/
│   │   ├── domain/
│   │   │   └── auth_provider.dart
│   │   └── presentation/
│   │       ├── login_screen.dart
│   │       └── register_screen.dart
│   └── tasks/
│       ├── domain/
│       │   └── task_provider.dart
│       └── presentation/
│           └── tasks_screen.dart
└── shared/
    ├── models/
    │   ├── task.dart
    │   └── user.dart
    └── widgets/
        └── offline_banner.dart
```

## Моделі даних

User: id, email, firstName, lastName, avatar
- Методи: fromJson(), toJson(), геттер fullName

Task: id, userId, title, completed
- Методи: fromJson(), toJson(), copyWith()
- Enum TaskFilter: all, active, completed

## Реалізовані функції

- [x] POST /api/login - авторизація через ReqRes
- [x] POST /api/register - реєстрація через ReqRes
- [x] GET /api/users/2 - отримання профілю користувача
- [x] GET /todos?userId=2 - завантаження задач користувача
- [x] POST /todos - створення задачі
- [x] PUT /todos/{id} - оновлення назви або статусу виконання
- [x] DELETE /todos/{id} - видалення задачі
- [x] JWT токен у flutter_secure_storage
- [x] Auto-login при старті через AuthProvider.bootstrap()
- [x] Dio з BaseOptions (timeout 10s, validateStatus < 500)
- [x] AuthInterceptor (Bearer token + x-api-key: reqres-free-v1)
- [x] ErrorInterceptor (централізована обробка DioException)
- [x] SimpleLoggingInterceptor (логування у debug-режимі)
- [x] Provider + ChangeNotifier для стану авторизації та задач
- [x] Фільтрація задач: Всі / Активні / Виконані
- [x] Пошук за назвою задачі (локальна фільтрація)
- [x] Статистика: Всього / Активних / Виконано
- [x] LinearProgressIndicator для відсотка виконання
- [x] Офлайн-режим: кешування задач у Hive (tasks_user_<userId>)
- [x] Індикатор офлайн-режиму OfflineBanner з timestamp кешу
- [x] Створення задач офлайн з тимчасовим негативним ID
- [x] Позначка "Не синхронізовано (офлайн)" для локальних задач
- [x] Swipe-to-delete з confirmDismiss і діалогом підтвердження
- [x] Pull-to-refresh (працює навіть при порожньому списку)
- [x] Обробка помилок: timeout, connection error, 400/401/403/404/422/429/5xx
- [x] Empty state і Error state з кнопкою "Спробувати ще раз"
- [x] Валідація форми логіну та реєстрації
- [x] Очищення задач при logout
- [x] Null safety, без коментарів у коді

## Авторизація та зберігання токена

1. main() викликає Hive.initFlutter(), ініціалізує CacheService та DioClient
2. AuthProvider.bootstrap() перевіряє токен у TokenStorage (flutter_secure_storage)
3. Якщо токен є - GET /api/users/2 для перевірки валідності та отримання профілю
4. Успіх - статус authenticated, _AuthGate показує TasksScreen
5. Помилка - токени очищаються, статус unauthenticated, показується LoginScreen
6. При логіні/реєстрації токен зберігається в TokenStorage, AuthInterceptor додає Authorization: Bearer <token>

## Офлайн-режим та кешування (Hive)

Стратегія роботи:
- Перевірка мережі через connectivity_plus (checkConnectivity())
- Ключ кешу: tasks_user_<userId>
- Онлайн: GET /todos?userId=X -> збереження в Hive -> оновлення стану
- Офлайн: читання з Hive -> показ OfflineBanner з timestamp
- Після CRUD викликається _persist(), який оновлює Hive-кеш

Створення задачі офлайн:
- Тиимчасовий ID: -DateTime.now().millisecondsSinceEpoch
- UI позначає таку задачу як "Не синхронізовано (офлайн)"
- При наступному онлайн-refresh() локальні зміни скидаються (JSONPlaceholder не зберігає зміни)

## Обробка помилок

Класи винятків:
- AppException - універсальний виняток з message, statusCode, type
- ErrorInterceptor перетворює DioException у AppException з локалізованим повідомленням

| Ситуація | Що відбувається |
|----------|-----------------|
| Connection timeout | AppException('Час з'єднання вичерпано') |
| Receive/Send timeout | AppException('Час отримання/відправки вичерпано') |
| Немає з'єднання | AppException('Немає з'єднання з сервером') |
| HTTP 401 | AppException('Невірний email або пароль') |
| HTTP 404 | AppException('Ресурс не знайдено') |
| HTTP 5xx | AppException('Помилка сервера (5xx)') |
| Немає кешу офлайн | AppException('Немає з'єднання та кешованих даних') |

UI показує SnackBar при помилках CRUD, а при помилці завантаження списку - Error state з кнопкою retry.

## UI/UX

- Login screen: email, пароль, чекбокс "Запам'ятати мене", валідація, блок тестових даних ReqRes
- Register screen: email, пароль, підтвердження пароля, валідація
- Tasks screen:
  - AppBar з іменем користувача, кнопками оновлення та виходу
  - OfflineBanner при відсутності мережі
  - LinearProgressIndicator (тільки якщо є задачі)
  - Поле пошуку з кнопкою очищення
  - Чипи статистики: Всього / Активних / Виконано
  - FilterChip: Всі / Активні / Виконані
  - Список задач: Checkbox, редагування, Dismissible
  - FloatingActionButton.extended для додавання задачі
- Діалоги: нова задача, редагування, підтвердження видалення, підтвердження виходу
- Empty state: різні повідомлення для порожнього списку і порожнього пошуку

## Валідація форми

- Email: regex ^[\w.+-]+@[\w-]+\.[\w.-]+$
- Пароль: мінімум 5 символів
- Підтвердження пароля: має збігатися з основним полем
- Назва задачі: не порожня

## Важливо про JSONPlaceholder

JSONPlaceholder - це mock API. Він приймає POST, PUT, DELETE і повертає
коректні відповіді (201 Created, 200 OK), але НЕ зберігає зміни на сервері.
GET /todos завжди повертає оригінальні 200 задач.

Тому логіка UI така:
- POST - беремо повернений об'єкт і додаємо в локальний список
- PUT - замінюємо задачу в локальному списку
- DELETE - видаляємо з локального списку
- Кожна операція оновлює Hive-кеш (_persist)
- Pull-to-refresh перезавантажує з API (скидає локальні зміни)

## Виклики та рішення

1. Два різних API в одному Dio-клієнті
Авторизація на reqres.in, задачі на jsonplaceholder.typicode.com.
Рішення: BaseOptions.baseUrl вказує на ReqRes, для задач передається
Options(baseUrl: ApiEndpoints.tasksBaseUrl). Заголовок x-api-key додається
лише для reqres.in (перевірка options.uri.host).

2. JSONPlaceholder не зберігає зміни
POST/PUT/DELETE приймаються, але не впливають на GET.
Рішення: після успішної операції оновлюємо локальний список і Hive-кеш.
refresh() перезавантажує дані з сервера (скидає локальні зміни).

3. Офлайн-створення задачі з тимчасовим ID
Без мережі немає можливості отримати ID від сервера.
Рішення: тиимчасовий ID = -DateTime.now().millisecondsSinceEpoch.
Негативні ID відображаються в UI як "Не синхронізовано (офлайн)".

4. Ізоляція кешу між користувачами
Задачі різних користувачів не повинні змішуватися в Hive.
Рішення: ключ кешу tasks_user_${userId}. При зміні userId у setUser()
список задач очищається перед завантаженням.

5. Progress bar при порожньому списку
LinearProgressIndicator(value: completed / total) дає NaN при 0 / 0.
Рішення: показуємо індикатор лише коли totalCount > 0.

6. Pull-to-refresh на порожньому списку
RefreshIndicator не працює з порожнім ListView без прокрутки.
Рішення: ListView з AlwaysScrollableScrollPhysics і SizedBox(height: 40% екрана)
як єдиний елемент - список можна потягнути навіть коли задач немає.

7. Заголовок x-api-key для ReqRes
Сучасний ReqRes без API-ключа повертає 401.
Рішення: AuthInterceptor додає x-api-key: reqres-free-v1 для всіх запитів до reqres.in.

8. Swipe-to-delete з підтвердженням
Dismissible має показувати діалог перед видаленням.
Рішення: confirmDismiss повертає Future<bool> з результатом AlertDialog.
Якщо користувач скасував - елемент залишається в списку.

9. Очищення задач при виході
Після логауту задачі попереднього користувача не повинні залишатися в пам'яті.
Рішення: _logout() викликає TaskProvider.clear() перед AuthProvider.logout().

10. Конфлікт версій Android SDK з connectivity_plus
Плагін connectivity_plus 5.0.2 не проходив перевірку AAR metadata і вимагав
compileSdk >= 34, але всередині був скомпільований під 33.
Рішення: оновлено connectivity_plus до ^6.0.4 та встановлено compileSdk = 36
у android/app/build.gradle.kts. Метод checkConnectivity() у версії 6.x
повертає одиночний ConnectivityResult, тому порівняння залишено як
result != ConnectivityResult.none.

11. Сумісність з Java 17 та Gradle 9.x
Проєкт збирається на Gradle 9.x та Java 17.
Рішення: compileOptions і kotlin.compilerOptions.jvmTarget встановлено
у VERSION_17 / JVM_17.

## Тестові дані для ReqRes

- Логін: eve.holt@reqres.in / cityslicka
- Реєстрація: eve.holt@reqres.in / pistol

## Запуск проєкту

flutter pub get
flutter run

## Декларація використання ШІ

Під час виконання роботи використано інструмент DeepSeek.
Мета: отримати структуру проєкту з clean architecture, шаблони Dio з interceptors,
CacheService на Hive і офлайн-орієнтований CRUD.
Промпт: «Створи Flutter-додаток за варіантом 1 практичної роботи 11 (Частина 3):
Менеджер задач з JWT-авторизацією через ReqRes».
Згенерований код перевірено, запущено локально, виправлено помилки
(подвійна базова URL, тиимчасовий ID для офлайн-додавання, ключ кешу по userId,
прогрес-бар при порожньому списку, x-api-key для ReqRes, конфлікт
connectivity_plus з Android API 34+, перехід на connectivity_plus 6.0.4
та compileSdk 36), а також додання задач через JSONPlaceholder,
офлайн-режим на Hive і Provider - доопрацьовано самостійно.
Також ШІ використовувався для оформлення цього README.