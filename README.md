# WarpSend

Кроссплатформенное приложение на **Flutter (Windows & Android)** для быстрой прямой передачи файлов между устройствами внутри локальной сети или через мобильную точку доступа (Wi-Fi Hotspot) без облаков и сторонних серверов.

## Как это работает под капотом

1. **Автообнаружение в локальной сети (mDNS / DNS-SD):**
   Каждое устройство поднимает TCP-сервер на свободном динамическом порту (`ServerSocket.bind(InternetAddress.anyIPv4, 0)`) и анонсирует себя в локальной сети через mDNS-сервис `_myfileshare._tcp` (`package:nsd`). Другие клиенты автоматически находят доступные узлы в подсети и резолвят их IPv4-адрес и порт без ручного ввода IP.
2. **Прямая потоковая передача поверх TCP-сокетов (`dart:io`):**
   - При отправке клиент устанавливает прямое TCP-соединение с выбранным устройством.
   - Первым кадром передаётся UTF-8 JSON-заголовок с метаданными файла (`{"name": "...", "size": ...}`), завершённый разделителем `\n`.
   - Сразу после разделителя файл читается и пересылается асинхронным байтовым потоком (`File.openRead()` → `Socket` → `IOSink`), что позволяет передавать большие файлы без выгрузки их целиком в оперативную память.

## Стек технологий

- **Язык и фреймворк:** Dart 3, Flutter (единая кодовая база под Android и Windows Desktop)
- **Сеть:** `dart:io` (`Socket`, `ServerSocket`, `InternetAddress`), `nsd` (mDNS / Network Service Discovery), `network_info_plus`
- **Управление состоянием:** `flutter_riverpod`
- **Файловая система и уведомления:** `file_picker`, `path_provider`, `permission_handler`, `flutter_local_notifications`, `shared_preferences`

## Структура `lib/`

- `services/discovery_service.dart` — регистрация и сканирование устройств в локальной сети по mDNS (`_myfileshare._tcp`), извлечение IPv4-адреса узла.
- `services/file_transfer_server.dart` — асинхронный TCP-сервер, разбор JSON-заголовка из входящего потока байтов и потоковая запись файла на диск.
- `services/file_transfer_client.dart` — TCP-клиент, резолв адреса, отправка метаданных и чанковый стриминг файла с отслеживанием прогресса.
- `services/notification_service.dart` — локальные уведомления о полученных файлах.
- `providers/settings_provider.dart` — хранение имени устройства и пользовательской папки загрузок.
- `home_page.dart`, `settings_page.dart`, `reg_page.dart` — пользовательский интерфейс.

## Запуск и сборка

```bash
flutter pub get

# Запуск на Windows
flutter run -d windows

# Сборка APK под Android
flutter build apk --release
```
