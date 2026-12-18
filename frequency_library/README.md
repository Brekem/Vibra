# Frequency Library

App Android (Flutter) con las 41 frecuencias más repetidas en videos de
YouTube, para escucharlas con audífonos.

- **Aviso obligatorio** en la primera ejecución (hay que marcar "He leído y
  entiendo" para continuar) y accesible siempre desde el icono ⓘ.
- **"Ponte tus audífonos"**: pantalla de bienvenida, aviso antes de reproducir
  si no se detectan audífonos, y parada automática si se desconectan.
- **6 familias**: Solfeggio (9), Afinación (2), Numerología (9), Planetarias
  (8), Ondas cerebrales (9, binaurales sobre una portadora de 200 Hz) y Rife (4).
- Reproductor con visualizador animado, temporizador, volumen, favoritas,
  búsqueda y reproducción en segundo plano con notificación.
- **Sesión guiada**: escanea el ambiente con el micrófono (30 s, bandas de
  tercio de octava) y reparte 30/60/90 min entre las 41 frecuencias: la mitad
  del tiempo a partes iguales y la otra mitad según cuánto le falta a la banda
  de cada frecuencia frente a la media del ambiente. Las binaurales van al
  final. Criterio hipotético (`lib/analysis/session_planner.dart`).

Cada descripción es lo que se le atribuye popularmente, no un efecto
comprobado; la app lo indica junto a cada frecuencia.

## Estructura

```
lib/
  data/frequencies.dart        Las 41 frecuencias y sus familias
  services/audio_engine.dart   Canal con el motor nativo
  services/app_prefs.dart      Preferencias (aviso, favoritas, volumen…)
  state/player_controller.dart Estado de reproducción y temporizador
  ui/                          Pantallas: bienvenida, biblioteca, reproductor
android/app/src/main/kotlin/com/brekem/frequency_library/
  ToneEngine.kt                Síntesis senoidal estéreo (binaural)
  PlaybackService.kt           Servicio en primer plano + notificación
  MainActivity.kt              Canal, detección de audífonos
```

## Compilar

```bash
cd frequency_library
flutter pub get
flutter test
flutter build apk --release
```

El workflow **Build Frequency Library APK** compila el APK en cada push que
toca esta carpeta. Para publicar un release: *Actions → Build Frequency Library
APK → Run workflow* con la versión (p. ej. `1.0.0`); crea la etiqueta
`library-v1.0.0` con el APK adjunto.
