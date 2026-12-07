# Boogie Player

## Getting started

### 1. Install dependencies

```shell
flutter pub get
```

### 2. Generate code

Generated files (`*.mapper.dart`, `translations.g.dart`) are not versioned, so
they must be generated before the first compilation :

```shell
dart run build_runner build
dart run slang
```

Run `build_runner` again after modifying a `dart_mappable` model, and `slang`
after modifying a `.i18n.yaml` translation file.

### 3. Configure API keys

The URL of the backend is injected at compile time with `--dart-define` and is
not versioned. Create your own `api_keys.json` from the example :

```shell
cp api_keys.example.json api_keys.json
```

Then fill in `R2_PUBLIC_URL` with the public URL of the `boogieplayer` R2
bucket.

### 4. Run the app

```shell
flutter run -d {DEVICE_ID} --dart-define-from-file=api_keys.json
```

💡 Replace {DEVICE_ID} by the ID of your target device. You can find it by
running the command `flutter devices`

## Backend

The songs live in a public Cloudflare R2 bucket named `boogieplayer` :

- `catalog.json` lists the songs (its source is `backend/catalog.json`)
- `songs/` holds the recordings

A recording is named `<tempo> <title>.mp3`, the tempo being the one it was
recorded at, in bars per minute. Below 40 it is a slow song, otherwise a fast
one. A recording whose path holds "Rising" belongs to the Rising Star
repertoire, which only that category plays. The app plays it at the tempo chosen in a category by changing its speed
by `chosen tempo / recorded tempo`.

### One-time setup

```shell
npx wrangler login
npx wrangler r2 bucket create boogieplayer
npx wrangler r2 bucket dev-url enable boogieplayer
npx wrangler r2 bucket cors set boogieplayer --file backend/cors.json
```

### Publish songs

`ffprobe` (from ffmpeg) is needed to read the artist and the duration.

```shell
dart run tool/publish_song.dart {FILE_OR_FOLDER}...
```

Add `--no-upload` to only update `backend/catalog.json`.

A recording the bucket already serves is skipped, so a run that was stopped
can be started again. The catalog is published last, and only when every
recording went through.

### Deliveries

#### Android

Run the following command :

`flutter build appbundle --release --obfuscate --split-debug-info=android_X.X.X --dart-define-from-file=api_keys.json`

With 'X.X.X' being the version of the app.

#### iOS

Run the following command :

`flutter build ipa --obfuscate --split-debug-info=ios_X.X.X --dart-define-from-file=api_keys.json`

With 'X.X.X' being the version of the app.
