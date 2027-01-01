# Website

Source of https://mlh-audio.github.io/open-horn-designer/, in English and German. Needs only Python 3:

    python3 website/bauen.py /tmp/website        # without a release
    python3 website/bauen.py /tmp/website v0.1.0 # with a download

- `texte.py`: all texts. Change both languages together.
- `stil.css`: the look, colors as in the app.
- `beleben.js`: plays the demos (films, terminal, chat) and turns the cards of the carousels. Without JavaScript or with reduced motion they are simply there, finished.
- Scenes: while scrolling, each carousel stays in place and steps through its cards, then the next topic follows (`.szenen` in `stil.css`). Turned off with reduced motion and in very low windows.
- `hintergrund.js`: the background of the whole page. Calculated SPL curves of four boxes, each in seven sizes, change shape while scrolling. With reduced motion they stand still, without JavaScript `kurven.svg` is shown at the top instead.
- `bilder/`: screenshots of the app, `-klein` is the crop for phones. `kurven.svg`: calculated curves behind the headline. One screen recording (`.mp4`) and its still (`.webp`) per card, named as in `texte.py`.
- The warnings of Mac and Windows at the first start come from `docs/images/warning-*.png`. The section only appears with a release.
- The number of drivers comes from the README files, the enclosure icons and names from the app.
- The chat shows a real run over the MCP server, all calls are in the main README under “Ask an AI”. If the engine or the drivers change, run them again and update `texte.py`, the README files and the GIFs in `docs/images`.
- The moving preview at the top of the main README files is a recording of this site (`docs/images/{en,de}/website.webp`). Record it again when the look of the site changes.

`.github/workflows/webseite.yml` publishes the site after every change on `main`. When a release is published, the site switches to the download buttons on its own. The buttons in the main README files always point to the latest release, so they only work once a release is published that is not a pre-release.
