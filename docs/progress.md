# Implementation Progress

Updated: 2026-10-08

## Phase 0 — Requirements and design artifacts

- Status: Complete before application source implementation.
- Authoritative references, closed business rules, unresolved policy items, conflicts, technical ADRs, architecture, UI handoff, ERD v1, schema notes, API/OpenAPI v1, enums, state machines, and authorization matrix are recorded under `docs/`.
- Cross-check: `docs/decisions/consistency-check.md` records the business rules ↔ enums ↔ state machines ↔ authorization ↔ ERD ↔ API checks. Salary currency was left open in accordance with BIZ-07.
- Open business policy stays in `docs/open-items.md`; Figma is unavailable, and the PDF UI handoff remains the visual source.

## Phase 1 — Foundation and local execution

- Status: Backend, PostgreSQL, Firebase emulators, demo seed, Flutter Android build, and emulator launch are operational locally.
- Host/toolchain: Node 24.19.0, npm 11.17.0, Flutter 3.47.2/Dart 3.13.2, JDK 24.0.1, PostgreSQL 17.11, Android API 34 emulator.
- Database: local PostgreSQL database `interngo`; `npm run db:migrate:deploy` passed in the current verification and reported no pending migrations. Prisma schema contains 39 application tables. `migrate:dev` is not used because the application role intentionally lacks `CREATEDB`; the successful local path is `migrate:deploy`.
- Environment: ignored `.env` contains development-only database, Firebase emulator, catalog, and OTP settings; no production credentials are stored in the repository.
- Firebase: Auth and Storage Emulator project `demo-interngo`; Candidate Android sign-in through Auth Emulator passed. Private CV/snapshot upload and authorized download were verified through the local Storage Emulator in the API acceptance flow.
- Backend: Node/Express and Socket.IO run against PostgreSQL. Health and readiness endpoints returned HTTP 200 in the current session.
- Android: the refreshed development APK is installed on `emulator-5554` (Android 14/API 34). Candidate Explore, sign-out, Recruiter sign-in and role home were verified; the emulator currently shows the Recruiter home.

## Phase 2 — Authentication and account security

- Status: Local authentication and role-based navigation are operational.
- Firebase email/password registration and sign-in, server-side Firebase ID-token verification, PostgreSQL role/status guards, password-reset OTP limits, password change and token revocation, and `CAN_CREATE_ADMIN` checks are implemented.
- Candidate, Recruiter, and Admin demo sign-ins and their role shells were verified on Android in this acceptance cycle. On the refreshed APK, Candidate sign-out returned to Login, then Recruiter signed in and opened the Recruiter home without clearing app data.
- Development OTP uses the development-only mail adapter; production uses Brevo. Reset UI and real provider credentials still need staging verification.

## Phase 3 — Candidate profile, Company, and private files

- Status: API and Flutter slices exist; core profile and private snapshot behavior were verified locally and on Android.
- Candidate profile data and completeness loaded on Android. A private application snapshot PDF rendered on Android; API download returned `application/pdf` (14,657 bytes) from the Storage Emulator.
- Company CRUD/privacy projections and CV upload/download are implemented. Full Company editing and all profile/file mutations have not been accepted on Android.

## Phase 4 — Jobs and discovery

- Status: Candidate discovery and Recruiter Job management are usable locally.
- Candidate Explore showed the three seeded NovaTech jobs from the backend. Job detail and save/unsave were exercised on Android. Recruiter Job list and edit form were opened on Android.
- Fixed a narrow-screen app-bar overflow: seven direct actions had reduced the title to 22dp at a 390dp viewport. The actions are now in one overflow menu; all eight menu entries (six destinations, refresh and sign-out) pass widget tests, and the full title/menu were confirmed on Android.
- Job transitions, publishing and moderation visibility are implemented and API-tested. Search/filter and every Recruiter lifecycle transition were not all exercised in the latest Android session.

## Phase 5 — Applications and snapshots

- Status: API and mobile list/detail flows are implemented; snapshot and review behavior passed local acceptance.
- Backend validates eligibility and uniqueness, creates an immutable profile/file snapshot, PDF and history/notification/outbox effects, supports withdrawal and Recruiter decisions, and transitions `SUBMITTED → REVIEWING` on explicit Recruiter open.
- Candidate Application list/detail/history and snapshot PDF were verified on Android. Recruiter Application detail displayed `REVIEWING` and its history.
- The acceptance Application submission was created through the local API. Submitting a new Application directly through the Android UI remains to be verified.

## Phase 6 — Interviews and evaluation

- Status: Domain/API flows and Candidate read/confirm screens work locally.
- Candidate Interview list/detail and a confirmed Interview were verified on Android. Interview scheduling, attendance completion, Evaluation, and final Recruiter decisions are covered by backend implementation/tests but were not all exercised through Android UI.
- Keep BIZ-03, BIZ-04 and BIZ-13 open; do not invent transition or reason policy.

## Phase 7 — Chat and notifications

- Status: Persistent REST/Socket.IO Chat is operational locally; Firebase push remains an external provider setup.
- Candidate sent a message from Android; Recruiter received/read the same persisted message on Android. Authenticated two-client Socket.IO delivery and PostgreSQL persistence passed local acceptance.
- In-App notification persistence/list/read APIs are implemented. Candidate opened the Android notification inbox and saw persisted application, chat and interview events. Real FCM delivery was not verified.

## Phase 8 — Reports and Admin

- Status: Report moderation and audit are implemented; some Admin management UI remains incomplete.
- Admin report queue/detail and audit log loaded on Android. Backend/API acceptance covers review/resolve/dismiss, Hide/Restore Job, Lock/Unlock Recruiter, Company Transfer, reason checks, case-based read-only Chat and audit.
- Admin Company Transfer and permission-management Flutter screens remain incomplete. The unresolved Admin permission taxonomy is recorded in `docs/open-items.md`; the demo Admin has no capability grants by default.

## Phase 9 — Security and verification

- Latest backend verification: `npm run build` PASS; `npm test` PASS, 111/111 across 23 files; `npm run db:migrate:deploy` PASS with no pending migrations. API health and readiness PASS, HTTP 200. Deterministic development seed passed against the local database/emulators in the prior acceptance cycle.
- Latest Flutter verification: `flutter analyze` PASS, no issues; `flutter test` PASS, 42/42; `flutter build apk --debug` PASS; `flutter run -d emulator-5554` PASS.
- The APK installed after Flutter removed an older emulator package whose signing key differed. This was an install-signature mismatch, not a build error.
- Cold emulator startup emitted skipped-frame and graphics/plugin warnings. The app opened and became usable; cold-start performance should be measured again on a less-loaded emulator/device.
- Initial `npm install` reported six audit advisories (2 moderate, 4 high); review and upgrade dependencies before release.

## Phase 10 — Staging and release

- Status: Not deployed. Local development does not require these services.
- Staging/production still need Neon PostgreSQL, a Render API/worker, production Firebase Auth/Storage/FCM, Brevo credentials and sender verification, and release signing/configuration.
- Never use `localhost` or `10.0.2.2` in a release build.

## Latest local acceptance record

- `npm run build`: PASS.
- `npm test`: PASS, 111/111 tests in 23 files.
- `npm run db:migrate:deploy`: PASS in the current session, no pending migrations. `npm run db:seed`: PASS in the prior local acceptance cycle; the Android app currently reads the seeded records.
- `GET /api/health`: PASS, `{"status":"ok"}`; `GET /api/v1/health/ready`: PASS, HTTP 200.
- `flutter analyze`: PASS, no issues.
- `flutter test`: PASS, 42/42 tests, including title width at 390dp and all Candidate menu actions.
- `flutter build apk --debug`: PASS; final APK: `mobile/build/app/outputs/flutter-apk/app-debug.apk` (245,014,229 bytes), installed over the existing debug app and opened on the emulator.
- Android runtime acceptance: PASS; Candidate signed in, backend jobs displayed, full title visible, all eight menu actions accessible, notification inbox opened, Candidate signed out, and Recruiter signed in to the correct role home.
- Local API acceptance also passed for Candidate Apply/snapshot/report, Recruiter review/chat, Candidate Interview confirmation, Admin moderation/audit, and two-client Socket.IO persistence.

## Remaining work and next milestone

1. Complete a direct Android Apply → Recruiter review → Interview scheduling/confirmation flow using isolated synthetic data so the existing demo Applications remain intact.
2. Finish Admin Company Transfer and permission-management screens without creating an unapproved business capability taxonomy.
3. Directly verify In-App notification navigation and remaining Candidate/Recruiter edit flows on Android.
4. Resolve applicable business-policy items through the documented owner process, then configure external staging providers and release signing.

## External setup still needed

- Real Firebase project/app and credentials for staging/production Auth, Storage and FCM.
- Brevo API key and verified sender for production reset email.
- Neon PostgreSQL URL and Render service/worker for staging.
- Android release signing configuration.
