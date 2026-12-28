// node tools/due.test.js — the quest dates (quickshell/rise/services/due.js), also run by tools/check.sh
const fs = require("fs"), assert = require("assert");
const src = fs.readFileSync(__dirname + "/../quickshell/rise/services/due.js", "utf8").replace(/^\.pragma.*$/m, "");
const D = new Function(src + "; return { parse, next, on, late, ring, label, order, step };")();
const at = (y, m, d, h = 0, i = 0) => new Date(y, m - 1, d, h, i).getTime();
const now = at(2026, 12, 28, 10); // a Monday
const p = (t, def) => D.parse(t, now, def), is = (a, b, m) => assert.deepStrictEqual(a, b, m);

is(p("buy potions"), { text: "buy potions", due: 0, timed: false, every: "", dom: 0 });
is(p("bayar listrik @besok").due, at(2026, 12, 29));
is(p("bayar listrik @besok").text, "bayar listrik");
is(p("call @18:30").due, at(2026, 12, 28, 18, 30));
is(p("call @09:00").due, at(2026, 12, 29, 9), "an hour that passed is tomorrow's");
is(p("@mon standup").due, at(2027, 1, 4), "the coming Monday, not today");
is(p("x @minggu").due, at(2027, 1, 3));
is(p("rent @1/2 @monthly").due, at(2027, 2, 1), "a day that passed is next year's");
is(p("x @31/2").text, "x @31/2", "no such day stays text");
is(p("mail @alan about a@b.com").text, "mail @alan about a@b.com");
is(p("x @25:00").text, "x @25:00");
is(p("x", { due: at(2026, 12, 30), every: "week" }), { text: "x", due: at(2026, 12, 30), timed: false, every: "week", dom: 0 });
is(p("x @tomorrow", { due: at(2026, 12, 30), every: "" }).due, at(2026, 12, 29), "the text wins over the chips");
is(p("x @weekdays @sat").due, at(2027, 1, 4), "a weekday quest never starts on a Saturday");
is(p("@besok").text, "");

const q = (due, every, o = {}) => Object.assign({ due, every, timed: false, dom: every === "month" ? new Date(due).getDate() : 0, made: 0 }, o);
is(D.next(q(at(2026, 12, 28), "day"), now), at(2026, 12, 29));
is(D.next(q(at(2026, 12, 20), "day"), now), at(2026, 12, 29), "missed days don't pile up");
is(D.next(q(at(2026, 12, 30), "day"), now), at(2026, 12, 31), "cleared early: past the one cleared");
is(D.next(q(at(2027, 1, 1), "weekdays"), now), at(2027, 1, 4));
is(D.next(q(at(2026, 12, 28, 18, 30), "week", { timed: true }), now), at(2027, 1, 4, 18, 30), "keeps its hour");
let m = q(at(2027, 1, 31), "month");
const feb = D.next(m, at(2027, 1, 31, 12)); is(feb, at(2027, 2, 28));
is(D.next({ ...m, due: feb }, at(2027, 2, 28, 12)), at(2027, 3, 31), "back on the 31st after February");
is(D.next(q(at(2026, 12, 15), "month"), now), at(2027, 1, 15));

assert(D.on(q(at(2026, 12, 28), "week"), at(2027, 1, 11, 15))); assert(!D.on(q(at(2026, 12, 28), "week"), at(2027, 1, 12)));
assert(D.on(m, at(2027, 2, 28))); assert(D.on(m, at(2027, 3, 31))); assert(!D.on(m, at(2027, 3, 28)));
assert(!D.on(q(at(2026, 12, 28), "day"), at(2026, 12, 27))); assert(!D.on(q(at(2026, 12, 28), "weekdays"), at(2027, 1, 2)));
assert(!D.on(q(0, ""), now));

assert(!D.late(q(at(2026, 12, 28), ""), now)); assert(D.late(q(at(2026, 12, 27), ""), now)); assert(D.late(q(at(2026, 12, 28, 9), "", { timed: true }), now));
assert(D.ring(q(at(2026, 12, 28), ""), now)); assert(!D.ring(q(at(2026, 12, 28), ""), at(2026, 12, 28, 7))); assert(!D.ring(q(at(2026, 12, 28, 18), "", { timed: true }), now));
is(D.label(q(at(2026, 12, 25), ""), now), "3 days late"); is(D.label(q(at(2026, 12, 29, 7, 5), "", { timed: true }), now), "tomorrow 07:05"); is(D.label(q(at(2027, 1, 20), ""), now), "20 Jan 2027");
is(D.order([q(at(2027, 1, 1), "", { id: 1 }), q(0, "", { id: 2 }), { id: 3, made: 5 }, q(at(2026, 12, 27), "", { id: 4 })], now).map(x => x.id), [4, 3, 2, 1], "old quests without the new fields sort too");
console.log("quest dates ok");
