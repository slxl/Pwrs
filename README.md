# Pwrs

Slava Khlichkin
Senior iOS Developer
khlichkin@gmail.com


iOS weather app (UIKit + SwiftData) with location-aware loading, fallback координат, и cache-first read path.

## Screenshots

| Loaded | Loading | No Connection |
|--------|---------|---------------|
| <img src="Screenshots/weather_loaded.png" width="260"/> | <img src="Screenshots/weather_loading.png" width="260"/> | <img src="Screenshots/no_internet_connection.png" width="260"/> |

## Технологии и ограничения

- Язык: `Swift 5`
- UI: `UIKit` (без SwiftUI)
- Локальное хранилище: `SwiftData` (`WeatherCacheModel`)
- Минимальная версия iOS: `17.0` (ограничение из-за `SwiftData`)
- Зависимости: только системные фреймворки, внешних пакетов нет

## Структура проекта

- `Pwrs/App` - bootstrap (`AppDelegate`, `SceneDelegate`, `AppDependencies`)
- `Pwrs/Features/Weather/Data` - API клиент, репозиторий, cache repository, DTO
- `Pwrs/Features/Weather/Domain` - use case, mapping, feature config, domain models
- `Pwrs/Features/Weather/Presentation` - `ViewModel`, состояние экрана, форматтер, `ViewController`
- `Pwrs/Services/Location` - получение координат + fallback логика
- `Pwrs/Services/Networking` - HTTP transport, retry policy, типизация network ошибок
- `PwrsTests` - unit tests по ключевым сценариям (location/repository/use-case/formatter/view-model)

## Runtime-поток (сжатый)

1. `SceneDelegate` поднимает `AppDependencies.make()`.
2. DI собирает граф: `LocationService` + `WeatherAPIClient` + `WeatherCacheRepository` + `WeatherRepository` + `LoadWeatherUseCase` + `WeatherViewModel`.
3. `WeatherViewModel.load()` вызывает `LoadWeatherUseCase.loadWeather()`.
4. `LoadWeatherUseCase` резолвит координаты через `LocationProviding`.
5. `WeatherRepository`:
   - удаляет просроченный кэш;
   - читает валидный кэш по координатному ключу;
   - при miss делает параллельно `current` и `forecast`;
   - сохраняет payload в кэш с TTL;
   - возвращает источник (`network`/`cache`).
6. Presentation слой форматирует в `WeatherScreenPresentation`.

## Конфигурация фичи

`WeatherFeatureConfig`:

- `cacheTTL = 15 min`
- `forecastDays = 3`
- `hourlyDisplayLimit = 8`
- `locationAutoRefreshDistanceMeters = 5000`

## Локация и fallback

- Запрос локации через `CLLocationManager`.
- Если permission `denied/restricted` -> fallback на Москву (`55.7558, 37.6173`) с `fallbackReason.permissionDenied`.
- Если permission дан, но `requestLocation` не вернул координаты/ошибка -> fallback на Москву с `fallbackReason.locationUnavailable`.
- Если параллельно стартовал второй resolve flow -> сразу fallback (защита от leaked continuation и гонок).

## Сеть и ошибки

- Источник API: `https://api.weatherapi.com/v1`.
- Эндпоинты: `current.json`, `forecast.json`.
- Репозиторий делает запросы current/forecast конкурентно (`async let`).
- `HTTPClient` использует retry policy и маппит ошибки в `NetworkError`.
- Отмена задач переводится в `NetworkError.cancelled`, без ретраев после отмены.

## Секреты / окружение

- Сейчас API ключ задан в коде: `WeatherAPIConfiguration.default.apiKey`.
- Для production: вынести в build settings/`xcconfig` и не хранить секрет в репозитории.

## Запуск

```bash
xcodebuild -project "Pwrs.xcodeproj" -scheme "Pwrs" -configuration Debug -destination "platform=iOS Simulator,name=iPhone 16" build
```

Либо открыть `Pwrs.xcodeproj` в Xcode и запустить схему `Pwrs`.

## Тесты

```bash
xcodebuild test -project "Pwrs.xcodeproj" -scheme "Pwrs" -destination "platform=iOS Simulator,name=iPhone 16"
```

Текущий фокус тестов:

- permission flow / fallback в `LocationService`
- корректность маппинга weather DTO -> domain/presentation
- поведение `WeatherRepository` (cache hit/miss)
- состояния `WeatherViewModel`

## Что важно помнить при доработках

- `LocationService` и `WeatherViewModel` помечены `@MainActor`; не ломать actor-boundary.
- `WeatherCacheRepository` хранит JSON payload целиком; миграции `SwiftData` нужны при изменении модели.