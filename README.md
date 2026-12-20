# VibeChat

Aplikasi chat lengkap ala WhatsApp (Flutter, Android+iOS):
chat 1-1 & grup, voice/video call WebRTC, status 24 jam, channel publik,
backup Google Drive, dan Owner Panel.

- Package: `com.barz.vibechat`
- API backend: https://api.vibechat.barz.web.id (Vercel Functions, source di repo terpisah)
- Database akun: repo `vibechat-db` (GitHub Contents API)
- Chat/media/push: Firebase project `vibechat-518216` (Firestore @asia-southeast2)

## Keamanan (aturan proyek)
- Tidak ada secret di binary Flutter. JWT disimpan di Flutter Secure Storage.
- Password di-hash scrypt di backend. OTP: 6 digit, TTL 5 menit, maks 5 percobaan + rate limit.
- Owner tidak dapat melihat isi chat user — hanya metadata (dijaga di server).
- `.env`, `key.properties`, `*.jks`, service account JSON **tidak pernah** di-commit.

## Build APK
Otomatis via GitHub Actions (tab **Actions → Build VibeChat APK**):
1. push ke `main`, atau klik **Run workflow**.
2. Artifact `vibechat-apk` berisi APK release.

Lokal: `flutter pub get && flutter build apk --release`

## Setup manual yang pernah dibuat (lihat backend `OAUTH_SETUP.md`)
- Aktifkan Firebase Auth di console (1 klik)
- Daftarkan Android app di Firebase console → ganti `google-services.json`
- OAuth consent + Web client ID → set `GOOGLE_ALLOWED_CLIENT_IDS` di Vercel
