# AURUM landing page

Plain HTML, CSS and JavaScript. There is nothing to install or build.

- `index.html`: all the text
- `css/site.css`: colours and fonts are at the top
- `js/bangle.js`: the 3D bangle, drawn in code with three.js (`js/three.module.min.js`, MIT licence)
- `js/main.js`: menu, receipt slider, privacy switch, gallery and waitlist form

**Preview on your computer:** run `python -m http.server` in this folder and open http://localhost:8000. Double-clicking `index.html` shows a still picture instead of the 3D bangle.

**Put it online:** drag this folder onto app.netlify.com/drop, or connect the repository and set this as the base directory.

**Waitlist:** turn on form detection in Netlify (Forms), then deploy again. Sign-ups arrive under the form name `waitlist`, the same name as the earlier site.

**Your own domain:** replace `https://project-aurum.netlify.app/` in `index.html`, `robots.txt` and `sitemap.xml`.

Fonts: Marcellus and Hanken Grotesk (SIL Open Font Licence).
