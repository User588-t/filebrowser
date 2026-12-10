// Prueft zwei Dinge, ohne den Server zu starten (nur Node noetig):
//  1. Spracherkennung: Welche Oberflaechensprache bekommt ein Geraet mit der Browsersprache X?
//  2. Uebersetzungen: Fehlen Texte in de/ru/ua, stimmen die Platzhalter {name} mit Englisch ueberein?
//
// Aufruf (im Ordner familien-nas):  node tests/check-i18n.mjs
import { readFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';

const i18nDir = new URL('../../frontend/src/i18n/', import.meta.url);
let failed = 0;
const fail = (msg) => { failed++; console.log('  FEHLER: ' + msg); };

// ---- 1. Spracherkennung (Originalcode aus index.ts, ohne Vue) -------------------------
const src = readFileSync(new URL('index.ts', i18nDir), 'utf8');
const start = src.indexOf('export const availableLocales');
const end = src.indexOf('// List of RTL languages');
const code = stripTypeScriptTypes(src.slice(start, end)).replace(/export /g, '');
const make = (language) => new Function('navigator', code + '; return { detectLocale, toStandardLocale, availableLocales };')({ language });

const cases = [
  // [Browsersprache des Geraets, erwartete Oberflaeche]
  ['de', 'de'], ['de-DE', 'de'], ['de-AT', 'de'], ['de-CH', 'de'],
  ['ru', 'ru'], ['ru-RU', 'ru'], ['ru-UA', 'ru'], ['ru-KZ', 'ru'],
  ['uk', 'ua'], ['uk-UA', 'ua'], ['UK-ua', 'ua'],
  ['en-US', 'en'], ['en-GB', 'en'],
  ['cs-CZ', 'cz'], ['pt-BR', 'ptBR'], ['zh-CN', 'zhCN'], ['sv-SE', 'svSE'],
  ['xx-YY', 'en'], ['', 'en'],
];
console.log('1. Spracherkennung');
for (const [lang, want] of cases) {
  const got = make(lang).detectLocale();
  console.log(`  ${got === want ? 'ok    ' : 'FEHLER'} Geraet "${lang}" -> "${got}"${got === want ? '' : ' (erwartet "' + want + '")'}`);
  if (got !== want) failed++;
}
// Rundlauf: jede vorhandene Sprache muss ueber ihren Standardcode wieder gefunden werden
const probe = make('en');
for (const key of Object.keys(probe.availableLocales)) {
  const std = probe.toStandardLocale(key);
  const got = make(std).detectLocale();
  if (got !== key) fail(`Sprache "${key}" wird mit Geraetesprache "${std}" nicht erkannt (bekommt "${got}")`);
}

// ---- 2. Uebersetzungen ----------------------------------------------------------------
const flat = (obj, prefix = '', out = {}) => {
  for (const [k, v] of Object.entries(obj)) {
    if (v && typeof v === 'object') flat(v, prefix + k + '.', out); else out[prefix + k] = String(v);
  }
  return out;
};
const load = (name) => flat(JSON.parse(readFileSync(new URL(name + '.json', i18nDir), 'utf8')));
const placeholders = (s) => [...s.matchAll(/\{[^{}]+\}/g)].map((m) => m[0]).sort();
const show = (list) => list.join(' ');

const en = load('en');
console.log('\n2. Uebersetzungen (Basis Englisch: ' + Object.keys(en).length + ' Texte)');
for (const lang of ['de', 'ru', 'ua']) {
  const tr = load(lang);
  const missing = Object.keys(en).filter((k) => !(k in tr));
  const extra = Object.keys(tr).filter((k) => !(k in en));
  const empty = Object.keys(tr).filter((k) => tr[k].trim() === '' && en[k]?.trim() !== '');
  // Echter Fehler: die Uebersetzung enthaelt einen Platzhalter, den die App nie fuellt -> "{x}" erscheint im Text.
  const bad = Object.keys(en).filter((k) => k in tr && placeholders(tr[k]).some((p) => !placeholders(en[k]).includes(p)));
  // Nur kosmetisch: die Uebersetzung laesst {suffix}/{prefix} weg (Doppelpunkt, "...") - nichts geht kaputt.
  const dropped = Object.keys(en).filter((k) => k in tr && placeholders(en[k]).some((p) => !placeholders(tr[k]).includes(p))).length;
  const same = Object.keys(en).filter((k) => k in tr && tr[k] === en[k] && /[a-z]{4,}/i.test(en[k])).length;
  console.log(`  ${lang}: ${Object.keys(tr).length} Texte, fehlend ${missing.length}, ueberzaehlig ${extra.length}, leer ${empty.length}, ` +
    `unbekannter Platzhalter ${bad.length}, weggelassener Platzhalter (kosmetisch) ${dropped}, unuebersetzt (gleich wie Englisch) ${same}`);
  if (missing.length) fail(`${lang}: fehlt z. B. ${missing.slice(0, 3).join(', ')}`);
  if (empty.length) fail(`${lang}: leer z. B. ${empty.slice(0, 3).join(', ')}`);
  for (const k of bad.slice(0, 5)) fail(`${lang}: Platzhalter bei "${k}": en=[${show(placeholders(en[k]))}] ${lang}=[${show(placeholders(tr[k]))}]`);
}

console.log(failed ? `\n${failed} Problem(e) gefunden.` : '\nAlles in Ordnung.');
process.exit(failed ? 1 : 0);
