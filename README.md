# WorkFace - Face Recognition Attendance Kiosk

WorkFace turns a device into an attendance kiosk: employees check in by looking at the camera, and the app recognizes their face on-device - no cloud round-trip needed.

<!-- ## 📸 Screenshots - coming soon -->

## ✨ Features

- Face-based employee check-in / check-out
- On-device face detection and recognition, works offline
- Face enrollment with camera capture
- Local attendance log stored on the device
- Multi-language UI (`easy_localization`)

## 🛠️ Tech stack

- **Flutter & Dart**
- **Camera:** `camera` plugin for live frame capture
- **Face detection:** Google ML Kit (`google_mlkit_face_detection`)
- **Face recognition:** TensorFlow Lite (`tflite_flutter`) running a MobileFaceNet model (`assets/mobilefacenet.tflite`) to generate face embeddings
- **Local database:** `sqflite` for employees and attendance records
- **Image processing:** `image` package (face cropping before embedding)
- **Structure:** models / views / controllers / services

## 📁 Project structure

```
lib/
├── controllers/
├── models/
├── services/      # face detection, embedding, database
├── views/
└── main.dart
```

## 🚀 Getting started

```bash
flutter pub get
flutter run
```
