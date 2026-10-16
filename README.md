# InternGo

Ứng dụng Flutter Android kết nối Express/Socket.IO, PostgreSQL, Firebase Auth/FCM thật và private Storage. Luồng mặc định dùng backend cloud dùng chung; không khởi động PostgreSQL, Node server, Firebase Emulator hoặc seed demo trên máy chạy mobile.

## Cloud miễn phí

Phương án hiện hành: Render Free cho API/tác vụ nền, Supabase Free cho PostgreSQL/file private, Firebase Spark cho Auth/FCM. Owner chấp nhận sleep/cold start và tác vụ nền trễ. **Backend đã Live; health, readiness, danh mục và danh sách việc làm đã kiểm tra thành công trên cloud.** Firebase Email/Password đã bật và API đã xác nhận identity/role của Admin đầu tiên. Chi tiết và các luồng còn cần nghiệm thu ở [server release](docs/deployment/server-release.md).

Endpoint do Render cấp: `https://interngo-development.onrender.com/api`. Kiểm tra sau deploy:

```powershell
node scripts/verify-cloud.mjs https://interngo-development.onrender.com/api
```

Health/readiness thành công chưa thay thế kiểm tra đăng nhập, email, file riêng tư, chat và dữ liệu trên nhiều thiết bị.

## Mobile release

1. Chuẩn bị `config/mobile.production.json` theo [config mẫu](config/mobile.production.example.json), dùng URL HTTPS thật và Firebase client options thật.
2. Đặt Google config đúng package `vn.interngo.interngo_mobile` tại `mobile/android/app/src/production/google-services.json`.
3. Chuẩn bị khóa ký riêng theo `mobile/android/key.properties.example`; backup keystore và key.properties ngoài Git.
4. Build hoặc chạy:

```powershell
.\scripts\build-release.ps1 -CheckOnly
.\scripts\build-release.ps1
.\scripts\build-release.ps1 -Format appbundle
.\scripts\run-android.ps1 -DeviceId SERIAL
```

`CHAY_DU_AN.bat` chỉ chạy app với cấu hình cloud, không start backend/emulator/seed. `TAT_DU_AN.bat` chỉ đóng app trên điện thoại, không dừng server cloud. APK sau build thành công ở `mobile/build/app/outputs/flutter-apk/`.

Release bị chặn khi thiếu cấu hình hoặc khóa ký. App không còn default local URL, Firebase demo identity hoặc lệnh `useAuthEmulator`. Server credentials không được đưa vào config client, APK hoặc Git.

CI kiểm tra backend, Docker runtime, Flutter analyze/tests và compile APK flavor `development` với cấu hình native placeholder. APK kiểm tra này không có endpoint/identity và không được phát hành làm bản dùng thử. APK production được build bằng cấu hình thật và khóa ký riêng theo các lệnh ở trên.

## Backend

```powershell
cd backend
npm ci
npm run build
npm test
npm run db:verify-migration
```

Cloud inject environment trực tiếp; backend production không đọc `.env` của máy phát triển. `npm start` chạy compiled API; `npm run worker` là entrypoint worker độc lập nếu host hỗ trợ. Render Free dùng `RUN_SCHEDULER=true` để chạy tác vụ nền trong cùng process API.

Dockerfile build từ repo root: `docker build -f backend/Dockerfile .`. Image runtime chỉ chứa compiled app/dependencies/assets; admin image tách riêng cho migration. Không chạy schema migration hoặc seed mỗi lần server khởi động. `.env.example` là mẫu cấu hình server, không phải config mobile.

## Tài liệu

- [Cấu hình server, lấy credentials và build release](docs/deployment/server-release.md)
- [Plan từ main](docs/deployment/2026-10-15-main-shared-backend-refactor-plan.md)
- [OpenAPI](docs/api/openapi.yaml), [Realtime](docs/api/realtime.md)
- [Business rules](docs/business/business-rules.md), [Policy còn mở](docs/open-items.md)

Các tài liệu local/emulator và demo accounts cũ là tham khảo lịch sử; không phải hướng dẫn chạy mặc định hoặc credentials dùng trên cloud.
