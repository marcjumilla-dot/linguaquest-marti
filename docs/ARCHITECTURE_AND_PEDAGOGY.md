# Diseño Pedagógico y Arquitectura Técnica — App de Inglés para 10 Años (Android e iOS)

> **Estado del documento**: Fase 1 — Entregable de investigación, diseño pedagógico y arquitectura (pendiente de aprobación antes de iniciar la Fase 2).  
> **Nombre provisional del proyecto**: *LinguaQuest* (modificable antes de compilar).  
> **Público objetivo**: Niños y niñas de ~10 años (4.º–5.º de Primaria) hispanohablantes aprendiendo inglés de forma autónoma y segura.

---

## 1. Diseño Pedagógico para 10 Años

### 1.1 Perfil cognitivo y principios de diseño
A los 10 años el alumno ya lee y escribe con fluidez en español, comprende reglas implícitas a partir de ejemplos y busca **autonomía y reto justo**. Esto impone tres decisiones pedagógicas clave:
- **Tono visual y verbal**: ni infantilismo de preescolar (colores chillones, mascotas parlanchinas constantes, instrucciones sobreactuadas) ni frialdad corporativa de adulto. Se adopta una estética de **aventura exploradora moderna** (mapas de islas/misiones, tarjetas limpias, alto contraste, feedback breve y respetuoso).
- **Sesiones cortas y cerradas**: bloques de **5 a 10 minutos** (6–8 ejercicios por lección) para mantener alta la atención y terminar siempre con sensación de logro.
- **Error como información, nunca castigo**: si el niño falla, recibe una micro-pista clara y vuelve a intentarlo al final de la sesión; nunca pierde "vidas" ni se le bloquea el uso.

---

### 1.2 Progresión curricular alineada al MCER (CEFR)

La app se estructura en **4 niveles progresivos** inspirados en el Marco Común Europeo de Referencia (MCER) y los descriptores de Cambridge Young Learners (*Starters, Movers, Flyers*):

| Nivel | Equivalencia MCER | Perfil / Temática | Objetivos comunicativos y gramática implícita | Estado en MVP (v1) |
| :--- | :--- | :--- | :--- | :--- |
| **Nivel 1: Explorador** | **Pre-A1** (*Starters*) | Yo, mi familia, escuela, animales, casa, hobbies básicos | Presentarse, describir objetos y personas, expresar habilidades y posesiones. *To be*, *have got*, *can/can't*, plurales regulares, *there is/are*, *this/that*. | **Incluido (completo)** |
| **Nivel 2: Aventurero** | **A1** (*Movers*) | Rutinas diarias, comida, ciudad y direcciones, deportes, clima | Hablar de hábitos, pedir y dar indicaciones, describir acciones en curso, expresar gustos. *Present Simple* (+/-/¿?), *Present Continuous*, adverbios de frecuencia, preposiciones de lugar/tiempo, contables/incontables (*some/any*). | **Incluido (completo)** |
| **Nivel 3: Navegante** | **A1+** (*Bridge*) | Viajes, naturaleza, tecnología, anécdotas del fin de semana, planes | Contar hechos pasados sencillos, comparar cosas, hablar de planes próximos. *Past Simple* (regulares + irregulares frecuentes: *went, saw, ate, had, made*), comparativos/superlativos, *going to*, conectores (*because, then, but*). | **Incluido (completo)** |
| **Nivel 4: Pionero** | **A2** (*Flyers*) | Historias cortas, ciencia/espacio, resolución de problemas, opiniones | Narrar secuencias pasadas, dar consejos, justificar preferencias. *Past Continuous*, modales (*should, must, could*), futuro con *will*, cláusulas relativas básicas (*who, which, where*). | **Roadmap v2** (esquema preparado en v1) |

#### Prueba de nivel inicial opcional (*Placement Test*)
- **Duración**: 3–4 minutos (12 preguntas graduadas: 4 de Pre-A1, 4 de A1, 4 de A1+).
- **Competencias evaluadas**: vocabulario en contexto, listening (audio TTS), orden de frase y comprensión lectora breve.
- **Comportamiento**:
  - Es **opcional**: el niño (o padre/madre) puede elegir *"Empezar desde el Nivel 1"* o *"Hacer prueba rápida de nivel"*.
  - Según el acierto por bloques, recomienda y desbloquea el nivel inicial adecuado (p. ej., si supera Pre-A1 con ≥75%, desbloquea A1 como nivel activo), manteniendo siempre accesibles los niveles anteriores para repasar.

---

### 1.3 Competencias equilibradas y viabilidad técnica del Speaking

Cada unidad equilibra las 5 competencias fundamentales:

1. **Vocabulario contextual**: nunca palabras aisladas sin contexto. Cada ítem incluye frase de ejemplo, audio, pista visual/icono y traducción de apoyo consultable.
2. **Listening (Comprensión auditiva)**:
   - Reproducción mediante **TTS nativo del sistema operativo** (`en-GB` o `en-US` configurable en ajustes), con control de velocidad **Normal (`1.0x`)** y **Lenta (`0.75x`, modo "paso a paso")**.
   - El esquema de contenido incluye el campo opcional `audioAsset` para poder incorporar grabaciones de voz humana (MP3/OGG empaquetados offline) en futuras versiones sin tocar el código.
3. **Reading corto (Comprensión lectora)**:
   - Micro-textos reales de 3 a 5 frases con formatos cercanos a un niño de 10 años (mensaje de un amigo, ficha de animal, horario del colegio, postal de viaje, cartel de un parque) seguidos de 1–2 preguntas de comprensión.
4. **Gramática implícita (Enfoque inductivo)**:
   - En lugar de jerga gramatical abstracta, el niño interioriza patrones mediante **construcción de frases por bloques** (*Word Bank*) y **completar huecos en contexto**.
   - Ante un error, se muestra una **micro-pista concreta** de una línea (p. ej.: *"Con he / she / it el verbo suele llevar -s: She plays football"*).
5. **Speaking / Pronunciación — Evaluación honesta de viabilidad técnica y costes**:
   - **Por qué NO usamos APIs cloud de pronunciación en el MVP** (Azure Pronunciation Assessment, Google Cloud Speech, OpenAI Whisper/Realtime):
     1. **Privacidad infantil**: implican enviar audio con la voz de un menor a servidores de terceros.
     2. **Dependencia online**: rompen el principio *offline-first*.
     3. **Coste variable**: requieren claves de API, gestión de cuotas y riesgo de facturación si crece el uso.
   - **Solución técnica viable a coste 0 € en el MVP**:
     - **Reconocimiento de voz nativo en dispositivo (`on-device STT`)** usando los motores del propio sistema operativo (Apple Speech Framework en iOS, Android SpeechRecognizer en Android).
     - **Evaluación tolerante y motivadora**: normalización de texto (minúsculas, puntuación, contracciones como *don't / do not*), comparación por coincidencia de palabras clave y distancia de edición (Levenshtein) con umbral pedagógico flexible (~75–80%) para no frustrar al niño por el timbre infantil o acento en proceso.
     - **Fallback 100% offline garantizado**: si el dispositivo no tiene micrófono disponible, no soporta STT *on-device* sin red o el niño está en un sitio donde no puede hablar (coche, biblioteca), el ejercicio ofrece siempre el botón **"Practicar en silencio / Escuchar y repetir"** sin bloquear nunca su avance.

---

### 1.4 Mecánicas de motivación sanas (cero *dark patterns*)

| Incluido (Motivación sana) | Excluido explícitamente (Mecánicas tóxicas) |
| :--- | :--- |
| Sesiones cortas de 5–10 min con meta clara | Sistemas de "vidas / corazones" que bloquean al equivocarse |
| **Misiones diarias suaves** (ej. *"Completa 1 lección"*, *"Repasa 5 palabras"*) | Rachas punitivas que castigan o culpabilizan por descansar un día |
| **Repetición espaciada (SRS)** automática (modelo Leitner de 5 cajas: 1d, 3d, 7d, 14d, 30d) | Notificaciones push agresivas o manipuladoras |
| Estrellas/insignias por dominio real de unidades y vocabulario | *Loot boxes*, ruletas aleatorias o recompensas intermitentes adictivas |
| **Panel familiar local** (protegido con multiplicación sencilla) para ver progreso | Rankings públicos, chat con desconocidos, anuncios o compras integradas (IAP) |

---

### 1.5 Cumplimiento de privacidad infantil (RGPD-K / LOPDGDD / COPPA)

En España (art. 7 LOPDGDD / art. 8 RGPD, edad de consentimiento digital: 14 años) y EE. UU. (COPPA, menores de 13 años), la forma más sólida de cumplir es la **minimización radical de datos por diseño**:

- **Sin cuentas obligatorias**: no se solicita correo electrónico, contraseña, nombre real, fecha de nacimiento ni foto. El perfil es 100% local (un apodo o avatar predefinido).
- **Offline-first y almacenamiento exclusivo en el dispositivo**: todo el progreso, historial de respuestas y tarjetas SRS se guardan en una base de datos **SQLite local**.
- **Cero SDKs de terceros de rastreo o publicidad**: sin Google Analytics, sin Firebase Analytics, sin AdMob, sin Crashlytics ni Facebook SDK.
- **Tratamiento de voz**: cuando el niño usa el micrófono en ejercicios de Speaking, el audio se procesa mediante el servicio nativo del SO en modo *on-device* cuando está disponible y **nunca se almacena ni se sube a ningún servidor propio**.

#### Matriz estricta: Offline vs. Dependencias externas

| Funcionalidad | 100% Offline (Modo avión) | Requiere conexión / servicio externo |
| :--- | :---: | :---: |
| Navegación, niveles, unidades y lecciones | Sí | No |
| Vocabulario, Reading, Emparejamiento, Construcción de frases, Huecos | Sí | No |
| Repetición espaciada (SRS), misiones y progreso en SQLite | Sí | No |
| Prueba de nivel inicial | Sí | No |
| Audio TTS (`en-GB` / `en-US`) | Sí *(si el paquete de voz inglés del SO está instalado)* | Solo la 1.ª vez si el usuario descarga una voz de mayor calidad desde los Ajustes de Android/iOS |
| Speaking con STT (`speech_to_text`) | Sí en dispositivos modernos con *on-device recognition* | En modelos Android antiguos sin modelo offline local, Android puede delegar en Google Speech; la app permite saltar/modo escucha-y-repite offline en todo momento |

---

## 2. Comparativa y Elección de Stack (Android + iOS)

### 2.1 Comparativa técnica: React Native (Expo) vs. Flutter

| Criterio | React Native (Expo + TypeScript) | Flutter (Dart + Impeller) |
| :--- | :--- | :--- |
| **Compilación Android** | Buena, pero en cuanto se añaden módulos nativos como STT (`expo-speech-recognition`) se sale de Expo Go y requiere `expo prebuild` + Gradle (Development Build). | Directa y nativa desde el día 1 (`flutter build apk` / `appbundle`) sin puente JS ni modo "managed vs bare". |
| **Compilación iOS sin Mac** | **EAS Build** (nube de Expo): muy fluido, ~15–30 builds gratis/mes. Requiere cuenta Expo. | **Codemagic** (500 min/mes gratis en macOS M2) o **GitHub Actions** (`macos-latest`). Requiere fichero `codemagic.yaml` (se deja listo en el repo). |
| **TTS offline** | `expo-speech` (estable, usa voces del SO, 0 €). | `flutter_tts` (muy maduro, control fino de velocidad/tono/idioma y callbacks de estado, 0 €). |
| **STT (Speaking) on-device** | `expo-speech-recognition` (requiere Development Build / prebuild, no corre en Expo Go). | `speech_to_text` (integración directa con `onDevice: true`, sin cambios de flujo de compilación, 0 €). |
| **Animaciones y UX 10 años** | Buenas con `react-native-reanimated` + `lottie`, pero exige mantener sincronizadas versiones de bridge/JSI/Reanimated. | Excelentes de serie: motor gráfico **Impeller** (Metal/Vulkan) a 60–120 fps, animaciones implícitas integradas y renderizado idéntico en Android e iOS. |
| **Almacenamiento local (SQLite)** | `expo-sqlite` (muy bueno y rápido con JSI). | `sqflite` (estándar maduro y ligero) o `drift` (tipado). |
| **Testing y mantenimiento** | Jest + RNTL (a menudo requiere mockear módulos nativos y configurar Babel/Metro). | `flutter test` y `flutter analyze` integrados en el SDK: rápidos, deterministas y sin configuración externa de bundlers. |
| **Tamaño del binario** | ~20–35 MB (con Hermes + módulos nativos). | ~18–25 MB en release split-per-abi. |

### 2.2 Recomendación única justificada: **Flutter (Dart)**

Se recomienda **Flutter (canal estable, Dart 3)** como stack único para Android e iOS.

**Justificación principal**:
1. **Cero fricción entre prototipo y funciones nativas (TTS + STT + SQLite)**: en Expo, la gran ventaja inicial (*Expo Go*) desaparece en el momento en que introducimos reconocimiento de voz (`STT`) y compilación personalizada. En Flutter, el proyecto es nativo desde el minuto 1 y las tres piezas clave (`flutter_tts`, `speech_to_text`, `sqflite`) tienen soporte estable y directo.
2. **Calidad visual y consistencia para un niño de 10 años**: las interacciones clave de esta app (mover bloques de palabras para formar frases, tarjetas de emparejamiento, feedback inmediato, mapa de niveles) se benefician enormemente del motor gráfico unificado de Flutter, garantizando que Android e iOS se vean y respondan exactamente igual.
3. **Verificación real y mantenimiento sostenible**: el SDK unificado evita la fatiga de dependencias de Node/Metro/Babel/CocoaPods. Además, en este entorno de desarrollo podemos ejecutar `flutter analyze`, `flutter test` y compilar APK de Android reales en cada hito.
4. **Compilación iOS sin Mac resuelta a coste 0 €**: mediante **Codemagic** (plan gratuito de 500 minutos/mes en macOS M2) conectado al repositorio Git, con `codemagic.yaml` versionado en el proyecto.

**Contras honestas a asumir**:
- Lenguaje Dart (curva de aprendizaje pequeña si vienes de TypeScript/Java/C#, pero menos universal que JS/TS).
- Configurar la firma de código de Apple en Codemagic requiere un paso inicial manual en App Store Connect la primera vez que se quiera generar un `.ipa` distribuible.

### 2.3 Costes reales de herramientas y distribución

| Concepto | Coste real | Obligatorio |
| :--- | :--- | :--- |
| Flutter SDK, Dart, SQLite, `flutter_tts`, `speech_to_text` | **0 €** (Open Source) | Sí |
| Operación diaria de la app (offline, sin backend ni APIs) | **0 €/mes** | Sí |
| Compilación Android (local o GitHub Actions) | **0 €** | Sí |
| Compilación iOS sin Mac (Codemagic Free Tier: 500 min/mes) | **0 €/mes** | Solo para compilar iOS sin Mac |
| Distribución directa en Android (APK en el móvil/tablet de tu hijo) | **0 €** | Opcional (uso familiar inmediato) |
| Cuenta Google Play Developer (si se publica en Play Store) | **25 USD** (pago único) | Solo para publicación pública |
| Cuenta Apple Developer (necesaria para TestFlight / App Store / instalar en iPhone sin caducar cada 7 días) | **99 USD / año** | Solo para iOS estable/TestFlight *(limitación de Apple independiente de Flutter o Expo)* |

---

## 3. Arquitectura de Datos y Contenido Desacoplado

### 3.1 Principio de desacoplamiento
La lógica de la aplicación (UI, motor de evaluación, progreso, SRS) **nunca contiene textos de lecciones ni preguntas hardcodeadas**. Todo el currículo vive en archivos JSON declarativos bajo `assets/content/`, cargados mediante un manifiesto (`content_manifest.json`).

```
assets/content/
├── content_manifest.json          # Registro de niveles, versión de esquema y archivos
├── placement_test.json            # Prueba de nivel opcional (12 ítems)
└── levels/
    ├── level_1_pre_a1.json        # Nivel 1: Explorador (Pre-A1)
    ├── level_2_a1.json            # Nivel 2: Aventurero (A1)
    └── level_3_a1_plus.json       # Nivel 3: Navegante (A1+)
```

Para añadir el Nivel 4 (A2) o editar una lección en el futuro, basta con editar o agregar un JSON y declararlo en `content_manifest.json`.

### 3.2 Esquema JSON de contenidos

```json
{
  "schemaVersion": 1,
  "id": "level_1_pre_a1",
  "cefr": "Pre-A1",
  "order": 1,
  "title": "Explorador",
  "subtitle": "Primeros pasos en inglés",
  "accentColor": "#2E7D6B",
  "units": [
    {
      "id": "l1_u1",
      "order": 1,
      "title": "Meet Me & My Family",
      "titleEs": "Yo y mi familia",
      "icon": "family",
      "lessons": [
        {
          "id": "l1_u1_les1",
          "order": 1,
          "title": "Hello & Introductions",
          "estimatedMinutes": 6,
          "vocabulary": [
            {
              "id": "vocab_hello",
              "en": "Hello, my name is Alex.",
              "es": "Hola, me llamo Alex.",
              "word": "name",
              "translation": "nombre",
              "audioAsset": null
            }
          ],
          "exercises": [
            {
              "id": "ex_l1_u1_1_1",
              "type": "listen_choose",
              "promptEs": "Escucha y elige lo que dice",
              "ttsText": "My name is Maya and I am ten years old.",
              "audioAsset": null,
              "options": [
                "Me llamo Maya y tengo diez años.",
                "Me llamo Maya y tengo ocho años.",
                "Mi hermana Maya tiene diez años."
              ],
              "correctIndex": 0,
              "hintEs": "Fíjate en el número: 'ten' es diez.",
              "vocabIds": ["vocab_name", "vocab_ten"]
            }
          ]
        }
      ]
    }
  ]
}
```

#### Tipos de ejercicio soportados por el motor (`ExerciseType`)
1. `listen_choose`: reproduce frase/palabra vía TTS (o `audioAsset`) y el alumno elige la opción correcta.
2. `match_pairs`: empareja 4 pares de vocabulario o micro-frases (inglés ↔ español / pista).
3. `sentence_builder`: construye una frase en inglés tocando bloques de palabras en orden (con 1–2 distractores opcionales).
4. `fill_blank`: completa un hueco dentro de una frase contextualizada (gramática implícita).
5. `short_reading`: muestra un texto breve (3–5 frases) con botón de escucha opcional y pregunta de comprensión.
6. `speak_repeat`: escucha una frase modelo y la pronuncia (con STT *on-device* tolerante + botón de práctica offline sin micrófono).

### 3.3 Esquema SQLite local (Progreso y SRS)

El estado del usuario se almacena separado del contenido en SQLite (`lingua_quest.db`):

```sql
-- Perfil local (sin datos personales sensibles; soporta múltiples perfiles en v2)
CREATE TABLE user_profiles (
  id TEXT PRIMARY KEY,
  nickname TEXT NOT NULL,
  avatar_id TEXT NOT NULL,
  active_level_id TEXT NOT NULL,
  placement_completed INTEGER NOT NULL DEFAULT 0,
  tts_locale TEXT NOT NULL DEFAULT 'en-GB',
  tts_rate REAL NOT NULL DEFAULT 0.48,
  created_at INTEGER NOT NULL
);

-- Progreso por lección completada
CREATE TABLE lesson_progress (
  profile_id TEXT NOT NULL,
  lesson_id TEXT NOT NULL,
  best_score INTEGER NOT NULL,        -- 0..100
  stars INTEGER NOT NULL,             -- 1..3
  attempts INTEGER NOT NULL DEFAULT 1,
  completed_at INTEGER NOT NULL,
  PRIMARY KEY (profile_id, lesson_id)
);

-- Tarjetas de Repetición Espaciada (Leitner 5 cajas: 1d, 3d, 7d, 14d, 30d)
CREATE TABLE srs_cards (
  profile_id TEXT NOT NULL,
  vocab_id TEXT NOT NULL,
  level_id TEXT NOT NULL,
  box INTEGER NOT NULL DEFAULT 1,     -- 1..5
  next_review_at INTEGER NOT NULL,    -- epoch ms
  last_reviewed_at INTEGER,
  correct_streak INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (profile_id, vocab_id)
);

-- Registro diario ligero para misiones y resumen familiar (100% local)
CREATE TABLE daily_activity (
  profile_id TEXT NOT NULL,
  date_key TEXT NOT NULL,             -- YYYY-MM-DD
  lessons_completed INTEGER NOT NULL DEFAULT 0,
  reviews_completed INTEGER NOT NULL DEFAULT 0,
  minutes_practiced INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (profile_id, date_key)
);
```

### 3.4 Arquitectura de capas en Flutter

```
lib/
├── core/                  # Tema visual, constantes, utilidades de texto/similitud
├── data/
│   ├── content/           # Carga y validación de JSON desde assets/content/
│   ├── db/                # SQLite (AppDatabase, DAOs de progreso, SRS, actividad)
│   └── audio/             # Servicios encapsulados de TTS (flutter_tts) y STT (speech_to_text)
├── domain/
│   ├── models/            # Level, Unit, Lesson, Exercise, VocabItem, SrsCard, Mission
│   └── services/          # EvaluationEngine, SrsScheduler, PlacementEngine, MissionEngine
└── presentation/
    ├── navigation/        # Router declarativo (go_router)
    ├── onboarding/        # Bienvenida, elección de avatar/apodo y prueba de nivel opcional
    ├── home/              # Mapa de niveles, misiones del día y acceso a Repaso SRS
    ├── lesson/            # Runner de ejercicios + widgets por tipo de ejercicio
    ├── review/            # Sesión de repaso espaciado
    └── parent/            # Panel familiar (progreso, ajustes de voz, reset local)
```

---

## 4. Plan de Hitos del MVP (Fase 2)

### Qué entra en la v1 (MVP) vs. Qué se deja para v2

| En v1 (MVP) | Fuera de v1 (Roadmap v2+) |
| :--- | :--- |
| 3 niveles completos (Pre-A1, A1, A1+): 9 unidades, 27 lecciones reales, ~160+ ejercicios revisados | Nivel 4 (A2 Flyers) completo *(esquema JSON preparado)* |
| Prueba de nivel inicial opcional (12 preguntas) | Sincronización en la nube o cuentas de usuario |
| Los 6 tipos de ejercicio (`listen_choose`, `match_pairs`, `sentence_builder`, `fill_blank`, `short_reading`, `speak_repeat`) | Audios humanos pregrabados *(campo `audioAsset` preparado)* |
| TTS nativo (`en-GB` / `en-US`, velocidad normal y lenta) + Speaking con STT *on-device* y fallback offline | Evaluación fonética por fonema con API cloud (opt-in parental) |
| Repetición espaciada (SRS Leitner 5 cajas), misiones diarias sanas y panel familiar local | Selector multi-perfil para varios hermanos *(BD ya preparada)* |
| Tests unitarios/widgets + build Android verificado + configuración iOS (`Info.plist` + `codemagic.yaml`) + `README.md` | Publicación directa en Play Store / App Store |

### Desglose de hitos verificables de la Fase 2

1. **Hito 1 — Base técnica, persistencia y motor desacoplado**
   - Scaffolding Flutter (Android + iOS), arquitectura por capas, navegación (`go_router`), base de datos SQLite (`sqflite`), repositorios de progreso/SRS y motor declarativo de niveles y ejercicios leyendo JSON desde `assets/content/`.
   - *Verificación*: `flutter analyze`, tests unitarios de SQLite y carga de manifiesto JSON.
2. **Hito 2 — Contenido pedagógico completo (Pre-A1, A1 y A1+) + Repaso espaciado**
   - Redacción y curación completa de `placement_test.json` y 3 niveles (3 unidades/nivel, 3 lecciones/unidad = 27 lecciones, 6 ejercicios variados por lección = ~162 ejercicios reales en inglés + vocabulario etiquetado para SRS).
   - Flujo completo de lecciones, prueba de nivel y sesión de Repaso Inteligente (SRS).
   - *Verificación*: test automatizado de integridad curricular (valida que los 162+ ejercicios tienen respuestas válidas, sin duplicados ni placeholders, y referencias `vocabIds` consistentes), `flutter analyze` y `flutter test`.
3. **Hito 3 — Audio (TTS/STT), UX adaptada a 10 años y Panel Familiar**
   - Integración de `flutter_tts` (selector `en-GB`/`en-US`, botón velocidad normal/lenta), integración de `speech_to_text` (modo *on-device* con evaluador tolerante y fallback offline sin micrófono), animaciones fluidas de feedback, misiones diarias sanas y panel familiar protegido con puerta parental sencilla.
   - *Verificación*: tests de widgets y del evaluador de pronunciación/frases, `flutter analyze`, `flutter test`.
4. **Hito 4 — Calidad final, verificación de builds Android/iOS y documentación**
   - Suite completa de tests unitarios y de widgets, compilación real de Android (`flutter build apk --release`), verificación de permisos y configuración iOS (`Info.plist` para micrófono y reconocimiento de voz + `codemagic.yaml` listo para compilar iOS sin Mac) y `README.md` completo (cómo ejecutar, añadir lecciones JSON, compilar Android local e iOS en Codemagic).
   - *Verificación*: `flutter analyze` sin warnings, `flutter test` 100% verde, `flutter build apk --release` exitoso.

---

> **Parada obligatoria**: Este documento concluye la **Fase 1**. No se generará código de la aplicación hasta recibir tu aprobación explícita o ajustes sobre el diseño pedagógico, la elección de Flutter o el plan de hitos.
