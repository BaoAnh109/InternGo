# InternGo

Ứng dụng Android hỗ trợ tìm việc thực tập và tuyển dụng, xây dựng bằng Flutter, Express/Socket.IO và PostgreSQL. Hệ thống có ba vai trò: **Candidate (Ứng viên)**, **Recruiter (Nhà tuyển dụng)** và **Admin (Quản trị viên)**.

App kết nối backend HTTPS dùng chung trên cloud. Người dùng ở các máy khác nhau truy cập cùng nguồn dữ liệu; máy chạy app chỉ cần kết nối Internet. Backend, database và Firebase Emulator không cần chạy trên máy đó.

## Mục lục

- [Kiến trúc và môi trường hiện tại](#kien-truc)
- [Chạy nhanh trên máy đã cấu hình](#chay-nhanh)
- [Thiết lập từ đầu sau khi clone](#thiet-lap)
- [Chạy trên điện thoại hoặc máy ảo](#chay-android)
- [Build và cài APK / AAB](#build-release)
- [Tài khoản và vai trò](#tai-khoan)
- [Kiểm tra API cloud](#kiem-tra-cloud)
- [Backend và triển khai server](#backend)
- [Kiểm tra mã nguồn và quy trình Git](#kiem-tra-ma-nguon)
- [Lỗi thường gặp](#loi-thuong-gap)
- [Cấu trúc và tài liệu](#tai-lieu)

<a id="kien-truc"></a>

## Kiến trúc và môi trường hiện tại

```mermaid
flowchart LR
    App[Flutter Android] -->|Đăng nhập| Auth[Firebase Auth]
    App -->|HTTPS / Socket.IO + ID token| API[Express trên Render hiện tại; Northflank là đích chuyển đổi]
    API --> DB[(Supabase PostgreSQL)]
    API --> Files[Supabase Storage private]
    API --> Mail[Brevo email OTP]
    API --> Push[Firebase FCM]
```

| Thành phần | Công nghệ / cấu hình đang dùng |
| --- | --- |
| Mobile | Flutter, Android package `vn.interngo.interngo_mobile`, flavor `production` |
| API và realtime | Node.js, Express, Socket.IO; Render Free hiện tại, một API instance; Northflank là đích chuyển đổi đang chờ provision |
| Database | PostgreSQL trên Supabase; Prisma quản lý schema/migration |
| File | Supabase Storage, bucket private `interngo-private`; quyền truy cập do backend kiểm tra |
| Đăng nhập / thông báo | Firebase Auth Email/Password, Google Sign-In (cần bật Google provider/OAuth) và FCM |
| Email OTP | Brevo HTTP API, yêu cầu sender đã xác minh |
| Tác vụ nền | Scheduler trong process API với `RUN_SCHEDULER=true` |

**API base dùng chung:** `https://interngo-development.onrender.com/api`.

**Đích chuyển đổi (chưa triển khai):** chỉ chuyển API/Socket.IO sang Northflank tại Asia Southeast; PostgreSQL và private Storage vẫn ở Supabase. Giữ Render làm endpoint hiện tại cho tới khi Northflank được tạo, readiness được xác minh và bản mobile mới được phát hành. Xem [hướng dẫn Northflank](deployment/northflank.md).

Nhánh `main` là nguồn phát hành production theo quy ước của dự án. Render hiện dùng gói Free và chấp nhận server ngủ/cold start. Khi Render ngủ, tác vụ nền cũng tạm dừng; chúng chạy lại khi dịch vụ thức. App đặt thời gian chờ nhận phản hồi API lên 90 giây. Chưa có cam kết uptime 24/7.

Runtime dùng `NODE_ENV=production`. Setting nghiệp vụ `APP_STAGE=development` vẫn được giữ cùng các policy chưa duyệt; chỉ đổi thành `production` sau khi chốt consent/policy theo [các mục còn mở](docs/open-items.md). Việc đổi nhánh deploy không tự phê duyệt các policy này.

Tại lần nghiệm thu ngày **16/10/2026**, health, readiness, danh mục và danh sách việc làm cloud đã trả 200; Admin đầu tiên đã được xác minh qua Firebase ID token và `/api/v1/me`. APK release đã tải danh mục/việc làm trên máy ảo Android. Các luồng đăng ký/login email-password, Google Sign-In, email OTP, file private, apply/chat và hai thiết bị khác mạng vẫn cần nghiệm thu. Google Sign-In cần bật provider và Web OAuth client trong Firebase Console trước khi build release. Chi tiết bằng chứng nằm trong [runbook server](docs/deployment/server-release.md).

<a id="chay-nhanh"></a>

## Chạy nhanh trên máy đã cấu hình

Mở PowerShell tại thư mục gốc repo. Nếu máy đã có SDK, cấu hình production và khóa ký:

```powershell
# Kiểm tra cấu hình trước khi build.
.\scripts\build-release.ps1 -CheckOnly

# Mở máy ảo trong Android Studio hoặc kết nối điện thoại USB trước.
flutter devices

# Thay SERIAL bằng device ID trong kết quả trên.
.\CHAY_DU_AN.bat -DeviceId SERIAL
```

Ví dụ, nếu máy ảo có ID `emulator-5554`:

```powershell
.\scripts\run-android.ps1 -DeviceId emulator-5554
```

Có thể nhấp đúp `CHAY_DU_AN.bat` khi đã có thiết bị sẵn sàng. Script chạy app ở chế độ release, flavor production, dùng cấu hình `config/mobile.production.json`. Script không tự mở máy ảo.

Đóng app trên thiết bị:

```powershell
.\TAT_DU_AN.bat

# Nếu có nhiều thiết bị, dùng script và chỉ định đúng ID.
.\scripts\stop-project.ps1 -DeviceId emulator-5554
```

Lệnh dừng chỉ force-stop app trên Android; server cloud và máy ảo vẫn tiếp tục chạy.

<a id="thiet-lap"></a>

## Thiết lập từ đầu sau khi clone

### 1. Chuẩn bị công cụ

Các phiên bản dưới đây là cấu hình của [CI trong repo](.github/workflows/ci.yml), dùng làm mốc để tái lập build:

| Công cụ | Phiên bản / yêu cầu |
| --- | --- |
| Git | Có trong `PATH`, tài khoản có quyền truy cập repo |
| Flutter | `3.47.7` stable; Dart đi kèm phải thỏa `^3.13.2` trong pubspec |
| Node.js và npm | CI dùng Node `24.20.0`; backend yêu cầu Node `>=24` |
| Java | CI dùng JDK 17; cấu hình Android compile Java/JVM target 17 |
| Android SDK | Cài qua Android Studio; hoàn tất Android toolchain theo `flutter doctor` |
| Thiết bị | Điện thoại Android hoặc AVD đã khởi động; có kết nối Internet |
| PowerShell | Dùng để chạy các script `.ps1` trên Windows |

```powershell
git clone https://github.com/gibor06/HUIT_InterGo.git
cd HUIT_InterGo
flutter --version
node --version
java -version
flutter doctor -v
flutter doctor --android-licenses
```

Giải quyết lỗi Android toolchain mà `flutter doctor` báo trước khi build. Node còn được script release dùng để kiểm tra cấu hình, kể cả khi chỉ chạy mobile.

### 2. Chuẩn bị các file cấu hình riêng

Các file thật được Git ignore, nên clone repo sẽ chưa có sẵn:

| File | Mục đích | Cách chuẩn bị |
| --- | --- | --- |
| `config/mobile.production.json` | API URL và Firebase client options | Copy từ [file mẫu](config/mobile.production.example.json), điền đúng môi trường |
| `mobile/android/app/src/production/google-services.json` | Firebase native config cho Android production | Tải từ Firebase Project settings → Android app đúng package |
| `mobile/android/key.properties` | Đường dẫn và thông tin khóa ký release | Copy từ [file mẫu](mobile/android/key.properties.example) |
| Keystore `.jks` | Ký APK/AAB | Nhận khóa dự án từ người quản lý qua kênh riêng và lưu an toàn |

Nếu file đã tồn tại, giữ cấu hình hiện có; hai lệnh sau chỉ dành cho lần thiết lập đầu:

```powershell
Copy-Item config/mobile.production.example.json config/mobile.production.json
Copy-Item mobile/android/key.properties.example mobile/android/key.properties
```

### 3. Điền cấu hình mobile

Trong `config/mobile.production.json`, đặt `APP_ENV` thành `production`, `API_BASE_URL` thành endpoint hiện hành `https://interngo-development.onrender.com/api` cho tới khi cutover được xác minh, và `USE_FIREBASE_AUTH_EMULATOR` thành boolean `false`. Khi Northflank sẵn sàng, thay URL bằng hostname thật của service rồi build/phát hành APK/AAB mới. Thay toàn bộ placeholder Firebase trong file mẫu.

Lấy các giá trị từ `google-services.json` của cùng app Android:

| Trường trong config mobile | Trường tương ứng trong `google-services.json` |
| --- | --- |
| `FIREBASE_PROJECT_ID` | `project_info.project_id` |
| `FIREBASE_MESSAGING_SENDER_ID` | `project_info.project_number`, lưu dưới dạng chuỗi |
| `FIREBASE_APP_ID` | `client_info.mobilesdk_app_id` của client có package `vn.interngo.interngo_mobile` |
| `FIREBASE_API_KEY` | `api_key[].current_key` của client đó |
| `GOOGLE_SERVER_CLIENT_ID` | `oauth_client[].client_id` có `client_type: 3` (Web client) |

Đặt file native tại đúng đường dẫn `mobile/android/app/src/production/google-services.json`. Trong Firebase Console, bật Authentication Email/Password và Google, thêm SHA-1/SHA-256 của chứng chỉ debug và release cho Android app, rồi tải lại file native. `GOOGLE_SERVER_CLIENT_ID` phải là Web OAuth client trong cùng file. Release preflight sẽ báo lỗi nếu thiếu Web client hoặc ID không khớp. Firebase project của app và backend phải trùng nhau.

Các trường Firebase phía client được đóng gói vào app. **DATABASE_URL, Firebase Admin JSON, Supabase server/storage key, BREVO_API_KEY và OTP_HMAC_SECRET chỉ nằm ở server**, không thêm vào config mobile.

### 4. Cấu hình khóa ký release

Sửa `mobile/android/key.properties` bằng trình soạn thảo trên máy:

```properties
storeFile=C:/secure/interngo-upload.jks
storePassword=YOUR_KEYSTORE_PASSWORD
keyAlias=interngo
keyPassword=YOUR_KEY_PASSWORD
```

Đường dẫn trên là ví dụ; dùng đường dẫn tuyệt đối đến keystore thật, dấu `/` như trong mẫu. Alias và mật khẩu phải khớp khóa được bàn giao. Sao lưu keystore cùng thông tin ký ngoài Git. Khi cập nhật app đã cài, cần dùng đúng chứng chỉ ký trước đó.

Chỉ khi thiết lập một ứng dụng mới chưa có khóa dự án, người quản lý mới tạo khóa bằng `keytool` (nhập mật khẩu theo lời nhắc):

```powershell
New-Item -ItemType Directory -Force C:\secure
keytool -genkeypair -v -keystore C:\secure\interngo-upload.jks -alias interngo -keyalg RSA -keysize 2048 -validity 10000
```

### 5. Kiểm tra trước khi chạy

```powershell
.\scripts\build-release.ps1 -CheckOnly
```

Preflight kiểm tra URL HTTPS public kết thúc bằng `/api`, Firebase client/native khớp package production, không dùng project demo/emulator, không có trường server credential và có `key.properties`. Keystore/mật khẩu được Gradle kiểm tra khi build thật. Lệnh này chưa kiểm tra server đang hoạt động.

<a id="chay-android"></a>

## Chạy trên điện thoại hoặc máy ảo

### Điện thoại USB

1. Bật Developer options và USB debugging trên Android.
2. Kết nối USB và chấp nhận hộp thoại cho phép debug trên điện thoại.
3. Chạy `flutter devices`, lấy device ID rồi chạy script:

```powershell
flutter devices
.\scripts\run-android.ps1 -DeviceId SERIAL
```

### Máy ảo Android

1. Mở Android Studio → Device Manager, tạo/chọn AVD và nhấn Start.
2. Chờ Android khởi động xong, kiểm tra bằng `flutter devices`.
3. Chạy với ID máy ảo, ví dụ `emulator-5554`, như phần chạy nhanh.

Máy ảo chỉ chạy Android client. Kết nối Internet của máy ảo phải truy cập được endpoint HTTPS cloud; API URL không dùng `10.0.2.2`, localhost hoặc IP LAN của máy phát triển.

Có thể chỉ định file cấu hình và thiết bị:

```powershell
.\scripts\run-android.ps1 -DeviceId SERIAL -ConfigPath config/mobile.production.json
```

`run-android.ps1` thực hiện preflight rồi gọi `flutter run --release --flavor production` với Dart defines từ file cấu hình. Để cập nhật mã nguồn trong chế độ release, dừng phiên chạy và chạy lại script.

<a id="build-release"></a>

## Build và cài APK / AAB

Chạy từ thư mục gốc repo:

```powershell
# APK đã ký, tách theo kiến trúc CPU.
.\scripts\build-release.ps1

# Android App Bundle phục vụ quy trình phát hành.
.\scripts\build-release.ps1 -Format appbundle
```

Script lấy dependency theo lockfile và build flavor `production` ở chế độ release với khóa riêng. Thư mục APK sau khi build thành công: `mobile/build/app/outputs/flutter-apk/`.

| File APK | Thiết bị đích |
| --- | --- |
| `app-arm64-v8a-production-release.apk` | Điện thoại ARM64 |
| `app-armeabi-v7a-production-release.apk` | Thiết bị ARM 32-bit |
| `app-x86_64-production-release.apk` | Máy ảo / thiết bị Android x86_64 |

Với AAB, xem đường dẫn kết quả do Flutter in sau build; output nằm dưới `mobile/build/app/outputs/bundle/`. AAB cần quy trình phân phối của store/bundletool, không cài trực tiếp như APK.

Nếu có Android SDK platform-tools trong `PATH`, cài APK bằng ADB:

```powershell
adb devices
adb -s emulator-5554 install -r mobile/build/app/outputs/flutter-apk/app-x86_64-production-release.apk
```

Người chỉ dùng app có thể nhận APK production đã ký từ nhóm, chép vào điện thoại và mở file để cài; cho phép cài từ nguồn đó khi Android yêu cầu. Người dùng APK không cần Flutter, Node.js hoặc cấu hình database. APK là kết quả build cục bộ; CI hiện không phát hành APK production để tải xuống.

<a id="tai-khoan"></a>

## Tài khoản và vai trò

| Vai trò | Cách có tài khoản thật | Chức năng chính |
| --- | --- | --- |
| Candidate | Đăng ký trong app và chọn vai trò ứng viên | Hồ sơ/CV, tìm việc, ứng tuyển, lịch phỏng vấn và chat |
| Recruiter | Đăng ký trong app và chọn vai trò nhà tuyển dụng | Công ty, tin tuyển dụng, xử lý ứng tuyển, phỏng vấn và chat theo quyền |
| Admin | Identity Firebase thật và quy trình cấp quyền có kiểm soát | Quản trị, kiểm duyệt; một số thao tác cần capability riêng |

Vai trò được chọn khi đăng ký và không đổi qua luồng cập nhật hồ sơ. Cloud không tự seed tài khoản hoặc mật khẩu demo. Dùng email/mật khẩu đã tự tạo; Admin hiện có dùng mật khẩu do chủ tài khoản đặt trong Firebase, không phải mật khẩu trong tài liệu demo cũ.

Admin đầu tiên được cấp bằng script `db:bootstrap-admin` sau khi xác minh đúng Firebase UID/email và database đích. Hệ thống hiện đã có Admin đầu tiên; thao tác cấp thêm phải theo quyền Admin hiện hành. Xem [runbook server](docs/deployment/server-release.md) và [ma trận phân quyền](docs/business/authorization-matrix.md). Không tạo role Admin bằng cách sửa JSON phía client.

<a id="kiem-tra-cloud"></a>

## Kiểm tra API cloud

Từ máy có Node.js:

```powershell
node scripts/verify-cloud.mjs https://interngo-development.onrender.com/api
```

Script chỉ đọc và kiểm tra hợp đồng phản hồi của bốn endpoint:

| Endpoint | Kiểm tra |
| --- | --- |
| `/api/health` | Process API phản hồi |
| `/api/v1/health/ready` | Database và runner sẵn sàng theo cấu hình |
| `/api/v1/public/catalogs` | Danh mục công khai |
| `/api/v1/jobs` | Danh sách việc làm công khai |

Không có `FIREBASE_ID_TOKEN` trong environment thì script thông báo phần auth còn chờ nghiệm thu. Nếu operator đã cấp token người dùng thật vào environment của phiên chạy, script kiểm tra thêm `/api/v1/me`; không in hoặc lưu token vào tài liệu.

Danh sách việc làm rỗng vẫn là phản hồi hợp lệ khi cloud chưa có tin. Health/readiness thành công chưa chứng minh email, upload/download, chat hay nghiệp vụ ghi dữ liệu hoạt động đầy đủ.

<a id="backend"></a>

## Backend và triển khai server

### Cài dependency, build và test

```powershell
cd backend
npm ci
npm run build
npm test
npm run db:verify-migration
cd ..
```

Migration verifier áp dụng các migration vào PGlite để kiểm tra schema, không migrate database cloud. Các lệnh kiểm tra này không yêu cầu mỗi lập trình viên khởi động PostgreSQL/Firebase Emulator.

### Chạy backend với hạ tầng thật

Operator chuẩn bị toàn bộ biến server trong environment của process theo [.env.example](.env.example) và [runbook triển khai](docs/deployment/server-release.md): database TLS, Firebase Admin, private Storage, Brevo, OTP và các policy nghiệp vụ. Các placeholder trong mẫu phải được thay bằng cấu hình đích. Backend production không tự nạp `.env` ở thư mục gốc.

Sau khi build và đã inject đủ cấu hình vào phiên PowerShell:

```powershell
cd backend
$env:NODE_ENV = 'production'
npm start
```

`npm start` chạy `dist/server.js`; nếu muốn chạy worker độc lập có thể dùng `npm run worker` với cấu hình operator tương ứng. Trên Render hiện dùng scheduler cùng API (`RUN_SCHEDULER=true`), tránh chạy thêm worker trùng. Máy chỉ chạy mobile không cần thực hiện mục này.

### Render hiện tại và rollback

- Dockerfile: [backend/Dockerfile](backend/Dockerfile); build context là thư mục gốc repo. Build thử: `docker build --target runtime -f backend/Dockerfile .`.
- Manifest [deployment/render-free.yaml](deployment/render-free.yaml) hiện chỉ giữ làm tài liệu legacy/rollback; server port `10000`, health check `/api/v1/health/ready`.
- Biến server đặt trực tiếp trong Render Environment. Firebase Admin JSON dùng Secret Files; không đưa secret vào Docker image hay config mobile.
- Migration là thao tác operator riêng qua admin image/job. Startup API không chạy migration, reset hoặc seed. Backup và đối chiếu database đích trước migration mới.
- Database/file bền vững nằm trên Supabase; không lưu file người dùng lâu dài trên Render filesystem. Bucket phải private. Supabase Data API hiện đã tắt; chỉ bật lại khi grants/RLS nghiệp vụ đã được thiết kế và kiểm tra.

Render hiện là endpoint đang dùng. Auto-deploy của Render vẫn tắt; giữ service này cho tới khi Northflank readiness và các luồng cần thiết đã được nghiệm thu.

### Đích Northflank

Northflank chưa được provision hoặc xác minh. Hướng dẫn cấu hình project, auto-deploy từ `main`, port, health checks, secrets và quota nằm trong [deployment/northflank.md](deployment/northflank.md). Push lên `deloy/BE` không tự deploy; sau khi review/merge vào `main`, Northflank sẽ tự build/deploy theo lựa chọn đã chốt.

<a id="kiem-tra-ma-nguon"></a>

## Kiểm tra mã nguồn và quy trình Git

Kiểm tra Flutter từ thư mục `mobile`:

```powershell
cd mobile
flutter pub get --enforce-lockfile
flutter analyze
flutter test --concurrency=2
cd ..
```

[GitHub Actions CI](.github/workflows/ci.yml) kiểm tra backend build/tests, migration verifier, Docker runtime image, Flutter analyze/tests và compile APK `development`. Cấu hình native placeholder trong CI chỉ phục vụ compile; app đó không có endpoint/Firebase Dart options để dùng hệ thống thật. Build production cần cấu hình và khóa ký riêng như hướng dẫn trên.

Khi làm tính năng hoặc sửa tài liệu, tạo nhánh từ `main` đã cập nhật, commit đúng phạm vi, push nhánh và mở Pull Request vào `main`. Xem diff và kết quả CI trước khi merge; chỉ deploy server khi thay đổi cần phát hành runtime.

<a id="loi-thuong-gap"></a>

## Lỗi thường gặp

| Hiện tượng | Cách xử lý |
| --- | --- |
| PowerShell chặn chạy `.ps1` | Gọi script qua `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\run-android.ps1 -DeviceId SERIAL`, hoặc dùng `CHAY_DU_AN.bat`. |
| Thiếu client config / còn `YOUR-...` | Làm lại bước cấu hình mobile; không thay bằng localhost hoặc Firebase demo. |
| `Native Firebase and release client options must match` | Đối chiếu project ID/number, app ID, API key và đúng client package production trong file native. |
| App hiện màn hình yêu cầu cấu hình | Build bằng script release để truyền đủ Dart defines; lệnh `flutter run` trống hoặc bản compile CI chưa cấu hình môi trường thật. |
| `No devices`, ADB `unauthorized` | Mở AVD hoặc kết nối USB, chấp nhận quyền debug; kiểm tra lại `flutter devices` / `adb devices`. |
| Có nhiều thiết bị | Truyền `-DeviceId` cho script chạy/dừng. `TAT_DU_AN.bat` không chuyển tiếp tham số device. |
| AVD báo thiếu RAM / build Gradle hết bộ nhớ | Đóng ứng dụng nặng và chỉ mở một AVD; kiểm tra dung lượng/bộ nhớ trước khi chạy lại. Repo đã giới hạn Gradle heap 2 GiB và workers 2. |
| Thiếu `key.properties`, keystore hoặc mật khẩu ký sai | Kiểm tra đường dẫn tuyệt đối, alias và thông tin khóa được bàn giao; không thay khóa dự án để vượt lỗi build. |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | APK mới và app đã cài khác chứng chỉ ký. Build lại bằng đúng khóa trước đó; chỉ gỡ app cũ sau khi đã chấp nhận mất dữ liệu cục bộ. |
| API tải lâu / timeout ở lần đầu | Kiểm tra Internet, chờ cold start rồi thử lại thao tác đọc hoặc chạy script verify cloud; xem trạng thái Render/Supabase nếu vẫn lỗi. |
| API trả 401 | Đăng nhập lại bằng tài khoản Firebase thật đúng môi trường; token hết hạn, token giả và tài khoản emulator sẽ không được chấp nhận. |
| API trả 403 | Kiểm tra role, trạng thái tài khoản và capability; đổi giao diện phía client không cấp thêm quyền server. |
| Không nhận email OTP | Operator kiểm tra Brevo HTTP API key, sender đã xác minh, quota và log gửi; người dùng kiểm tra spam. |
| Nhập đúng mật khẩu nhưng app báo invalid | Bộ gõ tiếng Việt (Unikey/EVKey) biến đổi ký tự khi gõ hoa/số/ký tự đặc biệt. Chuyển Unikey sang tiếng Anh [E] (Ctrl+Shift hoặc Alt+Z) rồi nhập lại. |
| Mở app hiện Đăng ký thay vì Đăng nhập | Nhấn vào liên kết "Đã có tài khoản? Đăng nhập" ở dưới đáy màn hình để chuyển sang đăng nhập. |
| Cổng mạng (Port 4000, 9099, 5432) bị chiếm dụng | Chạy `.\TAT_DU_AN.bat` để tự động giải phóng tất cả các cổng bị kẹt. |

<a id="tai-lieu"></a>

## Cấu trúc và tài liệu

```text
HUIT_InterGo/
├── mobile/               # Flutter Android client
├── backend/              # Express API, Socket.IO, Prisma, tests
├── config/               # Mẫu cấu hình client
├── scripts/              # Chạy/build app, kiểm tra cloud
├── deployment/           # Manifest Render
├── database/             # Tài liệu/SQL liên quan database
├── docs/                 # Nghiệp vụ, kiến trúc, API, triển khai, kiểm thử
└── .github/workflows/    # CI
```

- [Báo cáo phân công công việc chi tiết (4 thành viên)](PHAN_CHIA_CONG_VIEC.md)
- [Báo cáo đặc tả các luồng nghiệp vụ hoàn chỉnh (có sơ đồ & hình ảnh)](docs/BAO_CAO_LUONG_NGHIEP_VU.md)
- [Server release và hướng dẫn lấy credentials](docs/deployment/server-release.md)
- [Kế hoạch refactor backend từ main](docs/deployment/2026-10-15-main-shared-backend-refactor-plan.md)
- [Kiến trúc hệ thống](docs/architecture/system-architecture.md), [kiến trúc mobile](docs/architecture/mobile-architecture.md)
- [OpenAPI](docs/api/openapi.yaml), [Realtime API](docs/api/realtime.md), [mã lỗi](docs/api/error-codes.md)
- [Business rules](docs/business/business-rules.md), [state machines](docs/business/state-machines.md), [phân quyền](docs/business/authorization-matrix.md)
- [Schema](docs/database/schema.md), [ERD](docs/database/erd.md)
- [Kế hoạch kiểm thử](docs/testing/test-plan.md), [policy còn mở](docs/open-items.md)
- [Danh sách tài khoản Demo & Quy trình Seed](docs/demo-accounts.md)

Các tài liệu local/emulator, Neon và demo accounts trước đợt refactor là tham khảo lịch sử. Hướng dẫn chạy mặc định hiện hành nằm trong README này và runbook server; không lấy mật khẩu demo hoặc script seed cũ để cấu hình cloud thật.

---
*Dự án Đồ án Chuyên ngành / Tốt nghiệp - Khoa Công nghệ Thông tin - Trường Đại học Công Thương TP.HCM (HUIT).*

