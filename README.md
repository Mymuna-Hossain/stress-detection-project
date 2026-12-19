# Stress Detection Project

A multimodal stress detection application combining a **Django REST API** backend and a **Flutter** mobile/web frontend. It supports face emotion analysis, voice emotion/stress analysis, typing behavior analysis, combined stress reporting with JWT authentication, and guided relaxation exercises.

## Project Structure

```text
stress-detection-project/
├── .gitignore
├── README.md
├── backend/                 # Python, Django REST API & ML models/scripts
│   ├── manage.py
│   ├── requirements.txt
│   ├── .env.example
│   ├── stress_project/      # Django project configuration (settings, urls, wsgi, asgi)
│   ├── detection/           # Django REST API app (models, serializers, views, urls)
│   ├── ml_models/           # Trained ML models used by the API
│   │   ├── voice_model.pkl
│   │   └── stress_model.pkl
│   └── ml_training/         # Training scripts, datasets, and exploratory scripts
│       ├── voice/
│       └── typing/
└── mobile_app/              # Flutter mobile/web application
    ├── lib/
    ├── pubspec.yaml
    └── ...
```

## Backend Setup (Django)

1. Navigate to the backend folder and create a virtual environment:
   ```bash
   cd backend
   python3 -m venv .venv
   source .venv/bin/activate
   ```
2. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```
3. Configure environment variables:
   ```bash
   cp .env.example .env
   # Update SECRET_KEY and ALLOWED_HOSTS as needed
   ```
4. Run migrations and start the server:
   ```bash
   python manage.py migrate
   python manage.py runserver
   ```

## Mobile App Setup (Flutter)

```bash
cd mobile_app
flutter pub get
flutter run
```

## Main API Endpoints

- `POST /api/register/` — User registration
- `POST /api/login/` — Obtain JWT access/refresh tokens
- `POST /api/face-analysis/` — Facial emotion stress estimate
- `POST /api/voice-analysis/` — Voice emotion & stress analysis
- `POST /api/typing-analysis/` — Typing behavior stress prediction
- `POST /api/combined-analysis/` — Save combined stress report (authenticated)
- `GET/POST /api/stress/` — List or create stress reports (authenticated)
- `GET/PUT/PATCH/DELETE /api/stress/<id>/` — Manage a stress report (authenticated)

> Note: Stress scores produced by this project are experimental estimates and not a validated medical diagnosis.
