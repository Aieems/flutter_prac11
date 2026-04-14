# pr11_sem2 — Firebase Messenger (AES)

## Что реализовано (на 4)
- Регистрация/вход/выход (Firebase Authentication)
- Сохранение профиля пользователя в Firestore (`users/{uid}`)
- Список пользователей (без текущего) + поиск
- Личный чат 1:1 с уникальным `chatId`
- Отправка текстовых сообщений
- Обновление сообщений в реальном времени (Firestore `snapshots()`)
- Диалоговые пузырьки, разные стили для своих/чужих
- Время сообщения
- Запрет отправки пустых сообщений
- Превью последнего сообщения в списке пользователей

## На 5: шифрование сообщений
Перед сохранением сообщения выполняется **AES‑GCM (256)** на клиенте.
В Firestore хранится **только**:
- `c` — cipherText (base64)
- `n` — nonce (base64)
- `m` — mac/tag (base64)

Расшифровка выполняется при получении/отрисовке.

Файлы:
- `lib/services/crypto_service.dart`
- `lib/services/chat_service.dart`

## Настройка Firebase (обязательно)
1) Создайте проект в Firebase Console.
2) Добавьте Android и/или iOS приложение.
3) Скачайте конфиги:
- Android: `android/app/google-services.json`
- iOS: `ios/Runner/GoogleService-Info.plist`
4) Подключите Firebase в проект (обычно через FlutterFire CLI):

```bash
flutterfire configure
```

## Запуск

```bash
flutter pub get
flutter run
```

## Примечание по ключам
Секрет для derivation ключей чата задан строкой в `CryptoService._appSecret`.
Для защиты на практике нужен нормальный обмен ключами, но для лабораторной этого достаточно: в БД сохраняется только шифртекст.

# pr11_sem2

A new Flutter project.
