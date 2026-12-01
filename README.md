# finalproject

Proyecto Final DAM

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Firebase Authentication

GymTrack uses Firebase Authentication with email and password. Enable the
Email/Password provider in the Firebase Console under **Authentication >
Sign-in method** before testing registration or sign-in. The project already
contains its Firebase app configuration; do not regenerate it as part of normal
development.

## Cloud Firestore

The signed-in user's profile is stored at `users/{uid}` and is loaded through
the current Firebase Authentication user. The client repository does not query
other users' profile documents. User routines are stored under
`users/{uid}/routines/{routineId}`. The exercise catalog is bundled with the app
and does not require Firestore reads. Firestore Security Rules must enforce
ownership on the server before production use.
