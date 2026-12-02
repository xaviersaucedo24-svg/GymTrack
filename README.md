# finalproject

Proyecto Final DAM

## Ejecutar y verificar

Requisitos: Flutter 3.47 o posterior y Android SDK configurado. Para preparar y
ejecutar la aplicación en un dispositivo o emulador Android:

```shell
flutter pub get
flutter run
```

Comprobaciones del proyecto:

```shell
flutter analyze
flutter test test
flutter build apk --debug
```

El APK de depuración se genera en
`build/app/outputs/flutter-apk/app-debug.apk`.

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
and does not require Firestore reads. Completed sessions are stored under
`users/{uid}/workouts/{workoutId}` with start/completion timestamps, exercise
snapshots, and each set's repetitions and weight in kilograms. Firestore
Security Rules must enforce ownership on the server before production use. The
progress view derives weekly activity, volume, per-exercise best lifts, load
progression, and an expandable session history from the signed-in user's
saved workouts. The profile screen lets the user update their display name in
Firebase Authentication and Firestore, and request a password-reset email.

The project now includes `firestore.rules`, linked from `firebase.json`. These
rules restrict profile, routine, and workout access to the authenticated owner,
deny writes to completed workouts, and validate top-level document fields and
limits. The app also validates nested exercise and set values before saving.
Rules are local project files only; they have not been deployed. Before any
deployment, inspect the current Firebase Console rules and merge intentionally,
because deploying replaces the active ruleset.

## Preparación de producción

Antes de publicar, configura una clave de firma de Android de producción fuera
del repositorio y sustituye la firma de depuración indicada en
`android/app/build.gradle.kts`. Revisa también las reglas activas del proyecto
Firebase y despliega las reglas intencionalmente. La compilación APK de
depuración no equivale a una compilación firmada para distribución.
