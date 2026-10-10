# Implementation Progress

Updated: 2026-10-10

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
- Android: the configured debug APK was built and launched on `emulator-5554` (Android 14/API 34). Candidate Apply, Recruiter review, Application status/history, and In-App status notification were exercised with synthetic acceptance data against local services. The emulator is not available in the current runner session; the final fresh-APK rejection rerun is recorded below as incomplete.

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
- Candidate Application submission, list/detail/history, and PDF snapshot rendering were verified on Android. The incomplete-consent request was rejected with Vietnamese guidance; the configured development consent was then accepted for this synthetic local test only. A second submission was rejected with “Bạn đã ứng tuyển công việc này.” and created no second Application.
- Recruiter inbox showed `SUBMITTED` before opening detail. The first explicit detail open changed it to `REVIEWING`; reopening detail kept exactly two history rows (`SUBMITTED`, `REVIEWING`). Recruiter snapshot PDF opened on Android. The current API and a freshly created list screen show `REVIEWING`.
- Acceptance IDs: Job `9f527d90-a8f0-4bb7-83e0-000000000002`; Application `d56e0065-d2c3-4ed3-a320-7e2f0e257202`. The Candidate, education, skill, and PDF contents were synthetic; PostgreSQL, Firebase Auth/Storage Emulator, and API were local. BIZ-12 consent text remains unapproved and open.
- Regression fix verified: returning from a Recruiter detail triggers a list reload. The focused widget test proves a new list request occurs; the defect was caused by `_reload` passing a Future-returning expression to `setState`, which threw and left the previous Future visible. Full Flutter tests and the rebuilt APK pass.

## Phase 6 — Interviews and evaluation

- Status: Candidate and Recruiter interview flows, evaluation, and final Application decisions were exercised on Android against local services with isolated synthetic records.
- Candidate requested two reschedules with `OTHER`; the prior confirmed slot remained intact while a request was pending, both requests were accepted under the configured quota, and the third request was rejected. A past-start confirmation was also rejected; the Candidate then cancelled that separate synthetic schedule using `OTHER`.
- Recruiter recorded one `NOT_HELD` interview (`2340f632-d234-413b-a3ea-bc57af1b2a7f`) with `OTHER` and a synthetic scheduling detail. The Application stayed in `INTERVIEW`, no Evaluation was created, and a replacement Interview was created in the same round.
- A replacement Interview (`5eff1ef6-90c7-463d-ac17-b16ceb8cc5fd`) reached `COMPLETED`; Evaluation scores were `[5, 4, 3, 4, 5]` with mean `4.2`, then Application `052f3dd6-af81-4330-85d9-107039b35057` reached `HIRED`. Candidate status/history and the In-App notification were checked on Android. Candidate evaluation access returned 403; duplicate evaluation and mutation of terminal `HIRED` returned 409.
- Keep BIZ-03, BIZ-04 and BIZ-13 open; acceptance used only baseline-supported states and the existing `OTHER` reason code.

## Phase 7 — Chat and notifications

- Status: Persistent REST/Socket.IO Chat is operational locally; Firebase push remains an external provider setup.
- Candidate sent a message from Android; Recruiter received/read the same persisted message on Android. Authenticated two-client Socket.IO delivery and PostgreSQL persistence passed local acceptance.
- In-App notification persistence/list/read APIs are implemented. Candidate opened the Android notification inbox and saw application, chat, interview, `HIRED`, and `REJECTED` events. A rejected Application's conversation retained its one synthetic message; Android displayed the read-only notice and disabled Send. Real external FCM delivery was not verified.

## Phase 8 — Reports and Admin

- Status: Report moderation, audit, Company Transfer, Admin creation, and the minimum `CAN_CREATE_ADMIN` management flow are implemented. Admin directory APIs and Android selection UI are available.
- Admin report queue/detail and audit log loaded on Android. Backend/API acceptance covers review/resolve/dismiss, Hide/Restore Job, Lock/Unlock Recruiter, Company Transfer, reason checks, case-based read-only Chat and audit.
- Flutter Company Transfer searches/selects Company and Recruiter records, displays the current owner and Job count plus Recruiter contact/status, and requires a reason and confirmation. The Admin directory displays account status and `CAN_CREATE_ADMIN`; grant/revoke and account creation require a caller with that capability. API directory reads are paginated; Admin-user listing is capability-gated.
- Company Transfer was completed on Android with isolated synthetic Company/Recruiter records. Ownership changed, audit was recorded, Jobs and Applications remained, and old/new Recruiter authorization plus socket access were checked. That Company had no Conversation at transfer time, so retaining an existing Chat through transfer was not exercised.
- Route, repository, and widget tests cover the Admin directory/UI. The seeded Admin dashboard was opened on Android; privileged directory/capability actions were not exercised because the demo Admin has no `CAN_CREATE_ADMIN` grant. Broader capability taxonomy and delegation remain open under BIZ-08.

## Phase 9 — Security and verification

- Backend verification on 2026-10-10: `npm run build` PASS; `npm test` PASS, 118/118 across 23 files; `npm run db:migrate:deploy` PASS with no pending migrations; local API health returned HTTP 200. After inspecting the seed implementation, `npm run db:seed` completed successfully; it upserts demo data and preserves existing Application state.
- Flutter verification after the rejection-dialog fix: `flutter analyze` PASS with no issues; `flutter test --no-pub` PASS, 57/57. The new widget regression reproduces Recruiter `OTHER` rejection and checks that the dialog closes without a framework exception.
- Full `dart format .` did not produce a completion summary in this runner and was stopped after it remained unresponsive. The changed rejection screen and its widget test had already been individually formatted and verified before this full-workspace attempt.
- The Android debug APK built and ran with the local-development Dart defines documented in `docs/deployment/local-development.md`. `flutter run -d emulator-5554` installed/launched it; Candidate login and the local Job feed loaded. APK path: `mobile/build/app/outputs/flutter-apk/app-debug.apk`.
- The first unconfigured build omitted local Dart defines and showed the configuration-required screen; it was replaced by the correctly configured local build. Updating the older emulator install first failed because its debug signing key differed, so the local app package was uninstalled and replaced. This cleared only app-local login/cache; PostgreSQL and Firebase Emulator records were preserved.
- The initial Gradle client-to-daemon loopback error cleared; the final configured build passed. Set `TEMP` and `TMP` to the repository `.tmp` directory for Windows Gradle/backend commands. This is an environment workaround, not an application setting.
- Cold emulator startup emitted skipped-frame and graphics/plugin warnings. The app opened and became usable; cold-start performance should be measured again on a less-loaded emulator/device.
- Initial `npm install` reported six audit advisories (2 moderate, 4 high); review and upgrade dependencies before release.

## Phase 10 — Staging and release

- Status: Not deployed. Local development does not require these services.
- Staging/production still need Neon PostgreSQL, a Render API/worker, production Firebase Auth/Storage/FCM, Brevo credentials and sender verification, and release signing/configuration.
- Never use `localhost` or `10.0.2.2` in a release build.

## Latest local acceptance record

- **Company Transfer — PARTIAL (Android).** Synthetic Company ownership changed to the target Recruiter; transfer audit exists; Jobs and Applications remained; old/new Recruiter authorization and socket access were checked. There was no Conversation on this Company at transfer time, so Chat/history retention through transfer was not verified.
- **Candidate reschedule — PASS (Android).** Two reschedules with `OTHER` were accepted; the old slot remained active while a request was pending; a third request was rejected by the configured quota.
- **NOT_HELD/replacement — PASS (Android/API/DB).** Interview `2340f632-d234-413b-a3ea-bc57af1b2a7f` was recorded `NOT_HELD` with `OTHER`; its Application remained `INTERVIEW`, had no Evaluation, and received a replacement in the same round.
- **COMPLETED/Evaluation/HIRED — PASS (Android/API/DB).** Interview `5eff1ef6-90c7-463d-ac17-b16ceb8cc5fd` completed; scores `[5, 4, 3, 4, 5]`, mean `4.2`; Application `052f3dd6-af81-4330-85d9-107039b35057` reached terminal `HIRED`. Candidate history and notification were visible; duplicate/terminal mutations were rejected.
- **REJECTED — PARTIAL (Android/API/DB on the prior installed debug APK).** Application `a7314982-9d18-4235-9b10-9cd7ffa0896b` reached `REJECTED` with reason `OTHER`; Candidate saw terminal status/history and the In-App notification. Conversation `633b8528-618e-477a-926d-021627278722` retained one synthetic message; Candidate Chat displayed read-only mode and disabled Send. The prior APK displayed a framework error after Recruiter confirmation; the source fix and widget regression pass. The updated APK completed Candidate Apply, but the Recruiter rejection was not repeated because ADB could no longer start its local server (`fdevent` socketpair initialization failed) and no emulator was listed in the current session.
- **Bug fix.** The prior APK surfaced a Flutter lifecycle exception after Recruiter confirmed `OTHER`. Root cause was disposing the dialog's `TextEditingController` while its TextField route was still transitioning. The screen now stores the detail string from `onChanged`; a widget regression reproduces rejection and passes without framework exceptions. The source fix is in the fresh configured APK; full Recruiter confirmation on that APK remains unverified.
- **Notifications.** Candidate In-App notification delivery/display passed. Real FCM delivery to an external device/provider remains unverified.
- **Fresh-APK Apply smoke check.** Candidate submitted a separate synthetic Application `2ceae6c7-62b9-4304-82f5-adf8d6960344` to the seeded `Product Research Intern` Job. It remains `SUBMITTED`. The safe demo seed was rerun and completed; source inspection confirmed it upserts demo records and does not rewrite existing Application states. Recruiter demo credentials were verified against the Auth Emulator, but the fresh-APK rejection action could not be performed after the current runner lost ADB/emulator access.
- **Regression.** Backend build PASS; 118/118 tests; no pending migrations; API health HTTP 200. Flutter analyze PASS; 57/57 tests. Configured debug APK build and `flutter run` PASS on `emulator-5554`. The safe demo seed completed without changing existing Application states.

## Remaining work and next milestone

1. Restore a working Android emulator/ADB session, then process Application `2ceae6c7-62b9-4304-82f5-adf8d6960344` on the fresh APK with the seeded Recruiter and repeat the REJECTED action. Recruiter credentials were verified against Firebase Auth Emulator; only the Android interaction remains.
2. Exercise Admin directory search/capability actions directly on Android with an authorized synthetic Admin. Broader capability delegation remains open under BIZ-08.
3. Complete real FCM, Brevo, Neon, Render, release-signing, and staging verification after external configuration.

## External setup still needed

- Real Firebase project/app and credentials for staging/production Auth, Storage and FCM.
- Brevo API key and verified sender for production reset email.
- Neon PostgreSQL URL and Render service/worker for staging.
- Android release signing configuration.
