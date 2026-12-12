// RISE site: language (EN/ID), light/dark, the landing page's lists, the lightbox, copy, and the docs renderer.
(() => {
  const T = window.RISE_I18N, D = window.RISE_DATA;
  const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
  const store = {
    get(k) { try { return localStorage.getItem(k); } catch (e) { return null; } },
    set(k, v) { try { localStorage.setItem(k, v); } catch (e) {} }
  };
  const esc = s => String(s).replace(/[&<>"]/g, c => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);

  // ---- language: ?lang=, then the last choice, then the browser ----
  const q = new URLSearchParams(location.search);
  let lang = q.get("lang") || store.get("rise-lang") || ((navigator.language || "").toLowerCase().startsWith("id") ? "id" : "en");
  if (!T[lang]) lang = "en";
  const t = k => T[lang][k] ?? T.en[k] ?? k;
  const pick = v => Array.isArray(v) ? (lang === "id" && v[1] ? v[1] : v[0]) : v; // [en, id] or one text for both

  function applyLang() {
    document.documentElement.lang = lang;
    $$("[data-i18n]").forEach(el => { el.innerHTML = t(el.dataset.i18n); });
    $$("[data-i18n-title]").forEach(el => { el.title = t(el.dataset.i18nTitle); el.setAttribute("aria-label", el.title); });
    $$("[data-lang]").forEach(b => b.setAttribute("aria-pressed", String(b.dataset.lang === lang)));
    // keep the language on links between our pages
    $$('a[href^="docs.html"], a[href^="./"]').forEach(a => {
      const u = new URL(a.getAttribute("href"), location.href);
      u.searchParams.set("lang", lang);
      a.setAttribute("href", (u.pathname.split("/").pop() || "./") + u.search + u.hash);
    });
    renderLists();
    if (isDocs) loadDoc();
  }
  $$("[data-lang]").forEach(b => b.addEventListener("click", () => {
    lang = b.dataset.lang;
    store.set("rise-lang", lang);
    const u = new URL(location.href); u.searchParams.set("lang", lang); history.replaceState(null, "", u);
    applyLang();
  }));

  // ---- light / dark ----
  $("#theme")?.addEventListener("click", () => {
    const now = document.documentElement.dataset.theme
      || (matchMedia("(prefers-color-scheme: light)").matches ? "light" : "dark");
    const next = now === "light" ? "dark" : "light";
    document.documentElement.dataset.theme = next;
    store.set("rise-theme", next);
  });

  // ---- mobile menu ----
  $("#menu")?.addEventListener("click", e => {
    const open = $("#links").classList.toggle("open");
    e.currentTarget.setAttribute("aria-expanded", String(open));
  });
  $$("#links a").forEach(a => a.addEventListener("click", () => $("#links").classList.remove("open")));

  // ---- the landing page's lists ----
  const keycaps = ks => ks.map(k => `<kbd>${esc(k)}</kbd>`).join("");
  function renderLists() {
    const g = $("#gallery");
    if (!g) return;
    // two belts of screenshots running opposite ways (the top one left, the bottom one right); each track holds its set
    // twice so the loop never shows a seam. The copies are hidden from screen readers and the tab order
    const card = ([f, en, id], i, copy) =>
      `<button class="shot" data-i="${i}"${copy ? ' tabindex="-1" aria-hidden="true"' : ""}><figure><img src="screenshots/${f}.jpg" alt="${copy ? "" : esc(pick([en, id]))}" loading="lazy" width="1920" height="1080"><figcaption>${esc(pick([en, id]))}</figcaption></figure></button>`;
    const half = Math.ceil(D.shots.length / 2);
    const belt = (from, to, dir) => {
      const set = D.shots.slice(from, to).map((s, k) => [s, from + k]);
      return `<div class="belt ${dir}"><div class="track">${set.map(([s, i]) => card(s, i, false)).join("")}${set.map(([s, i]) => card(s, i, true)).join("")}</div></div>`;
    };
    g.innerHTML = belt(0, half, "left") + belt(half, D.shots.length, "right");
    $("#cards").innerHTML = D.features.map(([kj, name, text, keys]) =>
      `<div class="card rise"><span class="kj" aria-hidden="true">${kj}</span><h3>${esc(name)}</h3><p>${esc(pick(text))}</p>${keys.length ? `<div class="keys">${keycaps(keys)}</div>` : ""}</div>`).join("");
    $("#keys").innerHTML = D.keys.map(([ks, what]) => `<div><span>${esc(what)}</span><span class="keys">${keycaps(ks)}</span></div>`).join("");
    $("#wms").innerHTML = D.wms.map(([name, tag, items, live]) =>
      `<div class="panel wm rise${live ? " live" : ""}"><span class="fil"></span><div class="tag">${esc(pick(tag))}</div><h3>${esc(pick(name))}</h3><ul>${items.map(i => `<li>${esc(pick(i))}</li>`).join("")}</ul></div>`).join("");
    $("#swatches").innerHTML = D.palette.map(([n, hex]) => `<div class="sw"><i style="background:${hex}"></i><div><b>${esc(n)}</b><code>${hex}</code></div></div>`).join("");
    $("#faqs").innerHTML = D.faq.map(([qq, a]) => `<details><summary>${esc(pick(qq))}</summary><p>${pick(a)}</p></details>`).join("");
    $$(".shot").forEach(b => b.addEventListener("click", () => openLb(+b.dataset.i)));
    reveal();
  }

  // ---- sections rise into view ----
  const io = "IntersectionObserver" in window ? new IntersectionObserver(es => es.forEach(e => {
    if (e.isIntersecting) { e.target.classList.add("in"); io.unobserve(e.target); }
  }), { rootMargin: "0px 0px -8% 0px" }) : null;
  function reveal() { $$(".rise:not(.in)").forEach(el => io ? io.observe(el) : el.classList.add("in")); }

  // ---- lightbox ----
  const lb = $("#lb");
  let cur = 0, lastFocus = null;
  function showLb(i) {
    cur = (i + D.shots.length) % D.shots.length;
    const [f, en, id] = D.shots[cur];
    $("img", lb).src = `screenshots/${f}.jpg`;
    $("img", lb).alt = pick([en, id]);
    $("figcaption", lb).textContent = pick([en, id]);
  }
  function openLb(i) { lastFocus = document.activeElement; showLb(i); lb.classList.add("open"); $(".x", lb).focus(); }
  function closeLb() { lb.classList.remove("open"); lastFocus?.focus(); }
  if (lb) {
    $(".x", lb).addEventListener("click", closeLb);
    $(".prev", lb).addEventListener("click", () => showLb(cur - 1));
    $(".next", lb).addEventListener("click", () => showLb(cur + 1));
    lb.addEventListener("click", e => { if (e.target === lb) closeLb(); });
    document.addEventListener("keydown", e => {
      if (!lb.classList.contains("open")) return;
      if (e.key === "Escape") closeLb();
      else if (e.key === "ArrowLeft") showLb(cur - 1);
      else if (e.key === "ArrowRight") showLb(cur + 1);
    });
  }

  // ---- copy the install command ----
  $("#copy")?.addEventListener("click", async e => {
    const text = $("#cmd").textContent.split("\n").map(l => l.replace(/^\$ /, "")).join("\n").trim();
    try { await navigator.clipboard.writeText(text); } catch (err) {
      const r = document.createRange(); r.selectNodeContents($("#cmd")); getSelection().removeAllRanges(); getSelection().addRange(r);
    }
    e.currentTarget.textContent = t("copied");
    setTimeout(() => { e.currentTarget.textContent = t("copy"); }, 1600);
  });

  // ---- docs: the markdown in docs/ (and docs/id/), rendered in the shell's style ----
  const isDocs = !!$("#doc");
  const PAGES = { install: "INSTALL", features: "FEATURES", compositors: "COMPOSITORS" };
  const slug = s => s.toLowerCase().replace(/<[^>]+>/g, "").replace(/[^\p{L}\p{N}\s-]/gu, "").trim().replace(/\s/g, "-");
  let loadedKey = "";
  async function loadDoc() {
    const p = PAGES[new URLSearchParams(location.search).get("p")] ? new URLSearchParams(location.search).get("p") : "install";
    const key = p + lang;
    if (key === loadedKey) return;
    loadedKey = key;
    $$(".side [data-p]").forEach(a => a.toggleAttribute("aria-current", a.dataset.p === p));
    const doc = $("#doc");
    let md;
    try {
      const r = await fetch(`docs/${lang === "id" ? "id/" : ""}${PAGES[p]}.md`);
      if (!r.ok && lang === "id") throw 0;
      md = r.ok ? await r.text() : null;
    } catch (e) { md = null; }
    if (md === null && lang === "id") { try { const r = await fetch(`docs/${PAGES[p]}.md`); md = r.ok ? await r.text() : null; } catch (e) {} }
    if (md === null) { doc.innerHTML = `<span class="fil"></span><p>${esc(t("docs.fail"))}</p>`; return; }
    md = md.replace(/^\[←[^\n]*\n/m, ""); // the "back to the README" line is for GitHub
    const html = DOMPurify.sanitize(marked.parse(md), { ADD_TAGS: ["details", "summary"] });
    doc.innerHTML = `<span class="fil"></span>${html}`;
    document.title = `RISE · ${$("h1", doc)?.textContent ?? "Docs"}`;
    // GitHub callouts: > [!NOTE] / > [!TIP]
    $$("blockquote", doc).forEach(b => {
      const m = /^\s*\[!(NOTE|TIP|WARNING|IMPORTANT)\]\s*/i.exec(b.firstElementChild?.innerHTML ?? "");
      if (!m) return;
      b.firstElementChild.innerHTML = b.firstElementChild.innerHTML.slice(m[0].length);
      b.classList.add("callout", m[1].toLowerCase());
      b.insertAdjacentHTML("afterbegin", `<b class="t">${m[1].toUpperCase()}</b>`);
    });
    // links between the docs, and paths written for GitHub
    $$("a[href]", doc).forEach(a => {
      const h = a.getAttribute("href"), m = /^(?:\.\.\/)?(?:docs\/)?(INSTALL|FEATURES|COMPOSITORS)\.md(#.*)?$/.exec(h);
      if (m) a.setAttribute("href", `docs.html?p=${m[1].toLowerCase()}&lang=${lang}${m[2] ?? ""}`);
      else if (/^(\.\.\/)?README\.md/.test(h)) a.setAttribute("href", `./?lang=${lang}`);
    });
    $$("img[src]", doc).forEach(i => i.setAttribute("src", i.getAttribute("src").replace(/^(\.\.\/)+/, "").replace(/^docs\//, "")));
    // anchors and a table of contents
    const toc = $("#toc");
    $$(".toc a", toc).forEach(a => a.remove());
    const hs = $$("h2, h3", doc);
    hs.forEach(h => { h.id = h.id || slug(h.textContent); if (h.tagName === "H2") toc.insertAdjacentHTML("beforeend", `<a href="#${h.id}">${esc(h.textContent)}</a>`); });
    toc.hidden = !$$("a", toc).length;
    if (location.hash) document.getElementById(decodeURIComponent(location.hash.slice(1)))?.scrollIntoView();
  }
  $$(".side [data-p]").forEach(a => a.addEventListener("click", e => {
    e.preventDefault();
    const u = new URL(location.href); u.searchParams.set("p", a.dataset.p); u.searchParams.set("lang", lang); u.hash = "";
    history.pushState(null, "", u);
    loadDoc();
    scrollTo(0, 0);
  }));
  addEventListener("popstate", () => isDocs && loadDoc());

  applyLang();
})();
