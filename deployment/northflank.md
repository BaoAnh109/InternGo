# Northflank deployment (API)

## Trạng thái và điều kiện plan

Northflank là đích chuyển riêng backend API/Socket.IO. PostgreSQL và private Storage tiếp tục ở Supabase; Firebase Auth/FCM và Brevo tiếp tục giữ nguyên. Project/service Northflank chưa được tạo hoặc xác minh, vì vậy Render vẫn là endpoint hiện tại.

Dashboard account ngày **23/11/2026** hiển thị Developer Sandbox đang hoạt động; các quota project/service miễn phí hiện không còn chỗ cho mục tiêu project Singapore riêng và service API. Dashboard quota là nguồn quyết định cho account này; trang giá/tài liệu công khai hiện có giới hạn project không thống nhất. Rà soát plan/quota của team trước khi tạo project.

Pay as you go cho phép nhiều project/service và tính phí theo mức dùng, không có phí tháng cố định. Giá đang niêm yết cho `nf-compute-50` (0.5 vCPU, 1 GB RAM) là USD 12/tháng nếu chạy liên tục; build, egress và tài nguyên khác có thể làm tăng tổng. Billing threshold nhỏ nhất được tài liệu liệt kê là USD 50 và là mốc lập hóa đơn, không phải hard cap. Do đó không thể cam kết giữ mức tối đa USD 20/tháng nếu chuyển sang Pay as you go. **Chưa nâng plan, thêm phương thức thanh toán hoặc tạo tài nguyên tính phí cho đến khi người dùng xác nhận giới hạn chi tiêu.**

Tham khảo: [Northflank pricing](https://northflank.com/pricing), [billing thresholds](https://northflank.com/docs/v1/application/billing/billing-thresholds), [project region](https://northflank.com/docs/v1/application/getting-started/create-a-project).

## Tạo project và service sau khi chốt ngân sách

1. Tạo project mới tại **Asia Southeast** (`asia-southeast`). Region bị khóa sau khi tạo project.
2. Tạo **Combined service** từ GitHub repo `gibor06/HUIT_InterGo`, branch `main`.
3. Bật CI và CD để mỗi commit lên `main` tự build và deploy. Push lên `deloy/BE` chỉ cập nhật branch này; cần review/merge vào `main` mới chạy production deploy.
4. Chọn Dockerfile build:
   - Build context: repository root (`.`)
   - Dockerfile: `backend/Dockerfile`
   - Runtime image: Node.js `24.20.0`
5. Mở port `10000` bằng HTTP và đặt port ở chế độ public. App bind `0.0.0.0`; Northflank cung cấp TLS và public hostname dạng `*.code.run`.
6. Đặt **1 instance**. Scheduler/background runner chạy trong cùng API process; không chạy thêm API replica hoặc worker scheduler.
7. Cấu hình health checks trên port `10000`:
   - Liveness: `/api/health`
   - Readiness: `/api/v1/health/ready`
   Readiness kiểm tra kết nối PostgreSQL và runner. Chỉ chuyển traffic khi readiness pass.
8. Không mount persistent volume cho dữ liệu người dùng. File bền vững nằm trong private bucket Supabase.

Hướng dẫn Northflank: [build and deploy from Git](https://northflank.com/docs/v1/application/getting-started/build-and-deploy-your-code), [public ports and generated domains](https://northflank.com/docs/v1/application/network/configure-ports), [health checks](https://northflank.com/docs/v1/application/observe/configure-health-checks).

## Runtime variables và secret file

Nhập trực tiếp vào Northflank service/secret group. Lấy giá trị từ môi trường Render đang hoạt động và `.env.example`; không commit credentials hoặc gửi chúng qua chat.

### Kết nối và runtime

| Variable | Cấu hình |
| --- | --- |
| `NODE_ENV` | `production` |
| `APP_STAGE` | Giữ giá trị `development` hiện tại cho tới khi policy nghiệp vụ được duyệt |
| `PORT` | `10000` |
| `LOG_LEVEL` | Giữ mức hiện tại |
| `CORS_ORIGINS` | Origin HTTPS của hostname Northflank vừa tạo; không có path |
| `TRUST_PROXY_HOPS` | `1` |
| `RUN_SCHEDULER` | `true` |
| `DB_POOL_MAX` | `3` |
| `DATABASE_URL` | Supabase PostgreSQL Session Pooler, dùng TLS và hostname verification |
| `STORAGE_PROVIDER` | `supabase` |
| `SUPABASE_URL` | URL project Supabase hiện tại |
| `SUPABASE_STORAGE_BUCKET` | `interngo-private` |
| `SUPABASE_STORAGE_KEY` | Server-side key hiện tại; giữ bí mật |

### Firebase, email và OTP

| Variable | Cấu hình |
| --- | --- |
| `FIREBASE_PROJECT_ID` | Firebase project hiện tại |
| `FIREBASE_CREDENTIAL_MODE` | `adc` |
| `GOOGLE_APPLICATION_CREDENTIALS` | `/etc/secrets/firebase-admin.json` |
| Firebase Admin JSON | Tải thành secret file tại đúng mount path `/etc/secrets/firebase-admin.json`; kiểm tra process user `node` đọc được file |
| `BREVO_API_KEY` | Server-side key hiện tại |
| `BREVO_SENDER_EMAIL` | Email sender đã xác minh |
| `BREVO_SENDER_NAME` | `InternGo` |
| `OTP_HMAC_SECRET` | Secret hiện tại, tối thiểu 32 ký tự |

Northflank hỗ trợ tải secret file và mount tại path được chọn. File được sở hữu bởi user/group root; xác minh quyền đọc của runtime user `node` sau khi service khởi động. Xem [upload secret files](https://northflank.com/docs/v1/application/secure/upload-secret-files).

### Cấu hình nghiệp vụ

Giữ các giá trị đã dùng trên Render và đối chiếu với [.env.example](../.env.example):

`CATALOGS_JSON`, `JOB_EDITABLE_STATUSES`, `RECOMMENDATION_LOCATION_MATCH_MODE`, `APPLICATION_CONSENT_MODE`, `APPLICATION_CONSENT_TEXT_VERSION`, `EVIDENCE_MAX_FILES`, `EVIDENCE_MAX_BYTES`, `COMPANY_IMAGE_MAX_BYTES`, `CV_MAX_BYTES`, `OTP_IP_MAX_REQUESTS`, `OTP_IP_WINDOW_SECONDS`, `IDEMPOTENCY_TTL_SECONDS`, `SCHEDULER_INTERVAL_MS`, `SCHEDULER_BATCH_SIZE`.

`MIGRATION_DATABASE_URL` chỉ dành cho thao tác migration/admin riêng; không cần cho API service. Không chạy migration, seed hoặc reset database trong build/startup. `OTP_BASE_URL` hiện chỉ xuất hiện trong manifest Render cũ và không được backend đọc.

## Cutover và xác minh

1. Chờ build/deploy từ commit đã merge vào `main`; xác minh commit SHA, một instance đang chạy, public TLS hostname và hai health checks.
2. Chạy `node scripts/verify-cloud.mjs https://<hostname>.code.run/api`. Có thể truyền token operator qua environment để kiểm tra `/api/v1/me`; không in hoặc lưu token. Nghiệm thu thêm auth, private file, apply và chat theo [runbook server](../docs/deployment/server-release.md).
3. Chỉ sau khi API và các luồng cần thiết pass mới đổi `CORS_ORIGINS` và `API_BASE_URL` sang hostname thật. Build APK/AAB production đã ký, kiểm tra URL trong artifact rồi phát hành.
4. Giữ Render tới khi endpoint Northflank được app mới sử dụng thành công. Khi retire Render, APK cũ vẫn có thể gọi URL Render đã được đóng gói và không kết nối được.

Không dùng placeholder trong `.env.example` hoặc `config/mobile.production.example.json` làm endpoint thật.
