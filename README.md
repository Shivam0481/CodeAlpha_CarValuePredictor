<p align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter"/>
  <img src="https://img.shields.io/badge/FastAPI-009688?style=for-the-badge&logo=fastapi&logoColor=white" alt="FastAPI"/>
  <img src="https://img.shields.io/badge/YOLOv8-FF6F00?style=for-the-badge&logo=yolo&logoColor=white" alt="YOLOv8"/>
  <img src="https://img.shields.io/badge/Scikit--Learn-F7931E?style=for-the-badge&logo=scikit-learn&logoColor=white" alt="Scikit-Learn"/>
  <img src="https://img.shields.io/badge/MySQL-4479A1?style=for-the-badge&logo=mysql&logoColor=white" alt="MySQL"/>
  <img src="https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white" alt="Docker"/>
</p>

<h1 align="center">🚗 AutoValue AI — Car Value Predictor</h1>

<p align="center">
  <b>An AI-powered car valuation platform that combines ML price prediction with YOLOv8 computer vision for vehicle detection and damage assessment.</b>
</p>

<p align="center">
  <a href="#-features">Features</a> •
  <a href="#-architecture">Architecture</a> •
  <a href="#-tech-stack">Tech Stack</a> •
  <a href="#-getting-started">Getting Started</a> •
  <a href="#-api-reference">API Reference</a> •
  <a href="#-project-structure">Project Structure</a>
</p>

---

## ✨ Features

### 🎯 ML Price Prediction
- **Gradient Boosting Regressor** trained on real Indian used-car market data
- Predicts car selling price based on model, year, mileage, fuel type, and transmission
- Returns price in INR with **confidence score** and **market range** (±5%)
- Supports **36+ vehicle models** including Maruti, Honda, Toyota, and Hyundai cars

### 📷 AI Vision — Vehicle Detection
- **YOLOv8 Nano** model for real-time car detection in uploaded images
- Bounding box annotations with confidence scores
- Condition scoring based on detection confidence
- Automatic **condition-adjusted valuation** when vehicle details are provided

### 🔍 AI Vision — Damage Assessment
- **Multi-stage damage analysis pipeline** using three YOLOv8 models:
  - **Classification model** — Overall damage severity (minor / moderate / severe)
  - **Segmentation model** — Localized defect detection (scratches, dents, cracks, broken lights, shattered glass)
  - **General detection model** — Car identification sanity check
- Generates **annotated images** with color-coded damage overlays and segmentation masks
- Computes a **condition score (1–10)** combining all three stages
- Applies intelligent **discount factors** to base price based on condition

### 📊 Analytics Dashboard
- Total predictions count, average predicted price
- Most predicted brand tracking
- Recent prediction trend (last 5)

### 🗃️ Prediction History
- Full CRUD operations on past predictions
- Timestamps, vehicle details, and predicted prices stored in MySQL/SQLite
- Searchable and sortable history view in the Flutter frontend

---

## 🏗 Architecture

```
┌──────────────────────────────────────────────────────────┐
│                    Flutter Frontend                       │
│  (Riverpod · GoRouter · Dio · fl_chart · image_picker)   │
│                                                          │
│  ┌──────────┐  ┌──────────┐  ┌────────┐  ┌───────────┐  │
│  │ Landing  │  │ Predict  │  │ Vision │  │  History  │  │
│  │  Page    │  │  Page    │  │  Page  │  │   Page    │  │
│  └──────────┘  └──────────┘  └────────┘  └───────────┘  │
└──────────────────────┬───────────────────────────────────┘
                       │ REST API (HTTP / JSON)
                       ▼
┌──────────────────────────────────────────────────────────┐
│                   FastAPI Backend                         │
│                                                          │
│  ┌─────────────┐  ┌──────────────┐  ┌────────────────┐  │
│  │ ML Service  │  │ Vision Svc   │  │  Endpoints     │  │
│  │ (GBR Model) │  │ (YOLOv8 x3)  │  │  (REST API)    │  │
│  └─────────────┘  └──────────────┘  └────────────────┘  │
│                                                          │
│  ┌─────────────┐  ┌──────────────┐                      │
│  │ SQLAlchemy  │  │  Pydantic    │                      │
│  │   ORM       │  │  Schemas     │                      │
│  └──────┬──────┘  └──────────────┘                      │
└─────────┼────────────────────────────────────────────────┘
          │
          ▼
┌──────────────────┐
│   MySQL 8.0      │
│  (Docker / Local)│
└──────────────────┘
```

---

## 🛠 Tech Stack

| Layer | Technology | Purpose |
|-------|-----------|---------|
| **Frontend** | Flutter 3.x + Dart | Cross-platform UI (Web, macOS, mobile) |
| **State Management** | Riverpod | Reactive state & dependency injection |
| **Routing** | GoRouter | Declarative navigation |
| **HTTP Client** | Dio | API communication |
| **Charts** | fl_chart | Data visualization |
| **Backend** | FastAPI + Uvicorn | High-performance async REST API |
| **ML Model** | Scikit-learn (GradientBoostingRegressor) | Car price prediction |
| **Computer Vision** | Ultralytics YOLOv8 | Vehicle detection & damage assessment |
| **Damage Models** | HuggingFace Hub (cardd-yolov8s, car-damage-level-detection) | Pre-trained damage detection |
| **Database** | MySQL 8.0 + SQLAlchemy ORM | Persistent storage |
| **Containerization** | Docker + Docker Compose | One-command deployment |
| **Image Processing** | Pillow + OpenCV | Image handling & annotation |

---

## 🚀 Getting Started

### Prerequisites

- **Python 3.11+**
- **Flutter SDK 3.x+** (Dart SDK ≥ 3.11.5)
- **Docker & Docker Compose** (for database, or run MySQL locally)
- **Git**

### Option 1: Docker (Recommended)

Spin up the backend + MySQL database with one command:

```bash
# Clone the repository
git clone https://github.com/Shivam0481/CodeAlpha_CarValuePredictor.git
cd CodeAlpha_CarValuePredictor

# Start all services
docker-compose up --build
```

The API will be available at `http://localhost:8000`.

### Option 2: Manual Setup

#### Backend

```bash
# Create virtual environment
cd CodeAlpha_CarValuePredictor
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install dependencies
pip install -r backend/requirements.txt

# (Optional) Retrain the ML model
python train_model.py

# Start the backend server
cd backend
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

#### Frontend

```bash
cd frontend

# Install Flutter dependencies
flutter pub get

# Run on web
flutter run -d chrome

# Run on macOS
flutter run -d macos
```

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DATABASE_URL` | `mysql+pymysql://root:password@db:3306/autovalue_db` | MySQL connection string |

---

## 📡 API Reference

Base URL: `http://localhost:8000/api/v1`

### Price Prediction

#### `POST /predict`

Predict the market value of a car.

**Request Body:**
```json
{
  "brand": "swift",
  "model": "swift",
  "year": 2018,
  "fuel_type": "Petrol",
  "transmission": "Manual",
  "mileage": 35000
}
```

**Response:**
```json
{
  "predicted_price": 485000.00,
  "currency": "INR",
  "confidence": 92.5,
  "market_range": {
    "min": 460750.00,
    "max": 509250.00
  }
}
```

---

### Vehicle Detection

#### `POST /detect-vehicle`

Upload a car image for YOLOv8 vehicle detection + optional valuation.

**Form Data:**
| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `file` | image | ✅ | Car image (JPEG/PNG) |
| `model` | string | ❌ | Car model name (enables valuation) |
| `year` | int | ❌ | Manufacturing year |
| `mileage` | float | ❌ | Kilometers driven |
| `fuel_type` | string | ❌ | Petrol / Diesel / CNG |
| `transmission` | string | ❌ | Manual / Automatic |

**Response** includes detected vehicles, annotated image (base64), and condition-adjusted valuation.

---

### Damage Assessment

#### `POST /detect-damage`

Multi-stage AI damage analysis with valuation adjustment.

**Form Data:** Same as `/detect-vehicle`

**Response:**
```json
{
  "damage_detected": true,
  "severity": "Dent",
  "confidence": 78.5,
  "details": "Moderate damage detected. Found 1 scratch(es), 2 dent(s), 0 major defect(s). Damaged area ≈ 3.2% of surface.",
  "condition_score": 6,
  "annotated_image": "<base64-encoded-jpeg>",
  "detections": [...],
  "valuation": {
    "base_price": 485000.00,
    "adjusted_price": 388000.00,
    "condition_score": 6,
    "condition_label": "Fair",
    "discount_applied_percent": 20
  }
}
```

---

### History & Analytics

| Method | Endpoint | Description |
|--------|----------|-------------|
| `GET` | `/history` | List all predictions (paginated) |
| `GET` | `/history/{id}` | Get a single prediction |
| `DELETE` | `/history/{id}` | Delete a prediction |
| `GET` | `/analytics` | Dashboard analytics |
| `GET` | `/health` | Health check |

---

## 📁 Project Structure

```
CodeAlpha_CarValuePredictor/
│
├── backend/                        # FastAPI Backend
│   ├── app/
│   │   ├── main.py                 # App entry point & CORS config
│   │   ├── api/
│   │   │   └── endpoints.py        # REST API routes
│   │   ├── database/
│   │   │   └── database.py         # SQLAlchemy engine & session
│   │   ├── models/
│   │   │   └── models.py           # ORM models (Prediction table)
│   │   ├── schemas/
│   │   │   └── schemas.py          # Pydantic request/response schemas
│   │   └── services/
│   │       ├── ml_service.py       # ML inference (GBR pipeline)
│   │       └── vision_service.py   # YOLOv8 detection & damage analysis
│   ├── trained_model/
│   │   ├── model.pkl               # Trained ML pipeline
│   │   └── encoder.pkl             # Feature metadata & mappings
│   ├── requirements.txt            # Python dependencies
│   └── Dockerfile                  # Backend container config
│
├── frontend/                       # Flutter Frontend
│   ├── lib/
│   │   ├── main.dart               # App entry point
│   │   ├── core/
│   │   │   ├── theme.dart          # Design system & theme
│   │   │   └── routes.dart         # GoRouter configuration
│   │   ├── data/
│   │   │   └── api_service.dart    # Dio HTTP client & API calls
│   │   └── presentation/
│   │       ├── splash_screen.dart   # Animated splash screen
│   │       ├── landing_page.dart    # Hero landing page
│   │       ├── prediction_page.dart # Car valuation form + results
│   │       ├── vision_page.dart     # YOLOv8 vehicle & damage analysis
│   │       └── history_page.dart    # Prediction history & analytics
│   ├── pubspec.yaml                # Dart/Flutter dependencies
│   └── web/                        # Web-specific assets
│
├── database/
│   └── init.sql                    # MySQL initialization script
│
├── train_model.py                  # ML model training script
├── car data.csv                    # Training dataset (300+ samples)
├── docker-compose.yml              # Docker orchestration
├── .gitignore                      # Git ignore rules
└── README.md                       # This file
```

---

## 🧠 ML Model Details

| Aspect | Detail |
|--------|--------|
| **Algorithm** | Gradient Boosting Regressor (100 estimators) |
| **Features** | Car name, year, kms driven, fuel type, selling type, transmission, owners, mapped present price |
| **Preprocessing** | StandardScaler (numeric) + OneHotEncoder (categorical) via ColumnTransformer |
| **Target** | Selling price in Lakhs (INR) |
| **Evaluation** | R² score on 80/20 train-test split |
| **Deployment** | Serialized via joblib (`model.pkl` + `encoder.pkl`) |

### Supported Vehicle Models

> 800, Alto 800, Alto K10, Amaze, Baleno, Brio, Camry, Ciaz, City, Corolla, Corolla Altis, Creta, Dzire, Elantra, Eon, Ertiga, Etios Cross, Etios G, Etios GD, Etios Liva, Fortuner, Grand i10, i10, i20, Ignis, Innova, Jazz, Land Cruiser, Omni, S Cross, Swift, SX4, Verna, Vitara Brezza, Wagon R, Xcent

---

## 🔐 Damage Scoring System

The condition score (1–10) is computed through a multi-stage pipeline:

| Stage | Model | What it does |
|-------|-------|-------------|
| **Stage 1** | Classification (YOLOv8) | Overall severity: minor / moderate / severe |
| **Stage 2** | Segmentation (YOLOv8) | Localized defect detection + mask area calculation |
| **Stage 3** | General Detection (YOLOv8n) | Car identification confidence sanity check |

**Price adjustment** based on condition score:

| Score | Condition | Discount |
|-------|-----------|----------|
| 10 | Excellent | 0% |
| 8–9 | Good | 4–8% |
| 6–7 | Fair | 14–20% |
| 4–5 | Below Average | 30–40% |
| 1–3 | Poor | 50–70% |

---

## 👤 Author

**Shivam Rajput**
- GitHub: [@Shivam0481](https://github.com/Shivam0481)

---

## 📄 License

This project is for educational and demonstration purposes as part of the **CodeAlpha Internship**.

---

<p align="center">
  <b>Built with ❤️ using Flutter, FastAPI, and YOLOv8</b>
</p>
