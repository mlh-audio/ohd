# Website

Source of https://mlh-audio.github.io/open-horn-designer/, in English and German. Needs only Python 3:

    python3 website/bauen.py /tmp/website        # without a release
    python3 website/bauen.py /tmp/website v0.1.0 # with a download

- `texte.py`: all texts. Change both languages together.
- `stil.css`: the look, colors as in the app.
- `entwuerfe/`, `kurven.py`, `kurven.json`: the example designs and their curves, calculated with `ohd`.
- The number of drivers comes from the README files, the enclosure icons from the app.

`.github/workflows/webseite.yml` publishes the site after every change on `main`. When a release is published, the site switches to the download on its own.
