// Spielt die drei Vorfuehrungen ab (Suche, Befehlszeile, Gespraech), sobald sie ins Bild kommen. Ohne Skript und bei reduzierter Bewegung steht alles fertig da.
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
    const sicht = new IntersectionObserver(([x]) => { if (x.isIntersecting) { sicht.disconnect(); if (!stopp) los(); } }, { threshold: .45 });
    sicht.observe(e);
  }
})();
