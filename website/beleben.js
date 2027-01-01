// Spielt die Vorfuehrungen ab (Filme, Befehlszeile, Gespraech), sobald sie ins Bild kommen, und blaettert die Karussells. Ohne Skript und bei reduzierter Bewegung steht alles fertig da.
(() => {
  const ruhig = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const texte = (e) => { const w = document.createTreeWalker(e, NodeFilter.SHOW_TEXT), l = []; while (w.nextNode()) l.push(w.currentNode); return l; };

  /** Tippt den Text in [e]. Der Rest bleibt unsichtbar stehen, damit nichts springt. */
  async function tippe(e, tempo, warte) {
    const teile = texte(e).map((n) => { const rest = document.createElement('span'); rest.style.visibility = 'hidden'; rest.textContent = n.data; n.data = ''; n.after(rest); return [n, rest]; });
    e.style.visibility = '';
    try {
      for (const [n, rest] of teile) while (rest.textContent) { n.data += rest.textContent.slice(0, 2); rest.textContent = rest.textContent.slice(2); await warte(tempo); }
    } finally {
      for (const [n, rest] of teile) { n.data += rest.textContent; rest.remove(); }
    }
  }

  const arten = {
    terminal(e) {
      const befehl = e.querySelector('b'), zeilen = [...e.querySelectorAll('span')];
      return {
        async start(warte) {
          for (const z of zeilen) z.style.visibility = 'hidden';
          await tippe(befehl, 22, warte); await warte(1400);
          for (const z of zeilen) { z.style.visibility = ''; await warte(90); }
        },
        ende() { for (const z of zeilen) z.style.visibility = ''; },
      };
    },
    gespraech(e) {
      const teile = [...e.children], unten = () => e.scrollTo({ top: e.scrollHeight });
      return {
        async start(warte) {
          for (const t of teile) t.hidden = true;
          for (const t of teile) {
            t.hidden = false; unten();
            if (t.className === 'frage') { await tippe(t, 26, warte); await warte(500); }
            else if (t.className === 'rufe') {
              const r = [...t.children]; for (const x of r) x.hidden = true;
              try { for (const x of r) { x.hidden = false; x.classList.add('laeuft'); unten(); await warte(1100); x.classList.remove('laeuft'); } } finally { for (const x of r) { x.hidden = false; x.classList.remove('laeuft'); } }
              await warte(300);
            } else await warte(3800);
          }
        },
        ende() { for (const t of teile) t.hidden = false; },
      };
    },
    film(e) {
      const v = [...e.querySelectorAll('video')]; let fertig;
      for (const x of v) { x.removeAttribute('controls'); x.addEventListener('ended', () => fertig?.()); }
      const sichtbar = () => v.find((x) => x.offsetParent) ?? v[0];
      return {
        async start() { const x = sichtbar(); x.currentTime = 0; const zu = new Promise((f) => fertig = f); await x.play(); await zu; },
        ende() { for (const x of v) x.pause(); fertig?.(); },
      };
    },
  };

  for (const e of document.querySelectorAll('[data-spiel]')) {
    const s = arten[e.dataset.spiel](e), knopf = e.parentElement.querySelector('.spiel'), [nochmal, halt] = knopf.textContent.split('|');
    let stopp = null;
    async function los() {
      let aus = false; const wecker = new Set();
      stopp = () => { aus = true; for (const w of wecker) w(); s.ende(); };
      const warte = (ms) => new Promise((gut, schlecht) => { const f = () => { clearTimeout(t); wecker.delete(f); aus ? schlecht(Error('halt')) : gut(); }, t = setTimeout(f, ms); wecker.add(f); if (aus) f(); });
      knopf.textContent = halt;
      try { await s.start(warte); } catch { /* angehalten oder vom Browser nicht erlaubt */ }
      s.ende(); stopp = null; knopf.textContent = nochmal;
    }
    knopf.textContent = nochmal; knopf.hidden = false;
    knopf.onclick = () => stopp ? stopp() : los();
    if (ruhig) continue;
    // Im Karussell laeuft immer nur die sichtbare Karte, sonst jede Vorfuehrung einmal von selbst
    const karte = e.closest('.bahn > article'); let imBild = false;
    e.an = () => { if (imBild && !stopp) los(); }; e.aus = () => stopp?.();
    const sicht = new IntersectionObserver((l) => {
      imBild = l.at(-1).isIntersecting;
      if (!imBild) { if (karte) e.aus(); } else if (!karte?.inert) { if (!karte) sicht.disconnect(); e.an(); }
    }, { threshold: .45 });
    sicht.observe(e);
  }

  // Szenen: Das Karussell bleibt stehen, und Scrollen fuehrt von Karte zu Karte. Auf sehr flachen Fenstern und bei reduzierter Bewegung schiebt man es wie ohne Skript zur Seite.
  const hoch = matchMedia('(min-height: 600px)'), szenen = () => !ruhig && hoch.matches;
  const stelle = () => document.documentElement.classList.toggle('szenen', szenen());
  stelle();

  for (const k of document.querySelectorAll('.karussell')) {
    const bahn = k.querySelector('.bahn'), karten = [...bahn.children], reiter = [...k.querySelectorAll('.reiter a')], letzte = karten.length - 1; let da = -1;
    for (const i of karten.keys()) { const r = document.createElement('i'); r.className = 'rast'; r.style.setProperty('--n', i); k.append(r); }
    const weg = () => k.offsetHeight - k.querySelector('.halt').offsetHeight;
    const zeige = (n) => szenen()
      ? scrollTo({ top: k.getBoundingClientRect().top + scrollY + weg() * n / letzte, behavior: 'smooth' })
      : bahn.scrollTo({ left: karten[n].offsetLeft - karten[0].offsetLeft, behavior: ruhig ? 'auto' : 'smooth' });
    const merke = () => {
      const n = szenen()
        ? Math.min(letzte, Math.max(0, Math.round(-k.getBoundingClientRect().top / weg() * letzte)))
        : Math.round(bahn.scrollLeft / (karten[1].offsetLeft - karten[0].offsetLeft));
      if (n === da) return;
      da = n; reiter.forEach((r, i) => i === n ? r.setAttribute('aria-current', 'true') : r.removeAttribute('aria-current'));
      karten.forEach((x, i) => { x.inert = i !== n; x.classList.toggle('vorbei', i < n); if (i !== n) x.querySelector('[data-spiel]').aus?.(); });
      if (!ruhig) karten[n].querySelector('[data-spiel]').an?.();
      const leiste = reiter[n].closest('ul'), r = reiter[n].parentElement; leiste.scrollTo({ left: r.offsetLeft - leiste.offsetLeft - (leiste.clientWidth - r.offsetWidth) / 2, behavior: 'smooth' });
    };
    reiter.forEach((r, n) => { r.onclick = (x) => { x.preventDefault(); zeige(n); }; });
    bahn.addEventListener('scroll', merke, { passive: true }); addEventListener('scroll', merke, { passive: true });
    hoch.addEventListener('change', () => { stelle(); bahn.scrollLeft = 0; da = -1; merke(); }); merke();
  }
})();
