## Необхідне програмне забезпечення

- Flutter SDK та Android Studio;
- Python 3.12 або новіший;
- PostgreSQL;
- Git;
- Android Emulator або Android-пристрій з увімкненим USB debugging.

Перевірка Flutter:

```bash
flutter doctor
```

## Локальний запуск

### 1. Завантаження проєкту

```bash
git clone -b demo/presentation https://github.com/Xevon-dev/Fishing_Tracker.git
cd Fishing_Tracker
```

### 2. Створення бази даних

Створіть у PostgreSQL порожню базу з назвою `fishtracker`.

Через `psql`:

```bash
psql -U postgres -c "CREATE DATABASE fishtracker;"
```

### 3. Запуск backend

```bash
cd backend
python -m venv .venv
```

Windows PowerShell:

```powershell
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

Linux/macOS:

```bash
.venv/bin/pip install -r requirements.txt
```

Створіть локальний файл `backend/.env`:

```env
DB_NAME=fishtracker
DB_USER=postgres
DB_PASSWORD=пароль_від_postgres
DB_HOST=127.0.0.1
DB_PORT=5432
```

Файл `.env` містить локальні паролі та не повинен потрапляти в GitHub.

Застосуйте міграції та запустіть сервер.

Windows:

```powershell
.\.venv\Scripts\python.exe manage.py migrate
.\.venv\Scripts\python.exe manage.py runserver 0.0.0.0:8000
```

Linux/macOS:

```bash
.venv/bin/python manage.py migrate
.venv/bin/python manage.py runserver 0.0.0.0:8000
```

Backend буде доступний за адресою `http://127.0.0.1:8000`.

Перевірка стану сервера:

```text
http://127.0.0.1:8000/health
```

Очікувана відповідь:

```json
{"status": "ok"}
```

### 4. Запуск Flutter-застосунку

Відкрийте другий термінал у корені проєкту:

```bash
flutter pub get
```

Підключіть Android-пристрій по USB та перевірте його:

```bash
adb devices
```

Пробросьте локальний порт backend і запустіть застосунок:

```bash
adb reverse tcp:8000 tcp:8000
flutter run
```

### 5. Перевірка коду

```bash
flutter analyze
```

## Водойми Львова

GeoJSON-файл `assets/geojson/water_bodies_lviv.geojson` містить усі імпортовані водойми Львова.

Після виконання міграцій їх можна імпортувати в базу даних командою:

```bash
python manage.py import_water_bodies --replace
```



