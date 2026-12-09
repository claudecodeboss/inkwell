// Inkwell — виджет для Scriptable (экран блокировки и рабочий стол).
// Параметр виджета (поле Parameter), например:  mix B1 review 30
//   раздел:     words | rules | verbs | mix
//   уровень:    A2 | B1 | B2
//   сложность:  focus | review | stretch
//   формат:     both | wordsonly | phrases
//   интервал:   15 | 30 | 60 | 120 | 240 (минут)
//   notr — не показывать перевод (самопроверка)

const DATA_URL = "https://claudecodeboss.github.io/inkwell/data/all.json";
const APP_URL = "https://claudecodeboss.github.io/inkwell/";

// ---------- Настройки из параметра ----------
function parseParams(text) {
  const s = { track: "mix", level: "B1", difficulty: "review", format: "both", interval: 30, showTranslation: true };
  const map = { words: "vocabulary", vocabulary: "vocabulary", слова: "vocabulary", rules: "grammar", grammar: "grammar",
    правила: "grammar", verbs: "verbs", глаголы: "verbs", mix: "mix", микс: "mix" };
  for (const raw of String(text || "").toLowerCase().split(/[\s,;]+/)) {
    if (!raw) continue;
    if (map[raw]) s.track = map[raw];
    else if (["a2", "b1", "b2"].includes(raw)) s.level = raw.toUpperCase();
    else if (["focus", "review", "stretch"].includes(raw)) s.difficulty = raw;
    else if (raw === "both" || raw === "phrases") s.format = raw;
    else if (raw === "wordsonly") s.format = "words";
    else if (raw === "notr") s.showTranslation = false;
    else if (/^\d+$/.test(raw)) s.interval = Math.max(15, parseInt(raw, 10));
  }
  return s;
}

// ---------- Данные (кэшируются для работы без интернета) ----------
async function loadData() {
  const fm = FileManager.local();
  const path = fm.joinPath(fm.documentsDirectory(), "inkwell-data.json");
  let raw = null;
  try {
    const req = new Request(DATA_URL);
    req.timeoutInterval = 10;
    raw = await req.loadJSON();
    if (raw && raw.vocabulary) fm.writeString(path, JSON.stringify(raw));
  } catch (e) { raw = null; }
  if (!raw && fm.fileExists(path)) raw = JSON.parse(fm.readString(path));
  if (!raw) return null;
  return {
    vocabulary: raw.vocabulary.map((x) => ({ id: x.id, kind: "vocabulary", level: x.level, headline: x.en, gloss: x.ru,
      tag: x.pos, example: x.example, note: "" })),
    grammar: raw.grammar.map((x) => ({ id: x.id, kind: "grammar", level: x.level, headline: x.title, gloss: x.formula,
      tag: x.category, example: x.example, note: x.titleRu })),
    verb: raw.verbs.map((x) => ({ id: x.id, kind: "verb", level: x.level, headline: x.base,
      gloss: x.past + " · " + x.participle, tag: "irregular", example: x.example, note: x.ru })),
  };
}

// ---------- Ротация (тот же алгоритм, что в приложении) ----------
const LEVELS = ["A2", "B1", "B2"];
const PATTERN = ["vocabulary", "grammar", "vocabulary", "verb"];
const pmod = (a, n) => (n > 0 ? ((a % n) + n) % n : 0);
const gcd = (a, b) => { a = Math.abs(a); b = Math.abs(b); while (b) [a, b] = [b, a % b]; return a; };
function stepSize(n) {
  for (const c of [7919, 104729, 15485863, 32452843]) if (gcd(c, n) === 1) return c % n === 0 ? 1 : c;
  return 1;
}
function levelsAround(level, d) {
  const i = LEVELS.indexOf(level);
  if (d === "review") return LEVELS.slice(0, i + 1);
  if (d === "stretch") return LEVELS.slice(i, i + 2);
  return [level];
}
const isPhrase = (c) => ["phrase", "phrasal verb", "idiom"].includes(c.tag) || c.headline.includes(" ");
function pool(D, kind, s) {
  const lv = levelsAround(s.level, s.difficulty);
  let res = D[kind].filter((c) => lv.includes(c.level));
  if (kind === "vocabulary" && s.format === "words") res = res.filter((c) => !isPhrase(c));
  if (kind === "vocabulary" && s.format === "phrases") res = res.filter(isPhrase);
  return res;
}
function cardAt(D, date, s) {
  const step = Math.floor(date.getTime() / 1000 / (s.interval * 60));
  const kind = s.track === "vocabulary" ? "vocabulary" : s.track === "grammar" ? "grammar"
    : s.track === "verbs" ? "verb" : PATTERN[pmod(step, 4)];
  let p = pool(D, kind, s);
  if (!p.length) p = pool(D, "vocabulary", s);
  if (!p.length) return null;
  const inner = s.track === "mix" ? Math.trunc(step / 4) : step;
  return p[pmod(inner * stepSize(p.length), p.length)];
}

// ---------- Отрисовка ----------
function secondLine(c, s) {
  if (c.kind === "vocabulary") return s.showTranslation ? c.gloss : "перевод — в приложении";
  return c.gloss;
}
function thirdLine(c, s) {
  if (c.kind === "verb") return s.showTranslation ? c.note : c.example;
  return c.example;
}

function buildWidget(c, s, family) {
  const w = new ListWidget();
  w.url = APP_URL;
  const now = new Date();
  const next = new Date((Math.floor(now.getTime() / 1000 / (s.interval * 60)) + 1) * s.interval * 60 * 1000);
  w.refreshAfterDate = next;

  if (!c) { w.addText("Inkwell: нет данных"); return w; }

  if (family === "accessoryInline") {
    const t = c.kind === "vocabulary" && s.showTranslation ? c.headline + " — " + c.gloss
      : c.kind === "vocabulary" ? c.headline : c.headline + " · " + c.gloss;
    w.addText(t);
    return w;
  }

  if (family === "accessoryCircular") {
    w.addAccessoryWidgetBackground = true;
    const lv = w.addText(c.level);
    lv.font = Font.boldMonospacedSystemFont(9);
    lv.textOpacity = 0.7;
    lv.centerAlignText();
    const h = w.addText(c.headline);
    h.font = Font.boldSystemFont(13);
    h.minimumScaleFactor = 0.5;
    h.lineLimit = 2;
    h.centerAlignText();
    return w;
  }

  const home = family === "small" || family === "medium" || family === "large";
  if (home) {
    const dark = Color.dynamic(new Color("#FBF8F1"), new Color("#1F1C17"));
    w.backgroundColor = dark;
    w.setPadding(14, 16, 14, 16);
  } else {
    w.setPadding(0, 0, 0, 0);
  }
  const ink = home ? Color.dynamic(new Color("#1E1A15"), new Color("#EEE7DA")) : Color.white();
  const accent = home ? Color.dynamic(new Color("#B4472A"), new Color("#E07B57")) : Color.white();

  const top = w.addStack();
  top.centerAlignContent();
  const h = top.addText(c.headline);
  h.font = Font.boldSystemFont(home ? 22 : 16);
  h.textColor = ink;
  h.lineLimit = 1;
  h.minimumScaleFactor = 0.6;
  top.addSpacer();
  const lv = top.addText(c.level);
  lv.font = Font.boldMonospacedSystemFont(9);
  lv.textColor = ink;
  lv.textOpacity = 0.7;

  const g = w.addText(secondLine(c, s));
  g.font = c.kind === "grammar" ? Font.semiboldMonospacedSystemFont(12) : Font.semiboldSystemFont(home ? 15 : 13);
  g.textColor = accent;
  g.lineLimit = 1;
  g.minimumScaleFactor = 0.6;

  const e = w.addText(thirdLine(c, s));
  e.font = c.kind === "verb" && s.showTranslation ? Font.regularSystemFont(12) : Font.italicSystemFont(12);
  e.textColor = ink;
  e.textOpacity = 0.75;
  e.lineLimit = home && family !== "small" ? 2 : 1;
  e.minimumScaleFactor = 0.7;

  if (home) w.addSpacer();
  return w;
}

// ---------- Запуск ----------
const settings = parseParams(args.widgetParameter);
const D = await loadData();
const card = D ? cardAt(D, new Date(), settings) : null;
const family = config.widgetFamily || "accessoryRectangular";
const widget = buildWidget(card, settings, family);

if (config.runsInWidget) {
  Script.setWidget(widget);
} else if (typeof widget.presentAccessoryRectangular === "function") {
  await widget.presentAccessoryRectangular();
} else {
  await widget.presentSmall();
}
Script.complete();
