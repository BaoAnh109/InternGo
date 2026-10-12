# InternGo

InternGo là ứng dụng Android hỗ trợ tìm kiếm và quản lý cơ hội thực tập. Ứng dụng Flutter kết nối với API Node.js qua REST và Socket.IO; PostgreSQL lưu dữ liệu nghiệp vụ, Firebase quản lý danh tính và tệp riêng tư.

> **Trạng thái:** repository hiện chạy được trong môi trường phát triển cục bộ. Tài khoản Firebase thật, Brevo, Neon, Render và ký APK phát hành chưa được cấu hình. Các luồng còn cần nghiệm thu và quyết định nghiệp vụ đang mở được ghi trong [tiến độ](docs/progress.md) và [danh sách open items](docs/open-items.md).

## Mục lục

- [Tính năng và vai trò](#tính-năng-và-vai-trò)
- [Kiến trúc](#kiến-trúc)
- [Cấu trúc repository](#cấu-trúc-repository)
- [Yêu cầu môi trường](#yêu-cầu-môi-trường)
- [Chạy ứng dụng tại máy phát triển](#chạy-ứng-dụng-tại-máy-phát-triển)
- [Tài khoản và dữ liệu demo](#tài-khoản-và-dữ-liệu-demo)
- [API, realtime và database](#api-realtime-và-database)
- [Kiểm tra và build APK](#kiểm-tra-và-build-apk)
- [Cấu hình môi trường staging/production](#cấu-hình-môi-trường-stagingproduction)
- [Tài liệu dự án](#tài-liệu-dự-án)

## Tính năng và vai trò

Repository có các lát chức năng chính sau. Mức độ nghiệm thu từng luồng được cập nhật trong [`docs/progress.md`](docs/progress.md).

| Vai trò | Chức năng chính |
| --- | --- |
| Candidate | Hồ sơ và CV; khám phá, lưu và xem Job; gửi Application kèm snapshot hồ sơ; theo dõi Application và Interview; Chat, thông báo và gửi Job Report. |
| Recruiter | Quản lý Company và Job; xem, xử lý Application; lên lịch Interview và ghi Evaluation; Chat với Candidate theo quyền truy cập. |
| Admin | Xử lý Job Report, kiểm duyệt Job và thao tác quản trị có audit theo quyền được cấp. Tài khoản Admin demo không có capability mặc định. |

API kiểm tra danh tính Firebase, vai trò, trạng thái tài khoản, quyền sở hữu tài nguyên và trạng thái nghiệp vụ ở phía server. Việc ẩn một nút trên Flutter không thay thế kiểm tra quyền ở backend. CV, snapshot PDF và bằng chứng Report dùng quyền truy cập riêng tư.

## Kiến trúc

```mermaid
flowchart LR
  App[Flutter Android] -->|REST + Firebase ID token| API[Node.js / Express / TypeScript]
  App <-->|Socket.IO| API
  API --> DB[(PostgreSQL)]
  API --> Auth[Firebase Authentication]
  API --> Store[Firebase Storage riêng tư]
  API --> Mail[Brevo gửi OTP]
  Worker[Scheduler / outbox worker] --> DB
  Worker --> Push[Firebase Cloud Messaging]
```

- **Mobile:** Flutter, Riverpod, GoRouter, Dio, Firebase Auth/Messaging và Socket.IO.
- **Backend:** Node.js 24+, Express 5, TypeScript, Prisma, PostgreSQL, Socket.IO; worker riêng xử lý hết hạn và outbox.
- **Dịch vụ tích hợp:** Firebase Authentication, Firebase Storage riêng tư, Firebase Cloud Messaging và Brevo cho email OTP.
- **Cục bộ:** PostgreSQL 17 (Docker hoặc dịch vụ local), Firebase Auth/Storage Emulator và Android Emulator.
- **Dự kiến triển khai:** PostgreSQL trên Neon, API và worker trên Render, Firebase và Brevo theo từng môi trường. Xem [sơ đồ hệ thống](docs/architecture/system-architecture.md).

## Cấu trúc repository

```text
.
├── backend/                 # REST API, Socket.IO, worker, Prisma và seed
├── mobile/                  # Flutter app Android
├── database/                # PostgreSQL Docker Compose cho phát triển
├── scripts/                 # PowerShell setup, emulator và Android
├── docs/
│   ├── reference/           # Tài liệu nghiệp vụ và UI gốc
│   ├── business/            # Rules, enums, state machines, authorization
│   ├── database/            # ERD v1 và schema
│   ├── api/                 # OpenAPI v1, lỗi và realtime contract
│   ├── architecture/        # Kiến trúc và bảo mật
│   ├── deployment/          # Hướng dẫn local, Firebase, Neon, Render, APK
│   ├── adr/                 # Quyết định kỹ thuật
│   └── ui/                  # Design system và screen map
├── firebase.json            # Auth và Storage Emulator
├── storage.rules            # Firebase Storage rules
└── .env.example             # Danh sách biến cấu hình mẫu
```

## Yêu cầu môi trường

Các phiên bản đã dùng để chạy nghiệm thu cục bộ được ghi trong `docs/progress.md`. Cấu hình hiện tại dùng:

- Windows 10/11 và PowerShell 7+.
- Node.js 24 và npm 11.
- Flutter 3.47+, Dart 3.13.2+.
- JDK tương thích Android Gradle Plugin trong `mobile/android/`, Android SDK và Android Emulator hoặc thiết bị Android.
- PostgreSQL 17 hoặc Docker Desktop với Docker Compose.
- Firebase CLI (`firebase-tools`) để chạy Auth/Storage Emulator.

Không cần Firebase cloud credentials hay `firebase login` khi chỉ chạy emulator local. Khuyến nghị dùng Android Emulator API 34 cho luồng đã nghiệm thu.

## Chạy ứng dụng tại máy phát triển

### ⚡ Khởi động và Tắt dự án nhanh (1-Click)

Dự án đã tích hợp sẵn 2 file tiện ích ở thư mục gốc giúp bạn thao tác chỉ với 1 cú click chuột:

- **Khởi động dự án:** Nhấp đúp chuột vào file **`CHAY_DU_AN.bat`**. Hệ thống sẽ tự động cấu hình `.env`, kiểm tra thư viện, kích hoạt PostgreSQL, mở Firebase Emulators, khởi động Backend API, đồng bộ dữ liệu mẫu (seed), bật máy ảo Android và chạy ứng dụng Flutter.
- **Tắt toàn bộ dự án:** Nhấp đúp chuột vào file **`TAT_DU_AN.bat`**. Hệ thống sẽ tự động dừng Backend API, tắt Firebase Emulators, đóng ứng dụng Flutter trên thiết bị, tùy chọn tắt máy ảo Android và giải phóng toàn bộ RAM, Port.

---

> Các bước thủ công chi tiết bên dưới dành cho việc tùy biến từng phần qua PowerShell (từ thư mục gốc repository):

### 1. Tạo cấu hình local

```powershell
.\scripts\setup-local-env.ps1
```

Script tạo `.env` ở repository root nếu file chưa tồn tại. Cấu hình gồm database local, Firebase Emulator, catalog ví dụ, tài khoản demo và OTP HMAC secret ngẫu nhiên. `.env` đã được Git ignore; script giữ nguyên file `.env` hiện có.

### 2. Khởi động PostgreSQL

Với Docker Desktop:

```powershell
docker compose -f database/docker-compose.yml up -d
```

Compose tạo PostgreSQL 17 tại `localhost:5432`, database/user `interngo`, và volume giữ dữ liệu local. Mật khẩu mặc định trong Compose chỉ dành cho phát triển.

Hoặc dùng PostgreSQL 17 đã cài trên Windows. Mở PowerShell với quyền phù hợp rồi chạy:

```powershell
.\scripts\init-local-postgres.ps1
```

Script yêu cầu mật khẩu superuser `postgres` để tạo hoặc cập nhật database và role phát triển `interngo`.

### 3. Cài Firebase CLI và chạy emulator

Cài CLI nếu máy chưa có:

```powershell
npm install --global firebase-tools
```

Mở cửa sổ PowerShell riêng tại repository root:

```powershell
.\scripts\start-firebase-emulators.ps1
```

Auth Emulator lắng nghe cổng `9099`, Storage Emulator cổng `9199`. Dữ liệu emulator được lưu dưới `.tmp/firebase-data/` và không được commit.

### 4. Cài dependency, migrate, seed và chạy API

Mở cửa sổ PowerShell khác:

```powershell
Push-Location backend
npm install
npm run db:generate
npm run db:migrate:deploy
npm run db:seed
npm run dev
```

Seed cần PostgreSQL và cả Auth/Storage Emulator đang chạy. API mặc định chạy tại `http://127.0.0.1:4000`.

Kiểm tra liveness và readiness từ cửa sổ PowerShell khác:

```powershell
Invoke-RestMethod http://127.0.0.1:4000/api/health
Invoke-RestMethod http://127.0.0.1:4000/api/v1/health/ready
```

`/api/health` kiểm tra tiến trình API; endpoint readiness kiểm tra kết nối dependency cần thiết. Contract đầy đủ nằm trong [`docs/api/openapi.yaml`](docs/api/openapi.yaml).

### 5. Chạy ứng dụng Android

Tạo hoặc khởi động AVD Android trong Android Studio. Nếu máy có AVD `InternGo_API_34_Device`, có thể dùng:

```powershell
.\scripts\start-android-emulator.ps1
```

Sau khi Android khởi động xong, tại repository root chạy:

```powershell
.\scripts\run-android.ps1
```

Script cấu hình Flutter cho development, Firebase Auth Emulator và API host `10.0.2.2` (địa chỉ từ Android Emulator về máy host). Nếu API chạy trên máy khác trong LAN, truyền địa chỉ có thể truy cập từ emulator:

```powershell
.\scripts\run-android.ps1 -ApiBaseUrl http://192.168.1.20:4000/api
```

Nếu Gradle gặp lỗi Windows liên quan đến đường dẫn tạm hoặc pipe, script Android tự đặt `TEMP` và `TMP` vào `.tmp/` trong repository.

### 6. Chạy background worker (tuỳ chọn)

Worker chạy scheduler cho Job/Interview hết hạn và xử lý notification outbox. Mở cửa sổ riêng, từ repository root:

```powershell
Push-Location backend
npm run worker
```

### Cổng local

| Dịch vụ | Cổng mặc định | Ghi chú |
| --- | ---: | --- |
| PostgreSQL | `5432` | Docker Compose hoặc PostgreSQL local |
| Backend REST + Socket.IO | `4000` | REST prefix `/api`, contract v1 dưới `/api/v1` |
| Firebase Auth Emulator | `9099` | Client Android Emulator dùng host `10.0.2.2` |
| Firebase Storage Emulator | `9199` | Backend dùng host `127.0.0.1` trong cấu hình local |

## Tài khoản và dữ liệu demo

Seed tạo tài khoản tổng hợp cho Candidate, Recruiter và Admin, Company NovaTech Solutions, ba Job đang hoạt động, Application có snapshot PDF, Interview, Chat, Job đã lưu, In-App notifications và Report mẫu. Seed chỉ chạy khi backend ở development, project Firebase có tiền tố `demo-`, và Auth/Storage Emulator được cấu hình.

Email và mật khẩu demo được ghi trong [`docs/demo-accounts.md`](docs/demo-accounts.md). Chúng chỉ dùng với emulator; không dùng cho Firebase thật. Seed Admin không cấp quyền quản trị mặc định. Quy trình khởi tạo Admin môi trường thật được mô tả trong tài liệu tài khoản demo.

Ở development, mã OTP reset password được ghi ra console với nhãn `development-only`. Khi chạy ngoài development, adapter gửi email dùng Brevo và API không trả OTP trong response.

## API, realtime và database

- REST API contract: [`docs/api/openapi.yaml`](docs/api/openapi.yaml).
- Mã lỗi ổn định: [`docs/api/error-codes.md`](docs/api/error-codes.md).
- Socket.IO events, quyền truy cập và hành vi reconnect: [`docs/api/realtime.md`](docs/api/realtime.md).
- ERD và giải thích schema: [`docs/database/erd.md`](docs/database/erd.md), [`docs/database/schema.md`](docs/database/schema.md).
- Prisma schema và migration đã kiểm duyệt: `backend/prisma/schema.prisma` và `backend/prisma/migrations/`.

Để áp dụng các migration đã có lên database:

```powershell
Push-Location backend
npm run db:migrate:deploy
```

Khi thay đổi schema, cập nhật Prisma schema, tạo và review migration SQL, rồi cập nhật tài liệu ERD/schema/API liên quan. Không sửa migration đã được áp dụng ở môi trường dùng chung. PostgreSQL-specific index và constraint nằm trong migration SQL.

## Kiểm tra và build APK

### Backend

```powershell
Push-Location backend
npm run build
npm test
npm run db:verify-migration
npm run verify:realtime
Pop-Location
```

`db:verify-migration` cần database kiểm tra; `verify:realtime` cần các dịch vụ local tương ứng. Test suite backend chạy bằng Vitest.

### Flutter

```powershell
Push-Location mobile
flutter pub get
dart format .
flutter analyze
flutter test
flutter build apk --debug `
  --dart-define=APP_ENV=development `
  --dart-define=USE_FIREBASE_AUTH_EMULATOR=true `
  --dart-define=FIREBASE_PROJECT_ID=demo-interngo `
  --dart-define=FIREBASE_AUTH_EMULATOR_HOST=10.0.2.2 `
  --dart-define=FIREBASE_AUTH_EMULATOR_PORT=9099 `
  --dart-define=API_BASE_URL=http://10.0.2.2:4000/api
Pop-Location
```

APK debug được tạo tại `mobile/build/app/outputs/flutter-apk/app-debug.apk`. Đây là artifact local; thư mục `build/` không được đưa vào Git.

## Cấu hình môi trường staging/production

Không dùng `.env` local hoặc tài khoản demo cho môi trường thật. Đưa secrets vào secret store của nền tảng chạy backend và cấu hình riêng từng môi trường.

- **Neon/PostgreSQL:** cấu hình `DATABASE_URL` có TLS phù hợp; chạy migration như bước phát hành có kiểm soát. Xem [`docs/deployment/neon.md`](docs/deployment/neon.md).
- **Render:** cấu hình API service và worker, health check, biến môi trường và bước migration theo [`docs/deployment/render.md`](docs/deployment/render.md).
- **Firebase:** dùng cùng một Firebase project cho app Android và Firebase Admin; cấu hình Auth, bucket Storage riêng tư và FCM. Bỏ các biến emulator khỏi staging/production. Xem [`docs/deployment/firebase.md`](docs/deployment/firebase.md).
- **Brevo:** cấu hình `BREVO_API_KEY`, `BREVO_SENDER_EMAIL` và `BREVO_SENDER_NAME` để gửi OTP thật.
- **Android release:** cung cấp HTTPS `API_BASE_URL`, Firebase client settings và keystore qua quy trình bảo mật ngoài repository. Làm theo [`docs/deployment/android-release.md`](docs/deployment/android-release.md).

Không commit `.env`, Firebase Admin service account, khóa Brevo, database credentials hay keystore. `.env.example` chỉ mô tả tên biến và không chứa thông tin xác thực thật.

**Các quyết định nghiệp vụ vẫn mở không được xem là chính sách đã duyệt.** Ví dụ gồm thời hạn lưu/xoá dữ liệu, giới hạn bằng chứng Report, consent khi Apply, quy tắc sửa Job, và quyền Admin. Mọi giá trị development liên quan được gắn nhãn và phải được chủ nghiệp vụ duyệt trước khi dùng làm chính sách sản phẩm. Chi tiết tại [`docs/open-items.md`](docs/open-items.md).

## Tài liệu dự án

- [Kế hoạch triển khai](docs/implementation-plan.md) · [Tiến độ nghiệm thu](docs/progress.md)
- [Business rules](docs/business/business-rules.md) · [Enums](docs/business/enums.md) · [State machines](docs/business/state-machines.md) · [Authorization matrix](docs/business/authorization-matrix.md)
- [Open items](docs/open-items.md) · [Conflict log](docs/decisions/conflicts.md) · [Cross-check kết quả](docs/decisions/consistency-check.md)
- [System architecture](docs/architecture/system-architecture.md) · [Mobile architecture](docs/architecture/mobile-architecture.md) · [Backend architecture](docs/architecture/backend-architecture.md) · [Security](docs/architecture/security.md)
- [Design system](docs/ui/design-system.md) · [Screen map](docs/ui/screen-map.md)
- [Tài liệu tham chiếu gốc](docs/reference/)
