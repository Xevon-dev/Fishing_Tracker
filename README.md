

## Вимоги

Інструкція описує локальний запуск **Android-застосунку** з комп’ютера на Windows, macOS або Linux.

| Інструмент | Вимоги |
| --- | --- |
| [Flutter SDK](https://docs.flutter.dev/install) | Версія з Dart **3.14.x або новішим 3.x**, відповідно до `pubspec.yaml` |
| [Android Studio](https://developer.android.com/studio) | Android SDK, SDK Platform-Tools і Command-line Tools через SDK Manager |
| [Python](https://www.python.org/downloads/) | Рекомендовано 3.12 |
| [PostgreSQL](https://www.postgresql.org/download/) | Рекомендовано 16 або новіший, локальний сервер має бути запущений |
| [Git](https://git-scm.com/downloads) | Для завантаження репозиторію |
| Пристрій | Android-телефон із USB debugging або запущений Android Emulator |

На Windows додайте Python у `PATH` під час встановлення. На Linux може знадобитися окремий пакет `python3-venv`. На всіх ОС додайте Flutter `bin` та Android SDK `platform-tools` у `PATH`.

Перевірте налаштування та прийміть ліцензії Android SDK:

```bash
git --version
flutter --version
flutter doctor --android-licenses
flutter doctor
```

## 1. Завантажити проєкт

Команди однакові для всіх ОС:

```bash
git clone --branch demo/presentation https://github.com/Xevon-dev/Fishing_Tracker.git
cd Fishing_Tracker
```

Далі **корінь проєкту** означає папку з `pubspec.yaml` і каталогом `backend`.

## 2. Підготувати PostgreSQL

Відкрийте `psql` під адміністратором вашого локального PostgreSQL:

- **Windows:** SQL Shell (psql) із меню «Пуск» або `psql -U postgres`.
- **macOS:** `psql -d postgres` для типової інсталяції Homebrew; для іншої інсталяції вкажіть свого адміністратора через `-U`.
- **Linux** `sudo -u postgres psql`.

Для нової локальної бази виконайте в `psql`:

```sql
CREATE USER fishtracker_user;
\password fishtracker_user
CREATE DATABASE fishtracker OWNER fishtracker_user;
\q
```

Команда `\password` попросить задати пароль. Він знадобиться в наступному кроці. Якщо користувач і база вже існують, використайте їхні дані та пропустіть створення.

## 3. Налаштувати підключення до бази

Створіть у редакторі файл **`backend/.env`** з таким вмістом:

```dotenv
DB_NAME=fishtracker
DB_USER=fishtracker_user
DB_PASSWORD=YOUR_DATABASE_PASSWORD
DB_HOST=127.0.0.1
DB_PORT=5432
```

Замініть `YOUR_DATABASE_PASSWORD` на пароль, який задали в PostgreSQL. Це приклад із заглушкою, а не готові облікові дані. Локальний `.env` ігнорується Git.

Якщо задана змінна `DATABASE_URL`, backend використовує її замість `DB_*`. Для запуску саме з локальною базою приберіть її з локального `.env` та середовища термінала.

## 4. Запустити backend

Виберіть команди для своєї ОС. Виконуйте їх **із кореня проєкту**. Активувати віртуальне середовище окремо не потрібно.

### Windows – PowerShell

```powershell
cd backend
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
.\.venv\Scripts\python.exe manage.py migrate
.\.venv\Scripts\python.exe manage.py runserver 0.0.0.0:8000
```

Якщо команда `py` недоступна, а потрібний Python доступний як `python`, створіть середовище командою `python -m venv .venv`.

### macOS / Linux – Terminal

```bash
cd backend
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python manage.py migrate
.venv/bin/python manage.py runserver 0.0.0.0:8000
```

Залиште цей термінал відкритим. Відкрийте [http://127.0.0.1:8000/health](http://127.0.0.1:8000/health). Очікувана відповідь:

```json
{"status": "ok"}
```

Цей endpoint перевіряє відповідь сервера. На головній адресі `/` сторінки немає, тому `404 Not Found` там є очікуваним.

## 5. Запустити застосунок

Відкрийте **другий термінал у корені проєкту**.

Підключіть телефон через USB, увімкніть USB debugging і підтвердьте дозвіл на телефоні. Або запустіть Android Emulator через Device Manager в Android Studio.

Для Windows, macOS і Linux:

```bash
flutter pub get
adb devices
flutter devices
adb reverse tcp:8000 tcp:8000
flutter run
```

У списку `adb devices` пристрій має бути зі статусом `device`. Якщо підключено кілька пристроїв, використайте їхній ID:

```bash
adb -s DEVICE_ID reverse tcp:8000 tcp:8000
flutter run -d DEVICE_ID
```

Застосунок за замовчуванням звертається до `http://127.0.0.1:8000`. `adb reverse` спрямовує цей порт із Android-пристрою на комп’ютер.

Після запуску зареєструйте акаунт. У новій локальній базі готових користувачів немає.

Під час `flutter run`: `r` – hot reload, `R` – повний перезапуск застосунку, `q` – завершення. Для зупинки backend натисніть `Ctrl+C` у його терміналі.

## Імпорт водойм у базу

Довідник містить **12 346 GeoJSON-об’єктів**. Після виконання міграцій запустіть імпорт із папки `backend`. Якщо сервер уже працює, відкрийте окремий термінал:

**Windows:**

```powershell
.\.venv\Scripts\python.exe manage.py import_water_bodies
```

**macOS / Linux:**

```bash
.venv/bin/python manage.py import_water_bodies
```

Команда читає `backend/fishing/data/water_bodies_lviv.geojson`, створює або оновлює записи за OSM ID та зберігає геометрію і властивості. Її не потрібно запускати перед кожним стартом сервера.

Наразі карта Flutter читає локальний файл `assets/geojson/water_bodies_lviv.geojson`. Імпорт у таблицю `WaterBody` заповнює серверний довідник; отримання цих водойм через API ще не підключене.

Джерело даних: [© OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ліцензія ODbL.

## Перевірки

Із кореня проєкту:

```bash
flutter analyze
flutter test
```

Перевірка конфігурації Django з папки `backend`:

```powershell
# Windows
.\.venv\Scripts\python.exe manage.py check
```

```bash
# macOS / Linux
.venv/bin/python manage.py check
```

