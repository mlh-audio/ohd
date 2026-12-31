"""Aktive Filter des Dart-Kerns gegen scipy. Aufruf: python filter_scipy.py (ruft dart run pruefung/filter_werte.dart)."""
import json, subprocess, sys
import numpy as np
from scipy import signal as s

z = json.loads(subprocess.run(["dart", "run", "pruefung/filter_werte.dart"], capture_output=True, text=True, check=True).stdout)
F, w, w0, mx = np.array(z["f"]), 2 * np.pi * np.array(z["f"]), 2 * np.pi * 70, 0
for a, n, k, h in z["faelle"]:
    t = "high" if k == "hp" else "low"
    b = (s.butter(n, w0, t, analog=True) if a == "bu" else s.bessel(n, w0, t, analog=True, norm="mag") if a == "be" else s.butter(n // 2, w0, t, analog=True) if a == "lr"
         else ([1, 0, 0] if k == "hp" else [w0 * w0], [1, w0 / 1.3, w0 * w0]))
    soll = s.freqs(*b, worN=w)[1] ** (2 if a == "lr" else 1)
    mx = max(mx, np.abs(np.array(h) @ [1, 1j] - soll).max())
print(f'{len(z["faelle"])} Filter, groesste Abweichung {mx:.1e}')
sys.exit(mx > 1e-9)
