# Elite Fabrics - تطبيق الأقمشة الفاخرة

تطبيق متكامل لإدارة وطلب الأقمشة. يتضمن تطبيق موبايل (Flutter)، خادم API (Node.js)، ولوحة تحكم ويب.

## المكونات

| المكون | المسار | التقنية |
|--------|--------|---------|
| تطبيق الموبايل | `elite_app/` | Flutter (Android + iOS) |
| الخادم الخلفي | `elite_backend/` | Node.js + Express + MySQL |
| لوحة التحكم | `elite_admin/` | HTML + Bootstrap RTL + JS |
| قاعدة البيانات | `database/` | MySQL (utf8mb4) |

## المتطلبات

- **Node.js** 18+
- **MySQL** 8.0+
- **Flutter** 3.2+
- **Firebase** project (للإشعارات)

## التثبيت السريع

### 1. قاعدة البيانات

```bash
mysql -u root -p < database/schema.sql
```

### 2. الخادم الخلفي

```bash
cd elite_backend
cp .env.example .env
# عدّل .env بإعدادات قاعدة البيانات وكلمة السر
npm install
node server.js
```

عند أول تشغيل، افتح لوحة التحكم على `http://localhost:3000/admin` - سيظهر نموذج إنشاء حساب المدير تلقائياً.

### 3. Firebase (للإشعارات)

1. أنشئ مشروع في [Firebase Console](https://console.firebase.google.com/)
2. فعّل Cloud Messaging
3. حمّل ملف Service Account:
   - Firebase Console → Project Settings → Service Accounts → Generate New Private Key
   - احفظه كـ `elite_backend/firebase-service-account.json`
4. لأندرويد:
   - Firebase Console → Project Settings → Your Apps → Add Android App
   - Package name: `com.elitefabrics.elite`
   - حمّل `google-services.json` → ضعه في `elite_app/android/app/`
5. لـ iOS:
   - Firebase Console → Add iOS App
   - Bundle ID: `com.elitefabrics.elite`
   - حمّل `GoogleService-Info.plist` → ضعه في `elite_app/ios/Runner/`

### 4. تطبيق الموبايل

```bash
cd elite_app
```

عدّل عنوان الخادم في `lib/config/api_config.dart`:
```dart
static const String baseUrl = 'https://your-server.com/api';
```

```bash
flutter pub get
flutter run
```

### بناء للإنتاج

```bash
# Android APK
flutter build apk --release

# Android App Bundle (للمتجر)
flutter build appbundle --release

# iOS
flutter build ios --release
```

## SSL/HTTPS

لتفعيل HTTPS، أضف في `.env`:

```
SSL_KEY=/path/to/privkey.pem
SSL_CERT=/path/to/fullchain.pem
SSL_PORT=443
```

## نظام الصلاحيات

| النوع | الوصف |
|-------|-------|
| **مدير** (`admin`) | جميع الصلاحيات + إدارة الموظفين |
| **موظف** (`employee`) | صلاحيات محددة حسب الحساب |

الصلاحيات المتاحة: `dashboard`, `orders`, `fabrics`, `inventory`, `customers`, `banners`, `notifications`

مثال - موظف القص: صلاحيات `orders` + `inventory`

## API Endpoints

### عام (بدون مصادقة)
- `GET /api/fabrics` - قائمة الأقمشة
- `GET /api/fabrics/:id/colors` - ألوان القماش
- `GET /api/banners` - البنرات
- `GET /api/health` - فحص الخادم

### مصادقة المستخدم
- `POST /api/auth/register` - تسجيل جديد
- `POST /api/auth/login` - تسجيل دخول
- `GET /api/auth/profile` - الملف الشخصي
- `PUT /api/auth/profile` - تحديث الملف

### طلبات المستخدم
- `POST /api/orders` - طلب جديد (مباشر، بدون سلة)
- `GET /api/orders` - طلباتي
- `GET /api/orders/:id` - تفاصيل الطلب

### الإشعارات
- `POST /api/notifications/register-token` - تسجيل جهاز
- `POST /api/notifications/unregister-token` - إلغاء تسجيل

### لوحة التحكم (يتطلب مصادقة مدير/موظف)
- `POST /api/admin/login` - دخول لوحة التحكم
- `GET /api/admin/setup-check` - فحص أول إعداد
- `POST /api/admin/setup` - إنشاء أول مدير
- `GET /api/admin/dashboard` - إحصائيات
- CRUD: `/api/admin/fabrics`, `/api/admin/colors`, `/api/admin/orders`, `/api/admin/banners`, `/api/admin/customers`, `/api/admin/inventory`, `/api/admin/employees`
- `PUT /api/admin/orders/:id/status` - تحديث حالة (+ إشعار تلقائي)
- `POST /api/notifications/send` - إرسال إشعار

## مراحل الطلب

```
بالانتظار → تم القبول → قيد القص → قيد التوصيل → وصلت
```

عند تغيير الحالة من لوحة التحكم، يُرسل إشعار تلقائي للزبون.

## الميزات

### تطبيق الزبون
- تصفح الأقمشة مع فلتر التصنيف (محايدة/دافئة/باردة)
- بحث بالاسم أو الكود
- طلب مباشر (بدون سلة) - إدخال عدد الأمتار يدوياً
- لا توجد أسعار - فقط كميات بالأمتار
- تتبع حالة الطلب بـ 5 مراحل
- إشعارات فورية عند تحديث الطلب
- بنر إعلاني متحرك على الصفحة الرئيسية
- واجهة عربية RTL بالكامل

### لوحة التحكم
- لوحة معلومات بالإحصائيات
- إدارة الأقمشة والألوان مع رفع الصور
- تتبع المخزون بالأمتار
- إدارة الطلبات مع تغيير الحالة
- إرسال إشعارات للزبائن
- إدارة البنرات الإعلانية
- حسابات موظفين بصلاحيات مخصصة
- حسابات مدراء بصلاحيات كاملة

## الألوان

- الأساسي: `#1B3A2D` (أخضر داكن)
- الذهبي: `#C8A96E` (ذهبي)
- الخلفية: `#F5F0EB` (كريمي)

## هيكل المشروع

```
elite/
├── database/schema.sql
├── elite_backend/
│   ├── server.js
│   ├── db.js
│   ├── firebase.js
│   ├── setup.js
│   ├── middleware/auth.js
│   ├── routes/
│   │   ├── admin.js
│   │   ├── auth.js
│   │   ├── banners.js
│   │   ├── fabrics.js
│   │   ├── notifications.js
│   │   ├── orders.js
│   │   └── upload.js
│   ├── uploads/
│   ├── .env.example
│   └── package.json
├── elite_admin/
│   ├── index.html
│   ├── css/admin.css
│   └── js/admin.js
├── elite_app/
│   ├── lib/
│   │   ├── main.dart
│   │   ├── config/
│   │   ├── models/
│   │   ├── providers/
│   │   ├── services/
│   │   ├── screens/
│   │   └── widgets/
│   ├── assets/images/
│   ├── android/
│   ├── ios/
│   └── pubspec.yaml
└── README.md
```
