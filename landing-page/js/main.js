const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)];
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));

// Header and menu
const bar = $('#bar'), menu = $('#menu'), hero = $('.hero');
const setMenu = open => { bar.classList.toggle('open', open); menu.setAttribute('aria-expanded', open); menu.textContent = open ? 'Close' : 'Menu'; };
menu.onclick = () => setMenu(!bar.classList.contains('open'));
$('#nav').onclick = e => e.target.closest('a') && setMenu(false);
addEventListener('keydown', e => { if (e.key === 'Escape' && bar.classList.contains('open')) { setMenu(false); menu.focus(); } });

// Hero: three beats of text, tied to scroll. [fade in from, to, fade out from, to]
const beats = $$('.beat'), scrim = $('.scrim'), when = [[-1, 0, .12, .19], [.24, .31, .5, .57], [.76, .86, 2, 3]];
function scroll() {
  bar.classList.toggle('on', scrollY > hero.offsetHeight - bar.offsetHeight);
  const p = clamp(scrollY / (hero.offsetHeight - innerHeight));
  beats.forEach((b, i) => { const [a, c, d, e] = when[i], o = Math.min(clamp((p - a) / (c - a)), 1 - clamp((p - d) / (e - d))); b.style.opacity = o; b.style.visibility = o > .01 ? 'visible' : 'hidden'; });
  scrim.style.opacity = clamp((p - .66) / .16);
}
addEventListener('scroll', scroll, { passive: true }); addEventListener('resize', scroll); scroll();

// 3D bangle, with a still picture as the fallback
const cv = $('#bangle');
Promise.all([import('./bangle.js'), document.fonts.load('60px Marcellus'), document.fonts.load('46px "Hanken Grotesk"')])
  .then(([m]) => { m.startBangle(cv, hero); requestAnimationFrame(() => cv.classList.add('ready')); })
  .catch(() => { cv.style.display = 'none'; });

// Fading receipt
const age = $('#age'), yr = $('#yr');
age.oninput = () => { const y = +age.value, n = Math.round(y); $('#receipt').style.setProperty('--y', (y / 15).toFixed(3)); yr.textContent = n ? `${n} year${n > 1 ? 's' : ''} later` : 'Day one'; age.setAttribute('aria-valuetext', yr.textContent); };

// How it works: the step nearest the middle picks the screen
const steps = $$('.steps li'), shots = $$('.show img');
const pick = i => { steps.forEach((s, n) => s.classList.toggle('now', n === i)); shots.forEach((s, n) => s.classList.toggle('now', n === i)); };
const mid = new IntersectionObserver(es => es.forEach(e => e.isIntersecting && pick(steps.indexOf(e.target))), { rootMargin: '-50% 0px -50% 0px' });
steps.forEach(s => mid.observe(s)); pick(0);

// Who can see what (order follows the rows of the record)
const views = [
  [[1, 1, 1, 1, 1, 1], 'Everything, once you unlock the app with your fingerprint, face or PIN.'],
  [[1, 1, 1, 1, 0, 0], 'What any shop knows about its own sale. Opening an old record needs the branch manager. Your notes and other purchases stay hidden.'],
  [[1, 0, 0, 0, 0, 0], 'Nothing at all, until you give them a single-use code. Then they see the photos and metal details for 15 minutes.'],
  [[0, 0, 0, 0, 0, 0], 'Nothing in your vault. Our staff approve partner shops and publish gold news.']];
const who = $$('.who button'), cells = $$('#rec dd').slice(0, 6);
who.forEach((b, i) => b.onclick = () => {
  who.forEach(x => x.setAttribute('aria-pressed', x === b)); $('#why').textContent = views[i][1];
  cells.forEach((c, n) => { const hid = !views[i][0][n]; c.classList.toggle('hid', hid); c.firstElementChild.setAttribute('aria-hidden', hid); if (hid) c.setAttribute('aria-label', 'Hidden'); else c.removeAttribute('aria-label'); });
});

// Phone gallery
const reel = $('#reel'), go = d => reel.scrollBy({ left: d * (reel.firstElementChild.offsetWidth + 30), behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
$('#prev').onclick = () => go(-1); $('#next').onclick = () => go(1);
reel.onkeydown = e => { const d = { ArrowLeft: -1, ArrowRight: 1 }[e.key]; if (d) { e.preventDefault(); go(d); } };

// Waitlist (Netlify Forms)
const form = $('#form'), msg = $('#msg'), say = (t, c) => { msg.textContent = t; msg.className = c; };
$('#role').onchange = e => { $('#shopbox').hidden = e.target.selectedIndex === 0; };
form.onsubmit = async e => {
  e.preventDefault();
  const stop = (el, t) => { say(t, 'bad'); el.focus(); };
  if ($('#name').value.trim().length < 2) return stop($('#name'), 'Enter your name.');
  if (!/^\S+@\S+\.\S+$/.test($('#email').value.trim())) return stop($('#email'), 'Enter an email address like name@example.com.');
  if (!$('#ok').checked) return stop($('#ok'), 'Tick the box so we’re allowed to email you.');
  if (/claude|localhost|127\.0/.test(location.hostname) || location.protocol === 'file:') return say('This is a preview, so nothing was sent. The form works once the site is on Netlify.', 'bad');
  const btn = form.querySelector('button'); btn.disabled = true; say('Sending…', '');
  try {
    const r = await fetch('/', { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams(new FormData(form)).toString() });
    if (!r.ok) throw 0; form.reset(); $('#shopbox').hidden = true; say('You’re on the waitlist. We’ll email you when early access opens.', 'ok');
  } catch { say('That didn’t send. Try again, or email aurumteam25@gmail.com.', 'bad'); }
  btn.disabled = false;
};
