# Elite Fabrics - تطبيق الأقمشة الفاخرة

## Project Structure

```
elite/
├── database/            # MySQL schema and seed data
│   └── schema.sql
├── elite_backend/       # Node.js + Express API
│   ├── server.js        # Entry point
│   ├── db.js            # MySQL connection pool
│   ├── setup.js         # Database initializer
│   ├── routes/          # API endpoints
│   │   ├── auth.js      # Customer auth (register/login)
│   │   ├── fabrics.js   # Fabric & color catalog
│   │   ├── orders.js    # Customer orders
│   │   ├── admin.js     # Admin panel API
│   │   └── upload.js    # Image upload
│   └── middleware/
│       └── auth.js      # JWT auth middleware
├── elite_app/           # Flutter mobile app (Android + iOS)
│   ├── pubspec.yaml
│   └── lib/
│       ├── main.dart
│       ├── config/      # Theme, API config
│       ├── models/      # Data models
│       ├── providers/   # State management
│       ├── screens/     # App screens
│       ├── widgets/     # Reusable widgets
│       └── services/    # API & storage services
└── elite_admin/         # Web admin panel (HTML/CSS/JS)
    ├── index.html
    ├── css/admin.css
    └── js/admin.js
```

## Setup Instructions

### 1. Database (MySQL)

```bash
# Create database
mysql -u root -p < database/schema.sql
```

### 2. Backend

```bash
cd elite_backend

# Configure environment
cp .env .env.local
# Edit .env with your MySQL credentials

# Install dependencies
npm install

# Initialize database with admin user
node setup.js

# Start server
npm start
```

Server runs on `http://localhost:3000`

Default admin: `admin` / `admin123`

### 3. Admin Panel

Open `http://localhost:3000/admin` in your browser.

### 4. Flutter App

```bash
cd elite_app

# Update API URL in lib/config/api_config.dart
# Set baseUrl to your server address

# Install dependencies
flutter pub get

# Run on device/emulator
flutter run
```

## API Endpoints

### Auth
- `POST /api/auth/register` - Customer registration
- `POST /api/auth/login` - Customer login
- `GET /api/auth/profile` - Get profile (auth required)

### Fabrics
- `GET /api/fabrics` - List fabrics (?category=neutral|warm|cold&search=...)
- `GET /api/fabrics/:id/colors` - List colors for a fabric

### Orders (auth required)
- `POST /api/orders` - Place order
- `GET /api/orders` - List my orders
- `GET /api/orders/:id` - Order details with tracking

### Admin (admin auth required)
- `POST /api/admin/login` - Admin login
- `GET /api/admin/dashboard` - Dashboard stats
- CRUD: `/api/admin/fabrics`, `/api/admin/colors`, `/api/admin/orders`
- `PUT /api/admin/orders/:id/status` - Update order status

## Features

### Customer App
- Browse fabrics with color filter (neutral/warm/cold)
- Search by color name or code
- Select meters and add to cart
- Account registration with name, phone, address
- Order placement and tracking
- Order status tracking (5 stages):
  - بالانتظار (Pending)
  - تم القبول (Accepted)
  - قيد القص (Cutting)
  - قيد التوصيل (Delivering)
  - وصلت (Delivered)

### Admin Panel
- Dashboard with stats
- Fabric management (CRUD)
- Color management with image upload
- Inventory tracking
- Order management with status updates
- Customer overview

## Brand Colors
- Primary: #1B3A2D (Dark Green)
- Accent: #C8A96E (Gold)
- Background: #F5F0EB (Cream)
