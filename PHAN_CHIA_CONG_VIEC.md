# PHÂN CHIA CÔNG VIỆC DỰ ÁN INTERNGO (DÀNH CHO 4 THÀNH VIÊN)

> **Tài liệu chi tiết đầy đủ xem tại:** [`docs/phan-chia-cong-viec.md`](docs/phan-chia-cong-viec.md)

---

## 🎯 NGUYÊN TẮC: FEATURE-BASED OWNERSHIP (QUẢN LÝ THEO CHỨC NĂNG)
Mỗi thành viên làm chủ **trọn vẹn 1 chức năng độc lập** xuyên suốt từ Giao diện Mobile (Flutter) ➡️ Backend API (Express/TypeScript) ➡️ Cơ sở dữ liệu (PostgreSQL/Prisma) ➡️ Kiểm thử (Test Suites).

```
Thành viên 1 ──> 🛡️ Chức năng Xác thực & Quản trị Admin
Thành viên 2 ──> 💼 Chức năng Khám phá Việc làm & Hồ sơ Ứng viên (CV Số)
Thành viên 3 ──> 📝 Chức năng Ứng tuyển, Tuyển dụng & Phỏng vấn
Thành viên 4 ──> 💬 Chức năng Chat Realtime, Thông báo & Hạ tầng CI/CD
```

---

## 👥 PHÂN CÔNG CỤ THỂ 4 THÀNH VIÊN

### 1️⃣ THÀNH VIÊN 1: Xác Thực, Phân Quyền & Quản Trị Hệ Thống (Admin)
- **Git Branch**: `feature/auth-and-admin`
- **Mobile UI**:
  - Giao diện Đăng ký, Đăng nhập, Quên mật khẩu OTP, nút xem mật khẩu (`mobile/lib/features/auth/auth_screens.dart`).
  - Chính sách điều hướng Guest / Candidate / Recruiter / Admin (`mobile/lib/features/auth/auth_route_policy.dart`).
  - Màn hình Quản trị viên: duyệt tin, xử lý tố cáo vi phạm, xem nhật ký kiểm toán, chuyển giao công ty (`mobile/lib/features/admin/admin_operations_screen.dart`).
- **Backend & DB**:
  - Module `backend/src/auth/` (Firebase token, OTP Brevo mailer, middleware phân quyền).
  - Module `backend/src/admin/` & `backend/src/reports/` (Audit trail, xử lý vi phạm).
  - Bảng DB: `User`, `Account`, `AuditLog`, `Report`.
- **Tests cần chạy**: `auth-router.test.ts`, `admin-router.test.ts`, `auth_route_policy_test.dart`, `admin_operations_screen_test.dart`.

---

### 2️⃣ THÀNH VIÊN 2: Khám Phá Việc Làm & Hồ Sơ Ứng Viên (CV Số)
- **Git Branch**: `feature/jobs-and-profile`
- **Mobile UI**:
  - Màn hình Khám phá việc làm, tìm kiếm, lưu tin, banner (`mobile/lib/features/jobs/candidate_jobs_screen.dart`).
  - Bộ lọc chuyên sâu theo ngành nghề, hình thức làm việc (`mobile/lib/features/jobs/candidate_browse_components.dart`).
  - Màn hình Hồ sơ cá nhân: kỹ năng, học vấn, upload CV, xem PDF Snapshot (`mobile/lib/features/profile/candidate_profile_screen.dart`).
- **Backend & DB**:
  - Module `backend/src/jobs/` (tìm kiếm, phân trang, lọc tin, gợi ý việc làm).
  - Module `backend/src/profile/` & `backend/src/files/` (cập nhật hồ sơ, lưu trữ CV, sinh PDF Snapshot bằng PDFKit).
  - Bảng DB: `Job`, `CandidateProfile`, `Skill`, `EducationHistory`, `SavedJob`, `Catalog`.
- **Tests cần chạy**: `jobs-router.test.ts`, `profile-router.test.ts`, `files-router.test.ts`, `candidate_jobs_screen_test.dart`.

---

### 3️⃣ THÀNH VIÊN 3: Tuyển Dụng, Nộp Đơn & Phỏng Vấn
- **Git Branch**: `feature/recruitment-and-interview`
- **Mobile UI**:
  - Luồng Nộp đơn ứng tuyển thực tập và xác nhận điều khoản (`mobile/lib/features/applications/application_screens.dart`).
  - Quản lý thông tin công ty và ảnh doanh nghiệp (`mobile/lib/features/company/company_screens.dart`).
  - Đăng và quản lý tin tuyển dụng của Recruiter (`mobile/lib/features/jobs/recruiter_job_screens.dart`).
  - Quản lý lịch phỏng vấn, dời lịch, hủy hẹn và bảng điểm đánh giá (`mobile/lib/features/interviews/interview_screens.dart`).
- **Backend & DB**:
  - Module `backend/src/applications/` (máy trạng thái: `SUBMITTED` ➡️ `REVIEWING` ➡️ `INTERVIEW` ➡️ `HIRED`/`REJECTED`, chống nộp trùng lặp).
  - Module `backend/src/interviews/` (ràng buộc lịch tương lai, hạn mức dời lịch, bảng điểm).
  - Module `backend/src/scheduler.ts` (tự động đóng tin quá hạn).
  - Bảng DB: `Company`, `Application`, `ApplicationHistory`, `Interview`, `InterviewSchedule`, `Evaluation`.
- **Tests cần chạy**: `applications-router.test.ts`, `interviews-router.test.ts`, `application_screens_test.dart`, `interview_screens_test.dart`.

---

### 4️⃣ THÀNH VIÊN 4: Giao Tiếp Realtime (Chat), Thông Báo & Vận Hành CI/CD
- **Git Branch**: `feature/chat-realtime-devops`
- **Mobile UI**:
  - Giao diện phòng chat 1-1 giữa Ứng viên & Nhà tuyển dụng, huy hiệu đếm tin chưa đọc.
  - Trung tâm thông báo hệ thống (`mobile/lib/features/notifications/notifications_screen.dart`).
- **Backend & Realtime**:
  - Server WebSocket Socket.IO (`backend/src/chat/socket.ts` & `backend/src/chat/router.ts`).
  - Bộ phát tín hiệu thông báo in-app (`backend/src/notifications/notification-dispatcher.ts`).
  - Bảng DB: `Conversation`, `Message`, `Notification`.
- **DevOps & CI/CD**:
  - Quản trị GitHub Actions CI/CD (`.github/workflows/ci.yml`).
  - Duy trì các file chạy 1-click `CHAY_DU_AN.bat` và `TAT_DU_AN.bat`.
  - Cấu hình triển khai Render Cloud (`deployment/render-free.yaml`) và Storage rules.
- **Tests cần chạy**: `chat-router.test.ts`, `notifications-router.test.ts`, `verify-realtime.mjs`, `chat_models_test.dart`.

---

## ⚡ BẢNG MA TRẬN PHÂN QUYỀN TRÁCH NHIỆM

| Thành viên | Tên Chức Năng | Thư mục Mobile | Thư mục Backend | Nhánh Git |
| :--- | :--- | :--- | :--- | :--- |
| **TV 1** | **Xác thực & Admin** | `features/auth/`, `features/admin/` | `src/auth/`, `src/admin/`, `src/reports/` | `feature/auth-and-admin` |
| **TV 2** | **Việc làm & Hồ sơ Ứng viên** | `features/jobs/`, `features/profile/` | `src/jobs/`, `src/profile/`, `src/files/` | `feature/jobs-and-profile` |
| **TV 3** | **Ứng tuyển & Phỏng vấn** | `features/applications/`, `features/interviews/`, `features/company/` | `src/applications/`, `src/interviews/`, `src/companies/` | `feature/recruitment-and-interview` |
| **TV 4** | **Chat Realtime & CI/CD** | `features/notifications/`, `features/chat/` | `src/chat/`, `src/notifications/`, `.github/` | `feature/chat-realtime-devops` |

---

## 🛡️ QUY TRÌNH KIỂM TRA TRƯỚC KHI MERGE CODE (PRE-PR)
Mỗi thành viên trước khi nộp Pull Request về nhánh `develop`:
```bash
# 1. Kiểm tra Backend
cd backend
npm run build
npm test

# 2. Kiểm tra Mobile
cd ../mobile
flutter analyze
flutter test
```
Khi GitHub Actions hiển thị **xanh (Pass toàn bộ)** thì tiến hành Merge.
