// Inkwell core: данные, настройки и ротация карточек.
// Тот же алгоритм, что в iOS-версии: карточка зависит только от времени и настроек,
// поэтому приложение и виджет показывают одно и то же.
(function (global) {
  const LEVELS = ["A2", "B1", "B2"];
  const PATTERN = ["vocabulary", "grammar", "vocabulary", "verb"];
  const PHRASE_TAGS = ["phrase", "phrasal verb", "idiom"];

  const DEFAULTS = {
    track: "mix",        // vocabulary | grammar | verbs | mix
    level: "B1",
    difficulty: "review",// focus | review | stretch
    format: "both",      // both | words | phrases
    interval: 30,        // минут
    showTranslation: true,
    hideLearned: true,
    offset: 0,
  };

  const LABELS = {
    track: {
      vocabulary: ["Слова", "Слова и выражения с переводом"],
      grammar: ["Правила", "Времена и правила с примерами"],
      verbs: ["Глаголы", "Три формы неправильных глаголов"],
      mix: ["Микс", "Всё по очереди"],
    },
    difficulty: {
      focus: ["Ровно мой уровень", "Только материал выбранного уровня"],
      review: ["С повторением", "Добавляет всё, что ниже, — для закрепления"],
      stretch: ["С вызовом", "Добавляет следующий уровень — чтобы расти"],
    },
    level: { A2: "Базовый уровень", B1: "Средний уровень", B2: "Выше среднего" },
    kind: { vocabulary: "Слово", grammar: "Правило", verb: "Глагол" },
    kindPlural: { vocabulary: "Слова", grammar: "Правила", verb: "Глаголы" },
    format: { both: "Всё", words: "Слова", phrases: "Фразы" },
  };

  let DATA = null;

  // Данные лежат в data.js (обычный <script>), поэтому всё готово сразу при загрузке страницы —
  // это важно для виджета: Widget Web делает снимок страницы, не дожидаясь сетевых запросов.
  function loadSync() {
    if (DATA) return DATA;
    const R = global.INKWELL_RAW;
    return build(R.vocabulary, R.grammar, R.verbs);
  }

  async function load() {
    if (DATA) return DATA;
    if (global.INKWELL_RAW) return loadSync();
    const get = (n) => fetch("data/" + n + ".json").then((r) => r.json());
    const [v, g, i] = await Promise.all([get("vocabulary"), get("grammar"), get("irregular_verbs")]);
    return build(v, g, i);
  }

  function build(v, g, i) {
    DATA = {
      vocabulary: v.map((x) => ({
        id: x.id, kind: "vocabulary", level: x.level, headline: x.en, gloss: x.ru,
        tag: x.pos, example: x.example, exampleRu: x.exampleRu, note: "", hint: "",
      })),
      grammar: g.map((x) => ({
        id: x.id, kind: "grammar", level: x.level, headline: x.title, gloss: x.formula,
        tag: x.category === "tense" ? "время" : "грамматика", example: x.example,
        exampleRu: x.exampleRu, note: x.titleRu + " — " + x.use, hint: x.tip,
      })),
      verb: i.map((x) => ({
        id: x.id, kind: "verb", level: x.level, headline: x.base, gloss: x.past + " · " + x.participle,
        past: x.past, participle: x.participle, tag: "irregular", example: x.example,
        exampleRu: x.exampleRu, note: x.ru, hint: "",
      })),
    };
    DATA.byId = {};
    for (const k of ["vocabulary", "grammar", "verb"]) for (const c of DATA[k]) DATA.byId[c.id] = c;
    return DATA;
  }

  function levelsAround(level, difficulty) {
    const i = LEVELS.indexOf(level);
    if (difficulty === "review") return LEVELS.slice(0, i + 1);
    if (difficulty === "stretch") return LEVELS.slice(i, i + 2);
    return [level];
  }

  function isPhrase(c) {
    return PHRASE_TAGS.includes(c.tag) || c.headline.includes(" ");
  }

  function pool(kind, s, learned) {
    const lv = levelsAround(s.level, s.difficulty);
    let res = DATA[kind].filter((c) => lv.includes(c.level));
    if (kind === "vocabulary") {
      if (s.format === "words") res = res.filter((c) => !isPhrase(c));
      if (s.format === "phrases") res = res.filter(isPhrase);
    }
    if (s.hideLearned && learned && learned.size) {
      const fresh = res.filter((c) => !learned.has(c.id));
      if (fresh.length) res = fresh;
    }
    return res;
  }

  const pmod = (a, n) => (n > 0 ? ((a % n) + n) % n : 0);
  const gcd = (a, b) => { a = Math.abs(a); b = Math.abs(b); while (b) [a, b] = [b, a % b]; return a; };
  function stepSize(n) {
    for (const c of [7919, 104729, 15485863, 32452843]) if (gcd(c, n) === 1) return c % n === 0 ? 1 : c;
    return 1;
  }

  function kindFor(step, track) {
    if (track === "vocabulary") return "vocabulary";
    if (track === "grammar") return "grammar";
    if (track === "verbs") return "verb";
    return PATTERN[pmod(step, PATTERN.length)];
  }

  const slot = (date, mins) => Math.floor(date.getTime() / 1000 / (Math.max(mins, 1) * 60));
  const slotStart = (sl, mins) => new Date(sl * Math.max(mins, 1) * 60 * 1000);

  function cardAtStep(step, s, learned) {
    const kind = kindFor(step, s.track);
    let p = pool(kind, s, learned);
    if (!p.length) {
      for (const k of ["vocabulary", "grammar", "verb"]) { p = pool(k, s, learned); if (p.length) break; }
    }
    if (!p.length) return null;
    const inner = s.track === "mix" ? Math.trunc(step / 4) : step;
    return p[pmod(inner * stepSize(p.length), p.length)];
  }

  function cardAt(date, s, learned) {
    return cardAtStep(slot(date, s.interval) + (s.offset || 0), s, learned);
  }

  global.Inkwell = { LEVELS, DEFAULTS, LABELS, load, loadSync, pool, cardAt, cardAtStep, slot, slotStart, levelsAround };
})(window);
