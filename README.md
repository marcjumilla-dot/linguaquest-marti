# LinguaQuest Martí

Aplicación móvil **offline-first** para **Android e iOS** desarrollada en **Flutter (Dart)**, diseñada específicamente para que un niño o niña de **10 años** aprenda inglés de forma progresiva, autónoma y segura.

> El documento completo de diseño pedagógico, comparativa de stack y arquitectura técnica se encuentra en [`docs/ARCHITECTURE_AND_PEDAGOGY.md`](docs/ARCHITECTURE_AND_PEDAGOGY.md).

---

## Características del MVP (v1)

- **3 niveles completos alineados al MCER** (esquema JSON preparado para añadir el Nivel 4 / A2 sin tocar código):
  - **Nivel 1 — Explorador (Pre-A1)**: 3 unidades, 9 lecciones, 54 ejercicios reales (presentaciones, familia, números/colores, colegio, casa, preposiciones, animales y habilidades).
  - **Nivel 2 — Aventurero (A1)**: 3 unidades, 9 lecciones, 54 ejercicios reales (rutina diaria, Present Simple/Continuous, comida, cafetería, aficiones, ciudad, direcciones y clima).
  - **Nivel 3 — Navegante (A1+)**: 3 unidades, 9 lecciones, 54 ejercicios reales (Past Simple regular e irregular, preguntas/negaciones en pasado, comparativos, superlativos, medio ambiente, *going to* y tecnología).
- **Prueba de nivel inicial opcional** (12 preguntas graduadas, ~3 min) para desbloquear el nivel adecuado sin ocultar los anteriores.
- **6 tipos de ejercicio equilibrados en cada lección**:
  1. `listen_choose` (escucha activa con TTS normal `1.0x` y lento `0.75x`)
  2. `match_pairs` (emparejamiento interactivo con pronunciación al tocar)
  3. `sentence_builder` (construcción de frases por bloques)
  4. `fill_blank` (gramática implícita en contexto con micro-pistas)
  5. `short_reading` (micro-textos reales adaptados a 10 años)
  6. `speak_repeat` (pronunciación con STT *on-device* tolerante + modo offline sin micrófono)
- **Repetición espaciada (SRS)**: Baúl inteligente basado en el sistema Leitner de 5 cajas (1, 3, 7, 14 y 30 días) guardado en SQLite local.
- **Motivación sana y privacidad infantil (RGPD-K / LOPDGDD / COPPA)**:
  - Sesiones cortas de 5–10 min, misiones diarias suaves, cero vidas punitivas, cero anuncios, cero compras integradas, cero cuentas obligatorias y cero SDKs de rastreo.
  - **Panel Familiar** protegido con una multiplicación sencilla (`7 × 6`) para ver el progreso local, elegir acento (`en-GB` / `en-US`) y velocidad de voz, repetir la prueba de nivel o reiniciar datos locales.

---

## Separación estricta: Offline vs. Dependencias externas

| Funcionalidad | 100% Offline (Modo avión) | Notas |
| :--- | :---: | :--- |
| Niveles, unidades, lecciones y los 162 ejercicios | Sí | Todo el currículo está empaquetado en `assets/content/`. |
| Progreso, estrellas, misiones y Repaso SRS | Sí | Persistido exclusivamente en SQLite local (`linguaquest_marti.db`). |
| Audio TTS (`en-GB` / `en-US`, normal y lento) | Sí | Usa el motor nativo del SO. Solo requiere descarga puntual en Ajustes del dispositivo si no tiene voz inglesa instalada. |
| Pronunciación (`speak_repeat`) | Sí (con fallback) | Prioriza reconocimiento *on-device* (`onDevice: true`) sin enviar voz a servidores propios. Si el dispositivo no dispone de STT offline o el alumno está en silencio, siempre permite completar con *"Ya la he repetido en voz alta (modo offline)"*. |

---

## Cómo ejecutar en local

### Requisitos previos
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (canal estable, Dart 3+)
- Android Studio / Android SDK (para emulador o dispositivo Android)
- Xcode en macOS (solo si compilas iOS en local; si no tienes Mac, usa Codemagic más abajo)

### Comandos principales
```bash
# 1. Instalar dependencias
flutter pub get

# 2. Análisis estático (linter)
flutter analyze

# 3. Ejecutar toda la suite de tests (unidad, SQLite, integridad curricular y widgets)
flutter test

# 4. Ejecutar en emulador o dispositivo conectado
flutter run
```

---

## Cómo generar instalables (Android e iOS)

### Android (en local, 0 €)
```bash
# APK listo para instalar directamente en un móvil o tablet Android
flutter build apk --release
# Salida: build/app/outputs/flutter-apk/app-release.apk

# App Bundle (AAB) si deseas subirlo a Google Play
flutter build appbundle --release
```

### iOS sin disponer de Mac (Codemagic, 0 €/mes hasta 500 min)
El repositorio incluye [`codemagic.yaml`](codemagic.yaml) ya configurado con dos workflows (`android-release` e `ios-release`) y [`ios/Runner/Info.plist`](ios/Runner/Info.plist) con los permisos de micrófono y reconocimiento de voz declarados:

1. Sube este repositorio a GitHub/GitLab/Bitbucket.
2. Crea una cuenta gratuita en [Codemagic](https://codemagic.io/) (500 min/mes gratis en macOS M2) y conecta el repositorio.
3. Ejecuta el workflow **`ios-release`**:
   - Sin cuenta Apple Developer vinculada, verifica la compilación completa en macOS (`flutter build ios --release --no-codesign`).
   - Con tu cuenta Apple Developer (99 USD/año) vinculada en Codemagic (*Code signing identities*), genera automáticamente el `.ipa` firmado listo para TestFlight o instalación en el iPhone/iPad de Martí.

---

## Cómo añadir o editar lecciones sin tocar código

Todo el contenido vive desacoplado en `assets/content/`:

```text
assets/content/
├── content_manifest.json          # Lista de niveles activos
├── placement_test.json            # Prueba de nivel opcional (12 preguntas)
└── levels/
    ├── level_1_pre_a1.json
    ├── level_2_a1.json
    └── level_3_a1_plus.json
```

Para añadir el **Nivel 4 (A2)** o modificar cualquier ejercicio:
1. Crea `assets/content/levels/level_4_a2.json` siguiendo exactamente el esquema de los niveles existentes.
2. Registra `"levels/level_4_a2.json"` en `assets/content/content_manifest.json`.
3. Ejecuta `flutter test test/curriculum_integrity_test.dart` para validar automáticamente que no haya IDs duplicados, índices fuera de rango ni palabras faltantes en `wordBank`.
