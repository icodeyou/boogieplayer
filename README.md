# Boogie Player

## Getting started

### 1. Install dependencies

```shell
flutter pub get
```

### 2. Generate code

The generated translations (`translations.g.dart`) are not versioned, so they
must be generated before the first compilation :

```shell
dart run slang
```

Run `slang` again after modifying a `.i18n.yaml` translation file.

### 3. Run the app

```shell
flutter run -d {DEVICE_ID}
```

💡 Replace {DEVICE_ID} by the ID of your target device. You can find it by
running the command `flutter devices`

### Deliveries

#### Android

Run the following command :

`flutter build appbundle --release --obfuscate --split-debug-info=android_X.X.X`

With 'X.X.X' being the version of the app.

#### iOS

Run the following command :

`flutter build ipa --obfuscate --split-debug-info=ios_X.X.X`

With 'X.X.X' being the version of the app.
