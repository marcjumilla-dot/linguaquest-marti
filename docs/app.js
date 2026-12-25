(() => {
  'use strict';

  const STORAGE_KEY = 'linguaquest_marti_v1';
  const LEITNER_DAYS = [1, 3, 7, 14, 30];
  const SPEAKING_THRESHOLD = 0.72;

  const CONTRACTIONS = {
    "i'm": 'i am', "you're": 'you are', "he's": 'he is', "she's": 'she is',
    "it's": 'it is', "we're": 'we are', "they're": 'they are',
    "i've": 'i have', "you've": 'you have', "we've": 'we have', "they've": 'they have',
    "don't": 'do not', "doesn't": 'does not', "didn't": 'did not',
    "can't": 'cannot', "won't": 'will not', "isn't": 'is not', "aren't": 'are not',
    "wasn't": 'was not', "weren't": 'were not', "haven't": 'have not', "hasn't": 'has not',
    "let's": 'let us', "that's": 'that is', "there's": 'there is',
    "what's": 'what is', "where's": 'where is'
  };

  const UNIT_EMOJI = {
    family: '👨‍👩‍👧‍👦', school: '🎒', animals: '🐬',
    routine: '☀️', food: '🥪', city: '🏙️',
    travel: '🧳', nature: '🌲', tech: '🚀'
  };

  const AVATARS = [
    { id: 'compass', label: 'Explorador', emoji: '🧭' },
    { id: 'rocket', label: 'Astronauta', emoji: '🚀' },
    { id: 'owl', label: 'Sabio', emoji: '🦉' },
    { id: 'bolt', label: 'Aventurero', emoji: '⚡' }
  ];

  // ---------- Text Normalization & Similarity ----------
  function normalizeText(input) {
    const cleaned = String(input || '')
      .toLowerCase()
      .replace(/[’‘`]/g, "'")
      .trim();
    if (!cleaned) return '';
    const out = [];
    for (const raw of cleaned.split(/\s+/)) {
      const tok = raw.replace(/[^a-z0-9']/g, '');
      if (!tok) continue;
      if (CONTRACTIONS[tok]) {
        out.push(...CONTRACTIONS[tok].split(' '));
      } else {
        out.push(tok.replace(/'/g, ''));
      }
    }
    return out.join(' ').trim();
  }

  function levenshtein(a, b) {
    if (a === b) return 0;
    if (!a.length) return b.length;
    if (!b.length) return a.length;
    const prev = Array.from({ length: b.length + 1 }, (_, i) => i);
    const curr = new Array(b.length + 1).fill(0);
    for (let i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (let j = 1; j <= b.length; j++) {
        const cost = a[i - 1] === b[j - 1] ? 0 : 1;
        curr[j] = Math.min(curr[j - 1] + 1, prev[j] + 1, prev[j - 1] + cost);
      }
      for (let j = 0; j <= b.length; j++) prev[j] = curr[j];
    }
    return prev[b.length];
  }

  function similarity(expected, actual) {
    const a = normalizeText(expected);
    const b = normalizeText(actual);
    if (!a && !b) return 1;
    if (!a || !b) return 0;
    if (a === b) return 1;
    const maxLen = Math.max(a.length, b.length);
    const charScore = 1 - levenshtein(a, b) / maxLen;
    const expTokens = a.split(' ');
    const actSet = new Set(b.split(' '));
    const matched = expTokens.filter((t) => actSet.has(t)).length;
    const wordScore = matched / expTokens.length;
    return charScore * 0.55 + wordScore * 0.45;
  }

  function todayKey() {
    const d = new Date();
    const y = d.getFullYear();
    const m = String(d.getMonth() + 1).padStart(2, '0');
    const day = String(d.getDate()).padStart(2, '0');
    return `${y}-${m}-${day}`;
  }

  function esc(str) {
    return String(str ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function shuffleDeterministic(arr, seedStr) {
    const copy = arr.slice();
    let seed = 0;
    for (let i = 0; i < seedStr.length; i++) {
      seed = (seed * 31 + seedStr.charCodeAt(i)) >>> 0;
    }
    for (let i = copy.length - 1; i > 0; i--) {
      seed = (seed * 1664525 + 1013904223) >>> 0;
      const j = seed % (i + 1);
      [copy[i], copy[j]] = [copy[j], copy[i]];
    }
    return copy;
  }

  // ---------- Local Storage Persistence (100% Offline, RGPD-K / COPPA) ----------
  function loadState() {
    try {
      const raw = localStorage.getItem(STORAGE_KEY);
      if (raw) return JSON.parse(raw);
    } catch (_) {}
    return {
      profile: null,
      lessonProgress: {},
      srsCards: {},
      dailyActivity: {},
      dismissedInstallTip: false
    };
  }

  function saveState() {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch (_) {}
  }

  // ---------- iOS Safari-Compatible TTS & Optional On-Device STT ----------
  function speak(text, slow = false) {
    if (!('speechSynthesis' in window) || !text) return;
    try {
      window.speechSynthesis.cancel();
      const u = new SpeechSynthesisUtterance(text);
      const locale = state.profile?.ttsLocale || 'en-GB';
      const baseRate = state.profile?.ttsRate || 0.95;
      u.lang = locale;
      u.rate = slow ? Math.max(0.55, baseRate * 0.72) : baseRate;
      const voices = window.speechSynthesis.getVoices();
      const exact = voices.find((v) => v.lang && v.lang.toLowerCase() === locale.toLowerCase());
      const prefix = voices.find((v) => v.lang && v.lang.toLowerCase().startsWith('en'));
      if (exact) u.voice = exact;
      else if (prefix) u.voice = prefix;
      window.speechSynthesis.speak(u);
    } catch (_) {}
  }

  function stopAudio() {
    if ('speechSynthesis' in window) {
      try { window.speechSynthesis.cancel(); } catch (_) {}
    }
    if (activeRecognition) {
      try { activeRecognition.stop(); } catch (_) {}
      activeRecognition = null;
    }
  }

  let activeRecognition = null;

  function supportsStt() {
    return Boolean(window.SpeechRecognition || window.webkitSpeechRecognition);
  }

  // ---------- App Global Runtime ----------
  let curriculum = null;
  let state = loadState();
  let route = { name: 'onboarding' };

  const root = document.getElementById('app');

  async function loadCurriculum() {
    const manifest = await fetch('./content/content_manifest.json').then((r) => r.json());
    const levels = await Promise.all(
      manifest.levelFiles.map((f) => fetch(`./content/${f}`).then((r) => r.json()))
    );
    levels.sort((a, b) => a.order - b.order);
    const placementTest = await fetch(`./content/${manifest.placementTestFile}`).then((r) => r.json());

    const levelById = {};
    const lessonById = {};
    const lessonToLevelId = {};
    const vocabById = {};

    for (const lvl of levels) {
      levelById[lvl.id] = lvl;
      for (const unit of lvl.units) {
        for (const les of unit.lessons) {
          lessonById[les.id] = les;
          lessonToLevelId[les.id] = lvl.id;
          for (const v of les.vocabulary) {
            vocabById[v.id] = v;
          }
        }
      }
    }

    curriculum = { levels, placementTest, levelById, lessonById, lessonToLevelId, vocabById };
  }

  function totalStars() {
    return Object.values(state.lessonProgress).reduce((s, p) => s + (p.stars || 0), 0);
  }

  function levelCompletionRatio(level) {
    let total = 0;
    let done = 0;
    for (const u of level.units) {
      for (const l of u.lessons) {
        total++;
        if (state.lessonProgress[l.id]) done++;
      }
    }
    return total ? done / total : 0;
  }

  function isLevelUnlocked(level) {
    if (level.order <= 1) return true;
    const activeOrder = curriculum.levelById[state.profile?.activeLevelId]?.order || 1;
    if (level.order <= activeOrder) return true;
    const prev = curriculum.levels.find((l) => l.order === level.order - 1);
    return !prev || levelCompletionRatio(prev) >= 0.6;
  }

  function getDueSrsCards() {
    const now = Date.now();
    return Object.values(state.srsCards)
      .filter((c) => c.nextReviewAt <= now)
      .sort((a, b) => a.box - b.box || a.nextReviewAt - b.nextReviewAt)
      .slice(0, 12);
  }

  function recordActivity({ lessons = 0, reviews = 0, minutes = 0 }) {
    const key = todayKey();
    const prev = state.dailyActivity[key] || { lessons: 0, reviews: 0, minutes: 0 };
    state.dailyActivity[key] = {
      lessons: prev.lessons + lessons,
      reviews: prev.reviews + reviews,
      minutes: prev.minutes + minutes
    };
  }

  function isStandaloneMode() {
    return window.matchMedia('(display-mode: standalone)').matches || window.navigator.standalone === true;
  }

  function navigate(nextRoute) {
    stopAudio();
    route = nextRoute;
    window.scrollTo(0, 0);
    render();
  }

  // ---------- Views ----------
  function render() {
    if (!curriculum) return;
    if (!state.profile && route.name !== 'onboarding') {
      route = { name: 'onboarding' };
    }
    switch (route.name) {
      case 'onboarding': return renderOnboarding();
      case 'placement': return renderPlacement();
      case 'home': return renderHome();
      case 'lesson': return renderLesson();
      case 'review': return renderReview();
      case 'parent': return renderParent();
      default: return renderHome();
    }
  }

  // 1. Onboarding
  let obNickname = 'Martí';
  let obAvatar = 'compass';

  function renderOnboarding() {
    root.innerHTML = `
      <div class="hero">
        <h1>🧭 LinguaQuest Martí</h1>
        <p>Aprende inglés paso a paso (Pre-A1 a A1+), 100% offline y privado en tu iPhone o Android. Sesiones cortas de 5 a 10 minutos, sin anuncios ni cuentas.</p>
      </div>
      <div class="section-label">¿Cómo te llamamos?</div>
      <input id="ob-name" class="input" type="text" maxlength="20" value="${esc(obNickname)}" placeholder="Tu apodo (ej. Martí)" />
      <div class="section-label">Elige tu insignia</div>
      <div class="avatar-grid">
        ${AVATARS.map((a) => `
          <button class="avatar-option ${obAvatar === a.id ? 'selected' : ''}" data-avatar="${a.id}">
            <span style="font-size:22px">${a.emoji}</span>
            <span>${a.label}</span>
          </button>
        `).join('')}
      </div>
      <button id="ob-placement" class="btn btn-primary mb-12">🎯 Hacer prueba rápida de nivel (3 min)</button>
      <button id="ob-start" class="btn btn-outline">▶️ Empezar desde Nivel 1 (Pre-A1)</button>
      <p class="muted center-text mt-16">🔒 Privacidad infantil: todo se guarda solo en este dispositivo.</p>
    `;

    root.querySelector('#ob-name').addEventListener('input', (e) => {
      obNickname = e.target.value;
    });
    root.querySelectorAll('[data-avatar]').forEach((btn) => {
      btn.addEventListener('click', () => {
        obAvatar = btn.dataset.avatar;
        renderOnboarding();
      });
    });

    const createProfile = () => {
      state.profile = {
        nickname: (obNickname || '').trim() || 'Martí',
        avatarId: obAvatar,
        activeLevelId: curriculum.levels[0].id,
        placementCompleted: false,
        ttsLocale: 'en-GB',
        ttsRate: 0.95
      };
      saveState();
    };

    root.querySelector('#ob-placement').addEventListener('click', () => {
      createProfile();
      startPlacement();
    });
    root.querySelector('#ob-start').addEventListener('click', () => {
      createProfile();
      navigate({ name: 'home' });
    });
  }

  // 2. Placement Test
  let ptState = null;

  function startPlacement() {
    ptState = { index: 0, selected: null, answers: {}, result: null };
    navigate({ name: 'placement' });
  }

  function renderPlacement() {
    const test = curriculum.placementTest;
    if (!ptState) startPlacement();

    if (ptState.result) {
      const rec = curriculum.levelById[ptState.result.recommendedLevelId];
      root.innerHTML = `
        <div class="topbar"><h1>Tu punto de partida</h1></div>
        <div class="spacer"></div>
        <div class="card center-text" style="padding:26px">
          <div style="font-size:48px">🏁</div>
          <h2 style="margin:10px 0 6px">${esc(rec.title)} (${esc(rec.cefr)})</h2>
          <p class="muted" style="font-size:15px">${esc(ptState.result.summaryEs)}</p>
        </div>
        <div class="spacer"></div>
        <button id="pt-home" class="btn btn-primary">🗺️ Ir a mi mapa de aventura</button>
      `;
      root.querySelector('#pt-home').addEventListener('click', () => navigate({ name: 'home' }));
      return;
    }

    const q = test.questions[ptState.index];
    const ex = q.exercise;
    const pct = Math.round(((ptState.index + 1) / test.questions.length) * 100);

    root.innerHTML = `
      <div class="topbar">
        <h1>Prueba de nivel (${ptState.index + 1}/${test.questions.length})</h1>
        <button id="pt-skip" class="icon-btn" title="Saltar" style="width:auto;padding:0 12px;font-size:13px;font-weight:700">Saltar</button>
      </div>
      <div class="progress-track mb-12"><div class="progress-fill" style="width:${pct}%"></div></div>
      <div class="badge">Nivel ${esc(q.cefr)}</div>
      <h2 class="prompt-title">${esc(ex.promptEs)}</h2>
      ${ex.ttsText ? `
        <div class="btn-row mb-12">
          <button id="pt-play" class="btn btn-tonal">🔊 Escuchar</button>
          <button id="pt-slow" class="btn btn-outline btn-compact">🐢 Lento</button>
        </div>
      ` : ''}
      ${ex.readingText ? `<div class="reading-box">${esc(ex.readingText)}</div>` : ''}
      ${ex.sentenceWithBlank ? `<div class="sentence-box"><strong>${esc(ex.sentenceWithBlank)}</strong></div>` : ''}
      ${ex.questionEn ? `<p style="font-weight:800;margin:0 0 12px">${esc(ex.questionEn)}</p>` : ''}
      <div>
        ${ex.options.map((opt, i) => `
          <button class="option-btn ${ptState.selected === i ? 'selected' : ''}" data-opt="${i}">${esc(opt)}</button>
        `).join('')}
      </div>
      <div class="spacer"></div>
      <button id="pt-next" class="btn btn-primary mt-10" ${ptState.selected === null ? 'disabled' : ''}>
        ${ptState.index + 1 < test.questions.length ? 'Siguiente' : 'Ver mi nivel recomendado'}
      </button>
    `;

    root.querySelector('#pt-skip').addEventListener('click', () => navigate({ name: 'home' }));
    if (ex.ttsText) {
      root.querySelector('#pt-play').addEventListener('click', () => speak(ex.ttsText, false));
      root.querySelector('#pt-slow').addEventListener('click', () => speak(ex.ttsText, true));
    }
    root.querySelectorAll('[data-opt]').forEach((btn) => {
      btn.addEventListener('click', () => {
        ptState.selected = Number(btn.dataset.opt);
        renderPlacement();
      });
    });
    root.querySelector('#pt-next').addEventListener('click', () => {
      if (ptState.selected === null) return;
      ptState.answers[q.id] = ptState.selected === ex.correctIndex;
      if (ptState.index + 1 < test.questions.length) {
        ptState.index++;
        ptState.selected = null;
        renderPlacement();
      } else {
        const counts = {};
        const correct = {};
        let totalOk = 0;
        for (const item of test.questions) {
          counts[item.levelId] = (counts[item.levelId] || 0) + 1;
          if (ptState.answers[item.id]) {
            totalOk++;
            correct[item.levelId] = (correct[item.levelId] || 0) + 1;
          }
        }
        let recId = curriculum.levels[0].id;
        for (let i = 0; i < curriculum.levels.length - 1; i++) {
          const id = curriculum.levels[i].id;
          const ratio = (correct[id] || 0) / (counts[id] || 1);
          if (ratio >= 0.75) recId = curriculum.levels[i + 1].id;
          else break;
        }
        const recLvl = curriculum.levelById[recId];
        state.profile.activeLevelId = recId;
        state.profile.placementCompleted = true;
        saveState();
        ptState.result = {
          recommendedLevelId: recId,
          summaryEs: `Has acertado ${totalOk} de ${test.questions.length} preguntas. Te recomendamos empezar en ${recLvl.title} (${recLvl.cefr}), y siempre podrás repasar los niveles anteriores.`
        };
        renderPlacement();
      }
    });
  }

  // 3. Home Explorer Map
  function renderHome() {
    const p = state.profile;
    const activeLevel = curriculum.levelById[p.activeLevelId] || curriculum.levels[0];
    const due = getDueSrsCards();
    const srsTotal = Object.keys(state.srsCards).length;
    const today = state.dailyActivity[todayKey()] || { lessons: 0, reviews: 0, minutes: 0 };

    const missions = [
      { title: 'Completa 1 lección hoy', cur: Math.min(today.lessons, 1), target: 1 },
      { title: due.length > 0 ? 'Repasa 4 palabras del baúl' : 'Practica 4 tarjetas de vocabulario', cur: Math.min(today.reviews, 4), target: 4 },
      { title: 'Dedica 5 minutos al inglés', cur: Math.min(today.minutes, 5), target: 5 }
    ];

    const showIosTip = !isStandaloneMode() && !state.dismissedInstallTip;

    root.innerHTML = `
      <div class="topbar">
        <h1>¡Hola, ${esc(p.nickname)}!</h1>
        <div class="topbar-actions">
          <span class="star-pill">⭐ ${totalStars()}</span>
          <button id="btn-parent" class="icon-btn" title="Panel Familiar">🛡️</button>
        </div>
      </div>

      ${showIosTip ? `
        <div class="ios-install-banner">
          <div>
            <strong>Instálala en iPhone como app:</strong> pulsa el botón <strong>Compartir</strong> (cuadrado con flecha) en Safari y elige <strong>«Añadir a pantalla de inicio»</strong>.
          </div>
          <button id="dismiss-tip" aria-label="Cerrar">×</button>
        </div>
      ` : ''}

      <div class="level-tabs">
        ${curriculum.levels.map((lvl) => {
          const unlocked = isLevelUnlocked(lvl);
          const active = lvl.id === activeLevel.id;
          return `
            <button
              class="level-chip ${active ? 'active' : ''} ${!unlocked ? 'locked' : ''}"
              style="${active ? `background:${lvl.accentColor}` : ''}"
              data-lvl="${lvl.id}"
              ${!unlocked ? 'disabled' : ''}
            >
              ${unlocked ? '🗺️' : '🔒'} ${esc(lvl.cefr)} · ${esc(lvl.title)}
            </button>
          `;
        }).join('')}
      </div>

      <div id="btn-review" class="card card-clickable" style="display:flex;align-items:center;gap:14px">
        <div style="font-size:28px;background:#FEF4E4;padding:10px;border-radius:14px">✨</div>
        <div style="flex:1">
          <div style="font-weight:800;font-size:15px">Repaso Inteligente (Baúl SRS)</div>
          <div class="muted">${
            due.length > 0
              ? `Tienes ${due.length} palabras listas para reforzar`
              : srsTotal === 0
                ? 'Completa tu primera lección para llenar el baúl'
                : `¡Al día! Puedes repasar tus ${srsTotal} palabras cuando quieras`
          }</div>
        </div>
        <span style="font-size:20px;color:#94A3B8">›</span>
      </div>

      <div class="card">
        <div style="font-weight:800;font-size:15px">🏆 Misiones de hoy (5–10 min)</div>
        ${missions.map((m) => {
          const pct = Math.round((m.cur / m.target) * 100);
          const done = m.cur >= m.target;
          return `
            <div class="mission-item">
              <div class="mission-header">
                <span>${done ? '✅' : '○'} ${esc(m.title)}</span>
                <span>${m.cur}/${m.target}</span>
              </div>
              <div class="progress-track">
                <div class="progress-fill ${done ? 'done' : ''}" style="width:${pct}%"></div>
              </div>
            </div>
          `;
        }).join('')}
      </div>

      <div class="level-banner" style="background:${activeLevel.accentColor}">
        <div>
          <small>NIVEL ${activeLevel.order} · ${esc(activeLevel.cefr)}</small>
          <h2>${esc(activeLevel.title)}</h2>
          <p>${esc(activeLevel.subtitle)}</p>
        </div>
        <div class="pct-box">
          <strong>${Math.round(levelCompletionRatio(activeLevel) * 100)}%</strong>
          <span>completado</span>
        </div>
      </div>

      ${activeLevel.units.map((unit) => `
        <div class="card">
          <div class="unit-header">
            <div class="unit-icon" style="background:${activeLevel.accentColor}22">${UNIT_EMOJI[unit.icon] || '🌟'}</div>
            <div>
              <div style="font-weight:800;font-size:15.5px">Unidad ${unit.order}: ${esc(unit.title)}</div>
              <div class="muted">${esc(unit.titleEs)}</div>
            </div>
          </div>
          ${unit.lessons.map((les) => {
            const prog = state.lessonProgress[les.id];
            const stars = prog ? prog.stars : 0;
            return `
              <button class="lesson-tile ${stars > 0 ? 'completed' : ''}" data-lesson="${les.id}">
                <div>
                  <div class="lesson-title">${stars > 0 ? '✓ ' : '▶ '}${esc(les.title)}</div>
                  <div class="lesson-sub">${esc(les.titleEs)} · ${les.estimatedMinutes} min</div>
                </div>
                <div style="font-size:15px;letter-spacing:1px">${'⭐'.repeat(stars)}${'☆'.repeat(3 - stars)}</div>
              </button>
            `;
          }).join('')}
        </div>
      `).join('')}
    `;

    const dismiss = root.querySelector('#dismiss-tip');
    if (dismiss) {
      dismiss.addEventListener('click', () => {
        state.dismissedInstallTip = true;
        saveState();
        renderHome();
      });
    }
    root.querySelector('#btn-parent').addEventListener('click', () => {
      parentUnlocked = false;
      navigate({ name: 'parent' });
    });
    root.querySelector('#btn-review').addEventListener('click', () => startReview());
    root.querySelectorAll('[data-lvl]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.profile.activeLevelId = btn.dataset.lvl;
        saveState();
        renderHome();
      });
    });
    root.querySelectorAll('[data-lesson]').forEach((btn) => {
      btn.addEventListener('click', () => startLesson(btn.dataset.lesson));
    });
  }

  // 4. Interactive Lesson Runner (All 6 exercise types)
  let lesState = null;

  function startLesson(lessonId) {
    const lesson = curriculum.lessonById[lessonId];
    if (!lesson) return;
    lesState = {
      lesson,
      startedAt: Date.now(),
      queue: lesson.exercises.slice(),
      totalOriginal: lesson.exercises.length,
      index: 0,
      firstTryCorrect: 0,
      missedExIds: new Set(),
      missedVocabIds: new Set(),
      selectedOpt: null,
      selectedWordIndices: [],
      selectedLeft: null,
      matchedPairs: {},
      shuffledRight: [],
      recognizedSpeech: '',
      isListening: false,
      feedback: null,
      finished: false,
      finalScore: 0,
      finalStars: 0
    };
    prepareCurrentExercise();
    navigate({ name: 'lesson', lessonId });
  }

  function prepareCurrentExercise() {
    const ex = lesState.queue[lesState.index];
    lesState.selectedOpt = null;
    lesState.selectedWordIndices = [];
    lesState.selectedLeft = null;
    lesState.matchedPairs = {};
    lesState.recognizedSpeech = '';
    lesState.isListening = false;
    lesState.feedback = null;
    lesState.shuffledRight =
      ex.type === 'match_pairs'
        ? shuffleDeterministic(ex.pairs.map((p) => p.right), ex.id)
        : [];
  }

  function canCheckCurrent(ex) {
    switch (ex.type) {
      case 'listen_choose':
      case 'fill_blank':
      case 'short_reading':
        return lesState.selectedOpt !== null;
      case 'sentence_builder':
        return lesState.selectedWordIndices.length > 0;
      case 'match_pairs':
        return Object.keys(lesState.matchedPairs).length === ex.pairs.length;
      case 'speak_repeat':
        return lesState.recognizedSpeech.trim().length > 0;
      default:
        return false;
    }
  }

  function applyFeedback(ex, isCorrect, feedbackEs, hintEs) {
    const alreadyMissed = lesState.missedExIds.has(ex.id);
    if (isCorrect) {
      if (!alreadyMissed) lesState.firstTryCorrect++;
    } else {
      lesState.missedExIds.add(ex.id);
      for (const v of (ex.vocabIds || [])) lesState.missedVocabIds.add(v);
      const queuedLater = lesState.queue.slice(lesState.index + 1).some((e) => e.id === ex.id);
      if (!queuedLater) lesState.queue.push(ex);
    }
    lesState.feedback = { isCorrect, feedbackEs, hintEs };
    renderLesson();
  }

  function checkCurrentExercise() {
    const ex = lesState.queue[lesState.index];
    if (ex.type === 'listen_choose' || ex.type === 'fill_blank' || ex.type === 'short_reading') {
      const ok = lesState.selectedOpt === ex.correctIndex;
      applyFeedback(
        ex,
        ok,
        ok ? '¡Muy bien! Respuesta correcta.' : 'Casi lo tienes. Revisa la pista y vuelve a intentarlo.',
        ok ? null : ex.hintEs
      );
    } else if (ex.type === 'sentence_builder') {
      const built = lesState.selectedWordIndices.map((i) => ex.wordBank[i]).join(' ');
      const ok = normalizeText(built) === normalizeText(ex.correctSentence);
      applyFeedback(
        ex,
        ok,
        ok ? '¡Frase perfecta! Orden natural en inglés.' : 'El orden no encaja del todo. Prueba otra vez.',
        ok ? null : ex.hintEs
      );
    } else if (ex.type === 'match_pairs') {
      let okCount = 0;
      for (const pair of ex.pairs) {
        if (lesState.matchedPairs[pair.left] === pair.right) okCount++;
      }
      const ok = okCount === ex.pairs.length;
      applyFeedback(
        ex,
        ok,
        ok ? '¡Todas las parejas conectadas!' : `Has acertado ${okCount} de ${ex.pairs.length}.`,
        ok ? null : ex.hintEs
      );
    } else if (ex.type === 'speak_repeat') {
      const sim = similarity(ex.targetPhrase || ex.ttsText || '', lesState.recognizedSpeech);
      const ok = sim >= SPEAKING_THRESHOLD;
      applyFeedback(
        ex,
        ok,
        ok
          ? (sim >= 0.9 ? '¡Pronunciación excelente!' : '¡Muy bien! Se entiende claramente.')
          : 'Buen intento. Escucha la frase despacio y repítela con calma.',
        ok ? null : ex.hintEs
      );
    }
  }

  function finishLesson() {
    const score = Math.round((lesState.firstTryCorrect / Math.max(1, lesState.totalOriginal)) * 100);
    const stars = score >= 90 ? 3 : score >= 70 ? 2 : 1;
    const prev = state.lessonProgress[lesState.lesson.id];
    state.lessonProgress[lesState.lesson.id] = {
      bestScore: prev ? Math.max(prev.bestScore, score) : score,
      stars: prev ? Math.max(prev.stars, stars) : stars,
      attempts: (prev?.attempts || 0) + 1,
      completedAt: Date.now()
    };

    const now = Date.now();
    const levelId = curriculum.lessonToLevelId[lesState.lesson.id];
    for (const v of lesState.lesson.vocabulary) {
      const missed = lesState.missedVocabIds.has(v.id);
      if (missed || !state.srsCards[v.id]) {
        state.srsCards[v.id] = {
          vocabId: v.id,
          levelId,
          box: 1,
          nextReviewAt: missed ? now : now + LEITNER_DAYS[0] * 86400000,
          correctStreak: 0
        };
      }
    }

    const mins = Math.max(1, Math.round((Date.now() - lesState.startedAt) / 60000));
    recordActivity({ lessons: 1, minutes: mins });
    saveState();

    lesState.finished = true;
    lesState.finalScore = score;
    lesState.finalStars = stars;
    renderLesson();
  }

  function renderLesson() {
    if (!lesState) return navigate({ name: 'home' });

    if (lesState.finished) {
      root.innerHTML = `
        <div class="spacer"></div>
        <div class="card center-text" style="padding:28px">
          <div style="font-size:44px;letter-spacing:4px">${'⭐'.repeat(lesState.finalStars)}${'☆'.repeat(3 - lesState.finalStars)}</div>
          <h1 style="margin:12px 0 6px;font-size:24px">¡Lección completada!</h1>
          <div style="font-weight:700;margin-bottom:10px">${esc(lesState.lesson.title)} · ${lesState.finalScore}% a la primera</div>
          <p class="muted">Hemos guardado ${lesState.lesson.vocabulary.length} palabras en tu Baúl de Repaso Inteligente (SRS).</p>
        </div>
        <div class="spacer"></div>
        <button id="les-done" class="btn btn-primary">🗺️ Volver al mapa</button>
      `;
      root.querySelector('#les-done').addEventListener('click', () => navigate({ name: 'home' }));
      return;
    }

    const ex = lesState.queue[lesState.index];
    const pct = Math.round(((lesState.index + 1) / lesState.queue.length) * 100);
    const badgeLabels = {
      listen_choose: '🎧 Escucha activa',
      match_pairs: '🔀 Empareja',
      sentence_builder: '🧩 Construye la frase',
      fill_blank: '✏️ Gramática en contexto',
      short_reading: '📖 Lectura corta',
      speak_repeat: '🎙️ Pronunciación'
    };

    let bodyHtml = '';
    if (ex.type === 'listen_choose') {
      bodyHtml = `
        <div class="btn-row mb-12">
          <button id="audio-play" class="btn btn-tonal">🔊 Escuchar</button>
          <button id="audio-slow" class="btn btn-outline btn-compact">🐢 Lento</button>
        </div>
        ${renderOptionsHtml(ex)}
      `;
    } else if (ex.type === 'fill_blank') {
      bodyHtml = `
        <div class="sentence-box">
          <strong>${esc(ex.sentenceWithBlank)}</strong>
          ${ex.translationEs ? `<span>${esc(ex.translationEs)}</span>` : ''}
        </div>
        ${ex.ttsText ? `
          <div class="btn-row mb-12">
            <button id="audio-play" class="btn btn-tonal">🔊 Escuchar</button>
            <button id="audio-slow" class="btn btn-outline btn-compact">🐢 Lento</button>
          </div>
        ` : ''}
        ${renderOptionsHtml(ex)}
      `;
    } else if (ex.type === 'short_reading') {
      bodyHtml = `
        <div class="reading-box">
          <div>${esc(ex.readingText)}</div>
          <div class="btn-row mt-10">
            <button id="audio-play" class="btn btn-tonal">🔊 Escuchar texto</button>
            <button id="audio-slow" class="btn btn-outline btn-compact">🐢 Lento</button>
          </div>
        </div>
        <p style="font-weight:800;margin:0 0 12px">${esc(ex.questionEn)}</p>
        ${renderOptionsHtml(ex)}
      `;
    } else if (ex.type === 'sentence_builder') {
      bodyHtml = `
        ${ex.translationEs ? `<div class="sentence-box"><strong>“${esc(ex.translationEs)}”</strong></div>` : ''}
        <div class="tray">
          ${lesState.selectedWordIndices.length === 0
            ? '<span class="muted">Toca las palabras de abajo en orden</span>'
            : lesState.selectedWordIndices.map((idx, pos) => `
                <button class="word-chip in-tray" data-tray-pos="${pos}" ${lesState.feedback ? 'disabled' : ''}>${esc(ex.wordBank[idx])}</button>
              `).join('')
          }
        </div>
        <div class="word-bank">
          ${ex.wordBank.map((w, i) => {
            const used = lesState.selectedWordIndices.includes(i);
            return `<button class="word-chip ${used ? 'used' : ''}" data-bank-idx="${i}" ${used || lesState.feedback ? 'disabled' : ''}>${esc(w)}</button>`;
          }).join('')}
        </div>
      `;
    } else if (ex.type === 'match_pairs') {
      bodyHtml = `
        <p class="muted" style="margin-top:0">Toca una palabra en inglés (la escucharás) y luego su pareja en español.</p>
        <div class="pairs-grid">
          <div class="pair-col">
            ${ex.pairs.map((p) => {
              const matched = Boolean(lesState.matchedPairs[p.left]);
              const sel = lesState.selectedLeft === p.left;
              return `<button class="pair-item ${matched ? 'matched' : sel ? 'selected' : ''}" data-left="${esc(p.left)}" ${lesState.feedback ? 'disabled' : ''}>${esc(p.left)}</button>`;
            }).join('')}
          </div>
          <div class="pair-col">
            ${lesState.shuffledRight.map((r) => {
              const matched = Object.values(lesState.matchedPairs).includes(r);
              return `<button class="pair-item ${matched ? 'matched' : ''}" data-right="${esc(r)}" ${lesState.feedback || !lesState.selectedLeft ? 'disabled' : ''}>${esc(r)}</button>`;
            }).join('')}
          </div>
        </div>
      `;
    } else if (ex.type === 'speak_repeat') {
      const phrase = ex.targetPhrase || ex.ttsText || '';
      bodyHtml = `
        <div class="card center-text">
          <div style="font-size:20px;font-weight:800;margin-bottom:6px">${esc(phrase)}</div>
          ${ex.translationEs ? `<div class="muted mb-12">${esc(ex.translationEs)}</div>` : ''}
          <div class="btn-row">
            <button id="audio-play" class="btn btn-tonal">🔊 Escuchar</button>
            <button id="audio-slow" class="btn btn-outline btn-compact">🐢 Lento</button>
          </div>
        </div>
        ${supportsStt() ? `
          <button id="btn-mic" class="btn btn-tonal mb-12" ${lesState.feedback ? 'disabled' : ''}>
            ${lesState.isListening ? '⏹️ Escuchando... toca para parar' : '🎙️ Pulsa para pronunciar'}
          </button>
        ` : ''}
        ${lesState.recognizedSpeech ? `<div class="sentence-box"><span>Has dicho: <strong>“${esc(lesState.recognizedSpeech)}”</strong></span></div>` : ''}
        <button id="btn-offline-speak" class="btn btn-outline mb-12" ${lesState.feedback ? 'disabled' : ''}>
          🗣️ Ya la he repetido en voz alta (modo offline)
        </button>
      `;
    }

    root.innerHTML = `
      <div class="topbar">
        <button id="les-close" class="icon-btn" title="Salir">✕</button>
        <div class="progress-track" style="flex:1"><div class="progress-fill" style="width:${pct}%"></div></div>
        <strong style="font-size:13.5px">${lesState.index + 1}/${lesState.queue.length}</strong>
      </div>
      <div class="badge">${badgeLabels[ex.type] || ex.type}</div>
      <h2 class="prompt-title">${esc(ex.promptEs)}</h2>
      ${bodyHtml}
      ${lesState.feedback ? `
        <div class="feedback-banner ${lesState.feedback.isCorrect ? 'ok' : 'retry'}">
          <strong>${lesState.feedback.isCorrect ? '✅' : '💡'} ${esc(lesState.feedback.feedbackEs)}</strong>
          ${lesState.feedback.hintEs ? `<div style="margin-top:4px">Pista: ${esc(lesState.feedback.hintEs)}</div>` : ''}
        </div>
      ` : ''}
      <div class="spacer"></div>
      ${lesState.feedback === null
        ? `<button id="les-check" class="btn btn-primary" ${canCheckCurrent(ex) ? '' : 'disabled'}>Comprobar</button>`
        : `<button id="les-next" class="btn ${lesState.feedback.isCorrect ? 'btn-success' : 'btn-primary'}">${lesState.index + 1 < lesState.queue.length ? 'Continuar' : 'Terminar lección'}</button>`
      }
    `;

    root.querySelector('#les-close').addEventListener('click', () => navigate({ name: 'home' }));

    const playBtn = root.querySelector('#audio-play');
    const slowBtn = root.querySelector('#audio-slow');
    const ttsSource = ex.ttsText || ex.targetPhrase || ex.readingText || '';
    if (playBtn) playBtn.addEventListener('click', () => speak(ttsSource, false));
    if (slowBtn) slowBtn.addEventListener('click', () => speak(ttsSource, true));

    root.querySelectorAll('[data-opt]').forEach((btn) => {
      btn.addEventListener('click', () => {
        if (lesState.feedback) return;
        lesState.selectedOpt = Number(btn.dataset.opt);
        renderLesson();
      });
    });

    root.querySelectorAll('[data-bank-idx]').forEach((btn) => {
      btn.addEventListener('click', () => {
        lesState.selectedWordIndices.push(Number(btn.dataset.bankIdx));
        renderLesson();
      });
    });

    root.querySelectorAll('[data-tray-pos]').forEach((btn) => {
      btn.addEventListener('click', () => {
        lesState.selectedWordIndices.splice(Number(btn.dataset.trayPos), 1);
        renderLesson();
      });
    });

    root.querySelectorAll('[data-left]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const left = btn.dataset.left;
        speak(left, false);
        lesState.selectedLeft = left;
        renderLesson();
      });
    });

    root.querySelectorAll('[data-right]').forEach((btn) => {
      btn.addEventListener('click', () => {
        if (!lesState.selectedLeft) return;
        const right = btn.dataset.right;
        for (const k of Object.keys(lesState.matchedPairs)) {
          if (lesState.matchedPairs[k] === right) delete lesState.matchedPairs[k];
        }
        lesState.matchedPairs[lesState.selectedLeft] = right;
        lesState.selectedLeft = null;
        renderLesson();
      });
    });

    const micBtn = root.querySelector('#btn-mic');
    if (micBtn) {
      micBtn.addEventListener('click', () => {
        if (lesState.isListening) {
          stopAudio();
          lesState.isListening = false;
          renderLesson();
          return;
        }
        const SR = window.SpeechRecognition || window.webkitSpeechRecognition;
        if (!SR) return;
        const rec = new SR();
        rec.lang = state.profile?.ttsLocale || 'en-GB';
        rec.interimResults = true;
        rec.maxAlternatives = 1;
        activeRecognition = rec;
        lesState.isListening = true;
        lesState.recognizedSpeech = '';
        rec.onresult = (event) => {
          const transcript = Array.from(event.results).map((r) => r[0].transcript).join(' ');
          lesState.recognizedSpeech = transcript;
          renderLesson();
        };
        rec.onend = () => {
          lesState.isListening = false;
          activeRecognition = null;
          renderLesson();
        };
        rec.onerror = () => {
          lesState.isListening = false;
          activeRecognition = null;
          renderLesson();
        };
        rec.start();
        renderLesson();
      });
    }

    const offlineSpeakBtn = root.querySelector('#btn-offline-speak');
    if (offlineSpeakBtn) {
      offlineSpeakBtn.addEventListener('click', () => {
        applyFeedback(
          ex,
          true,
          '¡Genial! Has practicado escuchando y repitiendo en modo offline.',
          null
        );
      });
    }

    const checkBtn = root.querySelector('#les-check');
    if (checkBtn) checkBtn.addEventListener('click', checkCurrentExercise);

    const nextBtn = root.querySelector('#les-next');
    if (nextBtn) {
      nextBtn.addEventListener('click', () => {
        stopAudio();
        if (lesState.index + 1 < lesState.queue.length) {
          lesState.index++;
          prepareCurrentExercise();
          renderLesson();
        } else {
          finishLesson();
        }
      });
    }
  }

  function renderOptionsHtml(ex) {
    return ex.options.map((opt, i) => {
      let cls = '';
      if (lesState.feedback) {
        if (i === ex.correctIndex) cls = 'correct';
        else if (i === lesState.selectedOpt && !lesState.feedback.isCorrect) cls = 'wrong';
      } else if (i === lesState.selectedOpt) {
        cls = 'selected';
      }
      return `<button class="option-btn ${cls}" data-opt="${i}" ${lesState.feedback ? 'disabled' : ''}>${esc(opt)}</button>`;
    }).join('');
  }

  // 5. SRS Smart Review
  let revState = null;

  function startReview() {
    const due = getDueSrsCards();
    const cards = due.length > 0 ? due : Object.values(state.srsCards).slice(0, 8);
    revState = { cards, index: 0, revealed: false, remembered: 0 };
    navigate({ name: 'review' });
  }

  function renderReview() {
    if (!revState || revState.cards.length === 0) {
      root.innerHTML = `
        <div class="topbar">
          <button id="rev-back" class="icon-btn">←</button>
          <h1>Repaso Inteligente</h1>
          <div style="width:40px"></div>
        </div>
        <div class="spacer"></div>
        <div class="card center-text" style="padding:26px">
          <div style="font-size:48px">📦</div>
          <h2>Tu baúl aún está vacío</h2>
          <p class="muted">Completa tu primera lección para añadir palabras aquí y repasarlas en los días clave.</p>
        </div>
        <div class="spacer"></div>
        <button id="rev-home" class="btn btn-primary">Ir a las lecciones</button>
      `;
      root.querySelector('#rev-back').addEventListener('click', () => navigate({ name: 'home' }));
      root.querySelector('#rev-home').addEventListener('click', () => navigate({ name: 'home' }));
      return;
    }

    if (revState.index >= revState.cards.length) {
      root.innerHTML = `
        <div class="spacer"></div>
        <div class="card center-text" style="padding:26px">
          <div style="font-size:52px">🎉</div>
          <h2>¡Buen repaso!</h2>
          <p class="muted">Has recordado ${revState.remembered} de ${revState.cards.length} tarjetas. Las demás volverán pronto para afianzarlas.</p>
        </div>
        <div class="spacer"></div>
        <button id="rev-home" class="btn btn-primary">Volver al mapa</button>
      `;
      root.querySelector('#rev-home').addEventListener('click', () => navigate({ name: 'home' }));
      return;
    }

    const card = revState.cards[revState.index];
    const vocab = curriculum.vocabById[card.vocabId];
    const pct = Math.round(((revState.index + 1) / revState.cards.length) * 100);

    root.innerHTML = `
      <div class="topbar">
        <button id="rev-back" class="icon-btn">←</button>
        <h1>Repaso (${revState.index + 1}/${revState.cards.length})</h1>
        <div style="width:40px"></div>
      </div>
      <div class="progress-track mb-12"><div class="progress-fill" style="width:${pct}%"></div></div>
      <div style="display:flex;justify-content:space-between;font-size:13px;font-weight:700;margin-bottom:12px">
        <span>Caja Leitner ${card.box}/5</span>
        <span style="color:var(--teal)">Racha: ${card.correctStreak}</span>
      </div>
      <div class="spacer"></div>
      <div class="card center-text" style="padding:24px">
        <div style="font-size:28px;font-weight:800;margin-bottom:8px">${esc(vocab.word)}</div>
        <div class="muted" style="font-size:15.5px;margin-bottom:16px">${esc(vocab.exampleEn)}</div>
        <div class="btn-row">
          <button id="rev-play" class="btn btn-tonal">🔊 Escuchar</button>
          <button id="rev-slow" class="btn btn-outline btn-compact">🐢 Lento</button>
        </div>
        ${revState.revealed ? `
          <hr style="border:none;border-top:1px solid var(--border);margin:20px 0" />
          <div style="font-size:22px;font-weight:800;color:var(--teal)">${esc(vocab.translation)}</div>
          <div class="muted mt-10">${esc(vocab.exampleEs)}</div>
        ` : ''}
      </div>
      <div class="spacer"></div>
      ${!revState.revealed
        ? `<button id="rev-show" class="btn btn-primary">Mostrar significado</button>`
        : `
          <div class="btn-row">
            <button id="rev-no" class="btn btn-outline">↻ Repasar pronto</button>
            <button id="rev-yes" class="btn btn-success">✓ ¡La sabía!</button>
          </div>
        `
      }
    `;

    root.querySelector('#rev-back').addEventListener('click', () => navigate({ name: 'home' }));
    const speakText = `${vocab.word}. ${vocab.exampleEn}`;
    root.querySelector('#rev-play').addEventListener('click', () => speak(speakText, false));
    root.querySelector('#rev-slow').addEventListener('click', () => speak(speakText, true));

    const showBtn = root.querySelector('#rev-show');
    if (showBtn) {
      showBtn.addEventListener('click', () => {
        revState.revealed = true;
        renderReview();
      });
    }

    const answerCard = (ok) => {
      if (ok) revState.remembered++;
      const nextBox = ok ? Math.min(5, card.box + 1) : 1;
      state.srsCards[card.vocabId] = {
        ...card,
        box: nextBox,
        correctStreak: ok ? card.correctStreak + 1 : 0,
        nextReviewAt: Date.now() + LEITNER_DAYS[nextBox - 1] * 86400000
      };
      recordActivity({ reviews: 1, minutes: 1 });
      saveState();
      revState.index++;
      revState.revealed = false;
      renderReview();
    };

    const yesBtn = root.querySelector('#rev-yes');
    const noBtn = root.querySelector('#rev-no');
    if (yesBtn) yesBtn.addEventListener('click', () => answerCard(true));
    if (noBtn) noBtn.addEventListener('click', () => answerCard(false));
  }

  // 6. Parent Panel (7 × 6 = 42 gate)
  let parentUnlocked = false;
  let gateError = '';

  function renderParent() {
    if (!parentUnlocked) {
      root.innerHTML = `
        <div class="topbar">
          <button id="par-back" class="icon-btn">←</button>
          <h1>Panel Familiar</h1>
          <div style="width:40px"></div>
        </div>
        <div class="spacer"></div>
        <div class="card center-text" style="padding:24px">
          <div style="font-size:44px">🛡️</div>
          <h2 style="margin:10px 0 6px">Acceso para madres y padres</h2>
          <p class="muted">Resuelve esta multiplicación para ver el resumen y los ajustes:</p>
          <div style="font-size:28px;font-weight:800;margin:14px 0">7 × 6 = ?</div>
          <input id="gate-input" class="input center-text" type="number" inputmode="numeric" placeholder="Resultado" />
          ${gateError ? `<p style="color:var(--coral);font-size:13px;font-weight:700">${esc(gateError)}</p>` : ''}
          <button id="gate-submit" class="btn btn-primary mt-16">Entrar</button>
        </div>
        <div class="spacer"></div>
      `;
      root.querySelector('#par-back').addEventListener('click', () => navigate({ name: 'home' }));
      const check = () => {
        const val = Number(root.querySelector('#gate-input').value.trim());
        if (val === 42) {
          parentUnlocked = true;
          gateError = '';
          renderParent();
        } else {
          gateError = 'Respuesta incorrecta. Inténtalo de nuevo.';
          renderParent();
        }
      };
      root.querySelector('#gate-submit').addEventListener('click', check);
      return;
    }

    const p = state.profile;
    const lessonsDone = Object.keys(state.lessonProgress).length;
    const vocabTotal = Object.keys(state.srsCards).length;
    const mastered = Object.values(state.srsCards).filter((c) => c.box >= 3).length;
    const mins = Object.values(state.dailyActivity).reduce((s, d) => s + (d.minutes || 0), 0);

    root.innerHTML = `
      <div class="topbar">
        <button id="par-back" class="icon-btn">←</button>
        <h1>Panel Familiar</h1>
        <div style="width:40px"></div>
      </div>

      <div class="card">
        <div style="font-weight:800;font-size:17px">Resumen de ${esc(p.nickname)}</div>
        <div class="stats-grid">
          <div class="stat-cell"><strong>${lessonsDone}</strong><span>Lecciones</span></div>
          <div class="stat-cell"><strong>${vocabTotal}</strong><span>Vocabulario</span></div>
          <div class="stat-cell"><strong>${mastered}</strong><span>Dominadas</span></div>
          <div class="stat-cell"><strong>${mins}</strong><span>Minutos</span></div>
        </div>
      </div>

      <div class="card">
        <div style="font-weight:800;margin-bottom:10px">Voz en inglés (TTS nativo de iOS/Safari)</div>
        <div class="btn-row mb-12">
          <button id="loc-gb" class="btn ${p.ttsLocale === 'en-GB' ? 'btn-primary' : 'btn-outline'}">🇬🇧 Británico</button>
          <button id="loc-us" class="btn ${p.ttsLocale === 'en-US' ? 'btn-primary' : 'btn-outline'}">🇺🇸 Americano</button>
        </div>
        <label class="muted" for="rate-slider">Velocidad base: <strong>${p.ttsRate.toFixed(2)}x</strong></label>
        <input id="rate-slider" type="range" min="0.75" max="1.15" step="0.05" value="${p.ttsRate}" style="width:100%;margin:10px 0 14px" />
        <button id="test-voice" class="btn btn-tonal">🔊 Probar voz</button>
      </div>

      <div class="card">
        <div style="font-weight:800;margin-bottom:6px">🔒 Privacidad infantil (RGPD-K / COPPA)</div>
        <div class="muted" style="line-height:1.55">
          • 100% offline tras la primera carga (Service Worker + caché local).<br />
          • Todo el progreso se guarda únicamente en este dispositivo (localStorage).<br />
          • Sin cuentas obligatorias, sin anuncios, sin compras integradas ni rastreadores.
        </div>
      </div>

      <button id="par-placement" class="btn btn-outline mb-12">🎯 Repetir prueba de nivel</button>
      <button id="par-reset" class="btn btn-danger-outline">🗑️ Reiniciar progreso local</button>
    `;

    root.querySelector('#par-back').addEventListener('click', () => navigate({ name: 'home' }));
    root.querySelector('#loc-gb').addEventListener('click', () => {
      state.profile.ttsLocale = 'en-GB';
      saveState();
      renderParent();
    });
    root.querySelector('#loc-us').addEventListener('click', () => {
      state.profile.ttsLocale = 'en-US';
      saveState();
      renderParent();
    });
    root.querySelector('#rate-slider').addEventListener('input', (e) => {
      state.profile.ttsRate = Number(e.target.value);
      saveState();
      renderParent();
    });
    root.querySelector('#test-voice').addEventListener('click', () => {
      speak('Hello! Welcome to LinguaQuest.', false);
    });
    root.querySelector('#par-placement').addEventListener('click', () => startPlacement());
    root.querySelector('#par-reset').addEventListener('click', () => {
      if (window.confirm('¿Seguro que quieres borrar el progreso local en este dispositivo?')) {
        state.lessonProgress = {};
        state.srsCards = {};
        state.dailyActivity = {};
        state.profile.activeLevelId = curriculum.levels[0].id;
        state.profile.placementCompleted = false;
        saveState();
        renderParent();
      }
    });
  }

  // ---------- Boot ----------
  async function boot() {
    if ('serviceWorker' in navigator) {
      navigator.serviceWorker.register('./sw.js').catch(() => {});
    }
    try {
      await loadCurriculum();
      route = { name: state.profile ? 'home' : 'onboarding' };
      render();
    } catch (err) {
      root.innerHTML = `<div class="card"><strong>Error al cargar el contenido:</strong> ${esc(err.message)}</div>`;
    }
  }

  boot();
})();
