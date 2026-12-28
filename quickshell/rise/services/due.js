.pragma library
// rise: when a quest is due. A quest carries { due (ms, 0 — whenever), timed (due has an hour; else it is that day's
// midnight), every ("" | "day" | "weekdays" | "week" | "month"), dom (day of month a monthly one keeps to) }.
// Plain functions of their arguments, tested by tools/due.test.js

var EVERY = ["", "day", "weekdays", "week", "month"];
var NAMES = { "": "once", day: "daily", weekdays: "weekdays", week: "weekly", month: "monthly" };

function midnight(t) { const d = new Date(t); d.setHours(0, 0, 0, 0); return d.getTime(); }
// calendar days, not 24 h steps: right across a clock change too
function plus(t, n) { const d = new Date(t); d.setDate(d.getDate() + n); return d.getTime(); }
function days(a, b) { return Math.round((midnight(b) - midnight(a)) / 86400000); }
function weekend(t) { const w = new Date(t).getDay(); return w === 0 || w === 6; }

var DAYS = [/^(sun(day)?|minggu|ahad)$/, /^(mon(day)?|senin)$/, /^(tue(s|sday)?|selasa)$/, /^(wed(nesday)?|rabu)$/, /^(thu(rs|rsday)?|kamis)$/, /^(fri(day)?|jumat|jum'at)$/, /^(sat(urday)?|sabtu)$/];
var WORDS = [[/^(daily|everyday|harian|tiap-?hari|setiap-?hari)$/, "day"], [/^(weekdays|hari-?kerja)$/, "weekdays"], [/^(weekly|mingguan|tiap-?minggu)$/, "week"], [/^(monthly|bulanan|tiap-?bulan)$/, "month"]];

// "pay the rent @1/2 @18:00 @monthly" → { text: "pay the rent", due, timed, every }. What it doesn't know stays in the text.
// def — what the chips say, for what the text leaves open
function parse(text, now, def) {
    let day = null, time = null, every = null;
    const today = midnight(now);
    const rest = text.replace(/(^|\s)@(\S+)/g, (all, sp, w) => {
        const l = w.toLowerCase().replace(/[,;!?]$/, "");
        let m;
        const e = WORDS.find(x => x[0].test(l)), wd = DAYS.findIndex(r => r.test(l));
        if (e) every = e[1];
        else if (/^(today|hari-?ini)$/.test(l)) day = today;
        else if (/^(tomorrow|tmr|besok)$/.test(l)) day = plus(today, 1);
        else if (l === "lusa") day = plus(today, 2);
        else if (wd >= 0) day = plus(today, (wd - new Date(now).getDay() + 7) % 7 || 7); // the coming one, never today
        else if ((m = /^\+(\d{1,3})d?$/.exec(l))) day = plus(today, +m[1]);
        else if ((m = /^(\d{1,2})[:.](\d{2})$/.exec(l)) && +m[1] < 24 && +m[2] < 60) time = [+m[1], +m[2]];
        else if ((m = /^(\d{1,2})[\/-](\d{1,2})(?:[\/-](\d{4}))?$/.exec(l))) {
            const y = new Date(now).getFullYear(), d = new Date(m[3] ? +m[3] : y, +m[2] - 1, +m[1]);
            if (d.getMonth() !== +m[2] - 1 || d.getDate() !== +m[1]) return all; // 31/2
            if (!m[3] && d.getTime() < today) d.setFullYear(y + 1);
            day = d.getTime();
        } else return all;
        return sp;
    }).replace(/\s+/g, " ").trim();
    if (every === null) every = def?.every ?? "";
    if (day === null && def?.due) day = midnight(def.due);
    if (day === null && time) { const d = new Date(today); d.setHours(time[0], time[1]); day = d.getTime() > now ? today : plus(today, 1); }
    if (day === null && every) day = today;
    if (day !== null && every === "weekdays") while (weekend(day)) day = plus(day, 1);
    let due = day ?? 0;
    if (due && time) { const d = new Date(due); d.setHours(time[0], time[1]); due = d.getTime(); }
    return { text: rest, due, timed: !!(due && time), every, dom: every === "month" ? new Date(due).getDate() : 0 };
}

// one step on: the 31st monthly falls on the 28th in February and is back on the 31st in March
function step(t, every, dom) {
    if (every === "day") return plus(t, 1);
    if (every === "week") return plus(t, 7);
    if (every === "weekdays") { do t = plus(t, 1); while (weekend(t)); return t; }
    if (every === "month") {
        const d = new Date(t), want = dom || d.getDate();
        d.setDate(1);
        d.setMonth(d.getMonth() + 1);
        d.setDate(Math.min(want, new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()));
        return d.getTime();
    }
    return 0;
}
// after clearing one: the next due day after today (missed ones aren't piled up), and after the one just cleared
function next(q, now) {
    let t = q.due;
    do t = step(t, q.every, q.dom); while (t && midnight(t) <= midnight(now));
    return t;
}

function late(q, now) { return !!q.due && (q.timed ? now > q.due : midnight(now) > q.due); }
// time to say so: at its hour, or at eight on its day
function ring(q, now) { return !!q.due && now >= (q.timed ? q.due : q.due + 8 * 3600000); }
// does it fall on this day? A repeating one also on its later days
function on(q, day) {
    if (!q.due) return false;
    const d = midnight(day);
    let t = q.due;
    if (midnight(t) === d) return true;
    if (!q.every || midnight(t) > d) return false;
    if (q.every === "day") return true;
    if (q.every === "weekdays") return !weekend(d);
    if (q.every === "week") return days(t, d) % 7 === 0;
    while (midnight(t) < d) t = step(t, q.every, q.dom);
    return midnight(t) === d;
}

var MON = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"], WEEK = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
function label(q, now) {
    if (!q.due) return "";
    const n = days(now, q.due), d = new Date(q.due);
    const day = n === 0 ? "today" : n === 1 ? "tomorrow" : n === -1 ? "yesterday" : n < 0 ? `${-n} days late` : n < 7 ? WEEK[d.getDay()] : `${d.getDate()} ${MON[d.getMonth()]}` + (d.getFullYear() !== new Date(now).getFullYear() ? ` ${d.getFullYear()}` : "");
    return day + (q.timed ? ` ${String(d.getHours()).padStart(2, "0")}:${String(d.getMinutes()).padStart(2, "0")}` : "");
}
// what to do first on top: late and today's, then those without a day (newest first), then what is still ahead
function order(list, now) {
    const end = plus(midnight(now), 1), rank = q => !q.due ? 1 : q.due < end ? 0 : 2;
    return list.slice().sort((a, b) => rank(a) - rank(b) || (a.due || 0) - (b.due || 0) || b.made - a.made);
}
