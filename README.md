# InternGo - Nền Tảng Kết Nối & Quản Lý Thực Tập (Mobile App)

[![Flutter](https://img.shields.io/badge/Flutter-3.47+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Node.js](https://img.shields.io/badge/Node.js-24+-339933?logo=nodedotjs&logoColor=white)](https://nodejs.org)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.8+-3178C6?logo=typescript&logoColor=white)](https://www.typescriptlang.org)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-17-4169E1?logo=postgresql&logoColor=white)](https://www.postgresql.org)
[![Firebase](https://img.shields.io/badge/Firebase-Emulator_Suite-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Socket.IO](https://img.shields.io/badge/Socket.IO-Realtime-010101?logo=socketdotio&logoColor=white)](https://socket.io)

**InternGo** là ứng dụng di động Android kết hợp hệ thống Backend toàn diện, hỗ trợ sinh viên tìm kiếm cơ hội thực tập, nộp hồ sơ, kết nối phỏng vấn và trao đổi trực tiếp với nhà tuyển dụng trong thời gian thực.

Dự án được xây dựng theo kiến trúc phân tầng hiện đại: **Flutter (Client)** kết nối với **Node.js / Express REST API & Socket.IO (Server)**, cơ sở dữ liệu quan hệ **PostgreSQL 17**, xác thực & lưu trữ bảo mật qua **Firebase Suite**.

---

## ⚡ 1. Khởi động và Tắt dự án nhanh (1-Click)

Dự án đã được tích hợp sẵn 2 script tự động hóa ở thư mục gốc giúp giảng viên và người đánh giá có thể **chạy và tắt toàn bộ hệ sinh thái mà không cần gõ lệnh thủ công**:

### 🚀 Khởi động dự án: `CHAY_DU_AN.bat`
Chỉ cần **nhấp đúp chuột** vào file [CHAY_DU_AN.bat](file:///d:/HK1/Mobile/DoAn/CHAY_DU_AN.bat). Script sẽ tự động:
1. Tạo file cấu hình môi trường `.env` nếu chưa có.
2. Kiểm tra và cài đặt dependencies cho Backend (`npm install`) và Flutter (`flutter pub get`).
3. Tự động kiểm tra và khởi động dịch vụ cơ sở dữ liệu **PostgreSQL** (Port `5432`).
4. Khởi động **Firebase Emulators** (Port `9099` Auth, Port `9199` Storage).
5. Khởi động **Backend API Server** (Port `4000`) và tự động nạp dữ liệu mẫu (`db:seed`).
6. Bật **Máy ảo Android** (Android Emulator) và tự động biên dịch, khởi chạy ứng dụng **Flutter**.

### 🛑 Tắt toàn bộ dự án: `TAT_DU_AN.bat`
Khi muốn kết thúc phiên làm việc, **nhấp đúp chuột** vào file [TAT_DU_AN.bat](file:///d:/HK1/Mobile/DoAn/TAT_DU_AN.bat). Script sẽ tự động:
1. Dừng tiến trình Backend API (Port `4000`).
2. Dừng Firebase Emulators (Port `9099`, `9199`, `4400`).
3. Đóng các cửa sổ console dịch vụ của InternGo.
4. Đóng ứng dụng InternGo trên thiết bị Android.
5. Tùy chọn tắt máy ảo Android để giải phóng 3 - 6GB RAM cho máy tính.

---

## 🔑 2. Tài khoản Demo & Dữ liệu mẫu (Seed Data)

Hệ thống đã nạp sẵn bộ dữ liệu thử nghiệm phong phú (các công ty công nghệ, tin tuyển dụng, CV mẫu, lịch phỏng vấn, tin nhắn chat và báo cáo vi phạm):

| Vai trò | Họ tên hiển thị | Email đăng nhập | Mật khẩu phát triển |
| :--- | :--- | :--- | :--- |
| **Ứng viên (Candidate)** | Nguyễn Minh Anh | `candidate@interngo.dev` | `Candidate123!` |
| **Nhà tuyển dụng (Recruiter)** | Trần Hoàng Nam | `recruiter@interngo.dev` | `Recruiter123!` |
| **Quản trị viên (Admin)** | InternGo Demo Admin | `admin@interngo.dev` | `Admin123!` |

> [!IMPORTANT]
> **Lưu ý khi nhập mật khẩu trên ứng dụng:**
> - Hãy chuyển bộ gõ tiếng Việt (Unikey / EVKey) sang chế độ **tiếng Anh [E]** trước khi gõ để tránh bị gõ nhầm ký tự hoặc dính dấu tiếng Việt vào mật khẩu (`Candidate123!`).
> - Lưu ý gõ đúng tên miền email là **`@interngo.dev`** (có chữ `n`).
> - Nếu màn hình đang ở trang **Tạo tài khoản** (Đăng ký), bấm vào dòng chữ **"Đã có tài khoản? Đăng nhập"** ở dưới cùng để đăng nhập.

---

## 📱 3. Các tính năng chính theo vai trò

```
                          ┌──────────────────────────┐
                          │     HỆ THỐNG INTERNGO    │
                          └─────────────┬────────────┘
         ┌──────────────────────────────┼──────────────────────────────┐
         ▼                              ▼                              ▼
  [ ỨNG VIÊN ]                  [ NHÀ TUYỂN DỤNG ]              [ QUẢN TRỊ VIÊN ]
  • Tìm kiếm & lọc tin          • Quản lý hồ sơ doanh nghiệp    • Kiểm duyệt tin tuyển dụng
  • Nộp hồ sơ & snapshot PDF    • Đăng tin & quản lý tin đăng   • Xử lý báo cáo vi phạm
  • Quản lý CV & kỹ năng        • Xem & sàng lọc đơn ứng tuyển  • Nhật ký hệ thống (Audit)
  • Theo dõi lịch phỏng vấn     • Đặt lịch phỏng vấn & chấm điểm• Quản lý tài khoản
  • Chat trực tiếp với HR       • Chat trực tiếp với ứng viên   • Thống kê hệ thống
  • Nhận thông báo In-App       • Nhận thông báo thời gian thực
```

### 👨‍🎓 Ứng viên (Candidate)
- **Hồ sơ cá nhân & CV số:** Quản lý thông tin học vấn, kỹ năng, mục tiêu nghề nghiệp và xuất bản bản sao CV dạng PDF snapshot.
- **Khám phá việc làm:** Tìm kiếm việc làm thực tập theo từ khóa, ngành nghề, địa điểm, chế độ làm việc và mức trợ cấp.
- **Quy trình nộp đơn (Application):** Nộp hồ sơ ứng tuyển kèm lời giới thiệu và CV số; theo dõi tiến trình xét duyệt từ lúc nhận đơn đến phỏng vấn.
- **Lịch phỏng vấn:** Nhận thông báo lịch hẹn, xem hình thức (Online/Trực tiếp) và thông tin liên hệ.
- **Chat thời gian thực:** Trao đổi trực tiếp 1-1 với đại diện nhà tuyển dụng qua Socket.IO.
- **Lưu tin & Báo cáo:** Đánh dấu tin thực tập quan tâm, gửi báo cáo vi phạm nếu phát hiện tin tuyển dụng sai sự thật.

### 🏢 Nhà tuyển dụng (Recruiter)
- **Quản lý công ty:** Cập nhật thông tin doanh nghiệp, logo, mô tả văn hóa và quy mô.
- **Quản lý tin tuyển dụng:** Tạo mới, chỉnh sửa, đóng/mở tin tuyển dụng và thiết lập yêu cầu công việc.
- **Xét duyệt ứng viên:** Xem danh sách hồ sơ ứng tuyển, tải snapshot PDF của ứng viên, chuyển trạng thái đơn (Đã nhận, Đang xem xét, Mời phỏng vấn, Từ chối).
- **Điều phối phỏng vấn:** Thiết lập lịch phỏng vấn, cập nhật thời gian, địa điểm/link họp và ghi chú đánh giá kết quả sau phỏng vấn.
- **Giao tiếp tuyển dụng:** Nhắn tin trực tiếp với các ứng viên đã nộp đơn vào công ty.

### 🛡️ Quản trị viên (Admin)
- **Kiểm duyệt tin tuyển dụng:** Rà soát nội dung tin đăng của doanh nghiệp trước khi hiển thị công khai.
- **Xử lý khiếu nại & Báo cáo (Job Report):** Tiếp nhận và xử lý báo cáo sai phạm từ ứng viên đối với tin đăng hoặc doanh nghiệp.
- **Audit Logging:** Ghi vết mọi hành động quản trị quan trọng để đảm bảo tính minh bạch và an toàn dữ liệu.

---

## 🏗️ 4. Kiến trúc hệ thống & Công nghệ

```mermaid
flowchart TD
  subgraph Client [Tầng Mobile App - Flutter]
    App[Flutter Android App]
    RP[State Management: Riverpod]
    Router[Navigation: GoRouter]
    HTTP[Network: Dio Client]
    SocketClient[Realtime: Socket.IO Client]
  end

  subgraph Server [Tầng Máy Chủ - Node.js API]
    API[Express 5 / TypeScript Server]
    AuthGuard[Firebase ID Token Auth Middleware]
    RBAC[Phân quyền Role & Capability Guard]
    SocketServer[Socket.IO Gateway]
    PrismaORM[Prisma ORM]
    Worker[Background Worker / Scheduler]
  end

  subgraph Services [Cơ Sở Dữ Liệu & Dịch Vụ]
    DB[(PostgreSQL 17 Database)]
    FBAuth[Firebase Auth Emulator :9099]
    FBStore[Firebase Storage Emulator :9199]
  end

  App --> HTTP
  HTTP -->|REST Request + Firebase Token| API
  App --> SocketClient
  SocketClient <-->|WebSocket Realtime| SocketServer
  
  API --> AuthGuard
  AuthGuard -->|Verify Token| FBAuth
  API --> RBAC
  API --> PrismaORM
  PrismaORM --> DB
  API --> FBStore
  Worker --> DB
```

### Công nghệ cốt lõi:
- **Mobile Client:**
  - **Flutter & Dart:** Đảm bảo hiệu năng mượt mà 60fps trên Android với Impeller rendering engine.
  - **Flutter Riverpod:** Quản lý state hướng dữ liệu phản ứng (reactive), tự động đồng bộ hóa phiên đăng nhập và cache.
  - **GoRouter:** Quản lý điều hướng khai báo (declarative routing) với chính sách phân quyền tự động theo vai trò người dùng.
  - **Dio:** HTTP client xử lý tự động gắn Firebase ID Token vào Bearer Authorization header.
  - **Socket.IO Client:** Nhận và gửi tin nhắn chat, thông báo tức thì không cần polling.
- **Backend API:**
  - **Node.js & Express 5:** Xử lý các REST endpoint hiệu năng cao với TypeScript nghiêm ngặt.
  - **Prisma ORM:** Định nghĩa cấu trúc dữ liệu schema nhất quán, migration an toàn và query tối ưu.
  - **Socket.IO Server:** Quản lý phòng chat, trạng thái trực tuyến và tin nhắn thời gian thực.
  - **Worker/Scheduler:** Xử lý tự động đóng các tin tuyển dụng và lịch phỏng vấn đã quá hạn.
- **Cơ sở dữ liệu & Dịch vụ:**
  - **PostgreSQL 17:** Cơ sở dữ liệu quan hệ ACID mạnh mẽ, lưu trữ toàn bộ người dùng, công ty, tin tuyển dụng, đơn ứng tuyển, tin nhắn và audit log.
  - **Firebase Auth Emulator (Port 9099):** Xác thực người dùng, cấp và kiểm tra JWT ID token cục bộ hoàn toàn miễn phí.
  - **Firebase Storage Emulator (Port 9199):** Lưu trữ file CV PDF riêng tư.

---

## 📂 5. Cấu trúc thư mục dự án

```text
.
├── CHAY_DU_AN.bat             # [1-CLICK] Khởi động tự động toàn bộ hệ thống
├── TAT_DU_AN.bat              # [1-CLICK] Tắt và giải phóng toàn bộ dịch vụ
├── backend/                   # Mã nguồn Backend API & Worker
│   ├── prisma/                # Schema database & các file Migration SQL
│   │   ├── schema.prisma      # Định nghĩa mô hình dữ liệu Prisma
│   │   └── migrations/        # Lịch sử các bản migration đã kiểm duyệt
│   ├── src/                   # Source code TypeScript
│   │   ├── modules/           # Các module nghiệp vụ (auth, jobs, apps, chat...)
│   │   ├── server.ts          # Điểm khởi động Express server
│   │   └── worker.ts          # Tiến trình worker chạy ngầm
│   └── package.json           # Thư viện & kịch bản npm
├── mobile/                    # Mã nguồn ứng dụng Flutter Android
│   ├── android/               # Cấu hình Native Android, Gradle
│   ├── lib/                   # Source code Dart
│   │   ├── app/               # Điểm khởi động app, GoRouter
│   │   ├── core/              # Config, theme, mạng, tiện ích dùng chung
│   │   └── features/          # Giao diện & logic theo tính năng (auth, jobs, chat...)
│   └── pubspec.yaml           # Dependencies Flutter
├── database/                  # Cấu hình Docker Compose cho PostgreSQL 17
│   └── docker-compose.yml
├── scripts/                   # Bộ script PowerShell bổ trợ
│   ├── setup-local-env.ps1    # Thiết lập file .env ban đầu
│   ├── start-firebase-emulators.ps1 # Khởi động Firebase Auth/Storage
│   ├── run-android.ps1        # Chạy ứng dụng Flutter Android
│   ├── stop-project.ps1       # Script dừng hệ thống
│   └── init-local-postgres.ps1# Cấu hình PostgreSQL cục bộ
├── docs/                      # Tài liệu phân tích thiết kế chi tiết
│   ├── api/                   # Hợp đồng REST OpenAPI v1 & Socket.IO
│   ├── database/              # Sơ đồ quan hệ thực thể ERD & Schema
│   ├── business/              # Luật nghiệp vụ, State Machine, Quyền
│   └── demo-accounts.md       # Chi tiết tài khoản thử nghiệm
├── firebase.json              # Cấu hình cổng cho Firebase Emulators
└── .env.example               # Mẫu các biến môi trường
```

---

## 🛠️ 6. Hướng dẫn chạy thủ công từng phần (Dành cho Developer)

Nếu bạn muốn debug riêng từng phần hoặc không dùng file `.bat`, hãy thực hiện các bước sau trong terminal PowerShell:

### Bước 1: Khởi tạo file môi trường `.env`
```powershell
.\scripts\setup-local-env.ps1
```

### Bước 2: Khởi động Cơ sở dữ liệu PostgreSQL
Có thể chọn một trong hai cách:
- **Cách A (Docker Desktop):**
  ```powershell
  docker compose -f database/docker-compose.yml up -d
  ```
- **Cách B (PostgreSQL cài trực tiếp trên máy):**
  Bật service Windows `postgresql-x64-17` hoặc chạy:
  ```powershell
  .\scripts\init-local-postgres.ps1
  ```

### Bước 3: Khởi động Firebase Auth & Storage Emulators
Mở cửa sổ PowerShell mới:
```powershell
.\scripts\start-firebase-emulators.ps1
```
*(Firebase Auth sẽ lắng nghe tại `localhost:9099`, Storage tại `localhost:9199`)*.

### Bước 4: Chạy Backend API & Nạp dữ liệu mẫu
Mở cửa sổ PowerShell mới:
```powershell
Push-Location backend
npm install
npm run db:migrate:deploy
npm run db:seed
npm run dev
```
Kiểm tra API đã sẵn sàng:
```powershell
Invoke-RestMethod http://127.0.0.1:4000/api/health
Invoke-RestMethod http://127.0.0.1:4000/api/v1/health/ready
```

### Bước 5: Chạy ứng dụng Mobile Flutter
Khởi động máy ảo Android Studio, sau đó chạy:
```powershell
.\scripts\run-android.ps1
```
*Ghi chú: Khi chạy trong máy ảo Android, địa chỉ `10.0.2.2` đại diện cho `localhost` của máy tính.*

---

## 🧪 7. Kiểm thử & Đóng gói APK (Build Release)

### Kiểm thử Backend:
```powershell
Push-Location backend
npm test                     # Chạy unit tests & integration tests với Vitest
npm run db:verify-migration  # Kiểm tra tính toàn vẹn của migrations
Pop-Location
```

### Kiểm thử & Phân tích mã nguồn Flutter:
```powershell
Push-Location mobile
flutter analyze              # Kiểm tra cú pháp và quy chuẩn mã nguồn Dart
flutter test                 # Chạy bộ unit test của ứng dụng
Pop-Location
```

### Đóng gói file APK cài đặt:
```powershell
Push-Location mobile
flutter build apk --debug
Pop-Location
```
File APK hoàn chỉnh sẽ được tạo tại:
`mobile/build/app/outputs/flutter-apk/app-debug.apk`

---

## ❓ 8. Các vấn đề thường gặp & Cách xử lý (FAQ)

### 1. Tại sao nhập đúng mật khẩu nhưng ứng dụng báo "The password is invalid..."?
- **Nguyên nhân:** Bộ gõ tiếng Việt (Unikey / EVKey) đang bật chế độ tiếng Việt (Telex/VNI). Khi gõ mật khẩu có chứa ký tự hoa và số/ký tự đặc biệt (`Candidate123!`), bộ gõ đã biến đổi ký tự làm sai mật khẩu thực tế. Ngoài ra hãy kiểm tra bạn có gõ nhầm email thành `intergo.dev` (thiếu chữ `n`) hay không.
- **Khắc phục:** Nhấn `Ctrl + Shift` hoặc `Alt + Z` để chuyển Unikey về chế độ tiếng Anh **[E]** rồi nhập lại `Candidate123!`.

### 2. Màn hình mở lên hiện "Tạo tài khoản" (Đăng ký) thay vì "Đăng nhập"?
- **Khắc phục:** Bấm vào liên kết màu xanh ở dưới đáy màn hình: **"Đã có tài khoản? Đăng nhập"** để chuyển sang giao diện đăng nhập.

### 3. Cổng mạng (Port 4000, 9099, 5432) báo lỗi bị chiếm dụng (Address already in use)?
- **Khắc phục:** Nhấp đúp vào file [TAT_DU_AN.bat](file:///d:/HK1/Mobile/DoAn/TAT_DU_AN.bat) để tự động giải phóng tất cả các cổng bị kẹt.

---

## 📚 9. Tài liệu chi tiết của dự án

- [Kế hoạch triển khai & Tiến độ nghiệm thu](docs/progress.md)
- [Quy tắc nghiệp vụ (Business Rules)](docs/business/business-rules.md)
- [Ma trận phân quyền (Authorization Matrix)](docs/business/authorization-matrix.md)
- [Sơ đồ máy trạng thái (State Machines)](docs/business/state-machines.md)
- [Đặc tả REST API OpenAPI v1](docs/api/openapi.yaml)
- [Đặc tả Realtime Socket.IO](docs/api/realtime.md)
- [Bảng mã lỗi chuẩn hóa](docs/api/error-codes.md)
- [Sơ đồ thực thể cơ sở dữ liệu (ERD)](docs/database/erd.md)
- [Giải thích chi tiết Schema Database](docs/database/schema.md)
- [Danh sách tài khoản Demo & Quy trình Seed](docs/demo-accounts.md)

---
*Dự án Đồ án Chuyên ngành / Tốt nghiệp - Khoa Công nghệ Thông tin - Trường Đại học Công Thương TP.HCM (HUIT).*
