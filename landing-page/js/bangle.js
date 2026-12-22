// The scroll-driven gold bangle in the hero. Everything is drawn in code: no 3D model files.
import * as T from './three.module.min.js';

// A real Data Matrix code: it reads AUR-0842-6190 (the sample piece used across the prototype).
const CODE = ["1010101010101010","1010111011011111","1010101100111010","1110001101111101","1010010010000110","1010111011001011","1010011111110000","1011001101011011","1100000111001100","1110010111101111","1011001010001110","1100111000100111","1100100011111110","1000001001111101","1111101000110010","1111111111111111"];

const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const ease = (v, a, b) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };

function canvas(w, h, draw) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  draw(c.getContext('2d'), w, h);
  const t = new T.CanvasTexture(c); t.anisotropy = 8; return t;
}

// Soft studio lights on a dark ruby room, reflected by the gold.
function studio(renderer) {
  const s = new T.Scene(), box = new T.BoxGeometry(1, 1, 1);
  s.add(new T.Mesh(new T.BoxGeometry(20, 20, 20), new T.MeshBasicMaterial({ color: 0x5a4428, side: T.BackSide })));
  const light = (x, y, z, w, h, d, c, k) => {
    const m = new T.Mesh(box, new T.MeshBasicMaterial({ color: new T.Color(c).multiplyScalar(k) }));
    m.position.set(x, y, z); m.scale.set(w, h, d); s.add(m);
  };
  light(0, 9, 1, 9, .2, 5, 0xfff3dc, 9);
  light(-9, 2, 3, .2, 9, 2.4, 0xffe2b0, 10);
  light(9, 1, 4, .2, 6, 4, 0xffd9a0, 6);
  light(3, 3, 9.4, 3, 6, .2, 0xffffff, 5);
  light(0, -9, 5, 12, .2, 6, 0xffb060, 1.6);
  light(0, -2.5, 9.4, 12, 1.6, .2, 0xffd9a0, 2.2);
  light(0, 2, -9.4, 9, 2, .2, 0xffcf8a, 4);
  const p = new T.PMREMGenerator(renderer), env = p.fromScene(s, .035).texture; p.dispose(); return env;
}

export function startBangle(cv, hero) {
  const calm = matchMedia('(prefers-reduced-motion: reduce)');
  const renderer = new T.WebGLRenderer({ canvas: cv, antialias: true, alpha: true, powerPreference: 'high-performance' });
  renderer.toneMapping = T.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.02;
  const scene = new T.Scene(); scene.environment = studio(renderer);
  const cam = new T.PerspectiveCamera(32, 1, .02, 40);
  const key = new T.DirectionalLight(0xfff0d8, 1.6); key.position.set(-3, 5, 4); scene.add(key);

  const tilt = new T.Group(), spin = new T.Group(); tilt.add(spin); scene.add(tilt);
  const gold = new T.MeshPhysicalMaterial({ color: 0xecc06a, metalness: 1, roughness: .17 });
  const satin = new T.MeshPhysicalMaterial({ color: 0xe8bd6c, metalness: 1, roughness: .36 });
  const lathe = (pts, mat) => { const m = new T.Mesh(new T.LatheGeometry(pts.map(p => new T.Vector2(...p)), 220), mat); spin.add(m); return m; };
  const H = .3;

  // Outer face: two rows of engraved lotus petals.
  const petals = canvas(256, 512, (g, w, h) => {
    g.fillStyle = '#fff'; g.fillRect(0, 0, w, h);
    g.strokeStyle = '#000'; g.lineCap = 'round';
    const petal = (cx, base, dir, sc) => { for (const [k, lw] of [[1, 9], [.68, 6], [.36, 5]]) {
      const a = 112 * k * sc, b = 176 * k * sc * dir; g.lineWidth = lw; g.beginPath();
      g.moveTo(cx - a, base); g.bezierCurveTo(cx - a, base + b * .62, cx - a * .3, base + b * .8, cx, base + b);
      g.bezierCurveTo(cx + a * .3, base + b * .8, cx + a, base + b * .62, cx + a, base); g.stroke(); } };
    petal(128, 14, 1, 1); petal(128, h - 14, -1, 1);
  });
  petals.wrapS = T.RepeatWrapping; petals.repeat.set(30, 1);
  const face = []; for (let i = 0; i <= 24; i++) { const y = -H + 2 * H * i / 24; face.push([1.085 + .035 * (1 - (y / H) ** 2), y]); }
  lathe(face, new T.MeshPhysicalMaterial({ color: 0xecc06a, metalness: 1, roughness: .2, bumpMap: petals, bumpScale: 4 }));
  const inner = lathe([[1, H], [1, -H]], satin); inner.material.side = T.DoubleSide;
  lathe([[1, H], [1.01, H + .02], [1.07, H + .02], [1.085, H]], gold).material.side = T.DoubleSide;
  lathe([[1.085, -H], [1.07, -H - .02], [1.01, -H - .02], [1, -H]], gold);

  // Beaded rims and the band of set rubies.
  const o = new T.Object3D();
  const ring = (geo, mat, n, r, y, sx, sy, sz, off = 0) => {
    const m = new T.InstancedMesh(geo, mat, n);
    for (let i = 0; i < n; i++) { const a = (i + off) / n * Math.PI * 2; o.position.set(Math.sin(a) * r, y, Math.cos(a) * r); o.rotation.set(0, a, 0); o.scale.set(sx, sy, sz); o.updateMatrix(); m.setMatrixAt(i, o.matrix); }
    spin.add(m);
  };
  const ball = new T.SphereGeometry(1, 14, 10);
  for (const s of [1, -1]) ring(ball, gold, 150, 1.075, s * H * .97, .023, .023, .023);
  const ruby = new T.MeshPhysicalMaterial({ color: 0xa30a1e, metalness: .1, roughness: .04, clearcoat: 1, clearcoatRoughness: .02, flatShading: true, emissive: 0x3a0008, envMapIntensity: 1.7 });
  ring(new T.IcosahedronGeometry(1, 1), ruby, 30, 1.128, 0, .052, .066, .03);
  ring(new T.TorusGeometry(1, .17, 10, 28), gold, 30, 1.121, 0, .058, .073, .06);
  for (const s of [1, -1]) ring(ball, gold, 30, 1.125, s * .062, .017, .017, .017, .5);
  ring(ball, gold, 30, 1.127, 0, .021, .021, .021, .5);

  // The laser mark on the inside of the band.
  const mark = canvas(1024, 512, (g, w, h) => {
    g.clearRect(0, 0, w, h); g.fillStyle = '#3a1606';
    const q = 20, x0 = 96, y0 = 96;
    CODE.forEach((r, y) => [...r].forEach((b, x) => { if (b === '1') g.fillRect(x0 + x * q, y0 + y * q, q + .5, q + .5); }));
    g.font = '64px Marcellus, serif'; g.fillText('AUR-0842', 480, 200); g.fillText('6190', 480, 278);
    g.font = '52px Marcellus, serif'; g.fillText('750', 480, 400);
  });
  mark.colorSpace = T.SRGBColorSpace;
  const arc = .76, patch = new T.Mesh(new T.CylinderGeometry(.996, .996, .38, 48, 1, true, Math.PI - arc / 2, arc),
    new T.MeshStandardMaterial({ map: mark, transparent: true, side: T.BackSide, roughness: .8, metalness: .2 }));
  mark.wrapS = T.RepeatWrapping; mark.repeat.x = -1; mark.offset.x = 1;
  spin.add(patch);

  // The shop's paper tag, tied on with string.
  const tagTex = canvas(512, 768, (g, w, h) => {
    g.fillStyle = '#fbf6ef'; g.beginPath(); g.moveTo(110, 0); g.lineTo(w - 110, 0); g.lineTo(w, 120); g.lineTo(w, h); g.lineTo(0, h); g.lineTo(0, 120); g.fill();
    g.globalCompositeOperation = 'destination-out'; g.beginPath(); g.arc(w / 2, 82, 26, 0, 7); g.fill(); g.globalCompositeOperation = 'source-over';
    g.strokeStyle = '#8a1a26'; g.lineWidth = 5; g.beginPath(); g.arc(w / 2, 82, 38, 0, 7); g.stroke();
    g.fillStyle = '#43080f'; g.textAlign = 'center'; g.font = '66px Marcellus, serif'; g.fillText('SR-018-0842', w / 2, 226);
    g.fillRect(56, 262, w - 112, 3);
    g.textAlign = 'left'; g.font = '46px "Hanken Grotesk", sans-serif';
    [['Purity', '18K'], ['Gross', '4.80 g'], ['Net gold', '4.20 g']].forEach(([a, b], i) => { g.textAlign = 'left'; g.fillText(a, 56, 342 + i * 72); g.textAlign = 'right'; g.fillText(b, w - 56, 342 + i * 72); });
    for (let x = 60, i = 0; x < w - 64; i++) { const bw = 3 + (i * 7 % 5) * 2.4; g.fillRect(x, 560, bw, 140); x += bw + 4 + (i * 5 % 4) * 2.6; }
  });
  tagTex.colorSpace = T.SRGBColorSpace;
  const tag = new T.Group();
  const paper = new T.Mesh(new T.PlaneGeometry(.52, .78), new T.MeshStandardMaterial({ map: tagTex, transparent: true, side: T.DoubleSide, roughness: .95, envMapIntensity: .75 }));
  paper.position.y = -.72; tag.add(paper);
  const stringMat = new T.MeshStandardMaterial({ color: 0xf3e2c4, roughness: .9 });
  const cord = pts => new T.Mesh(new T.TubeGeometry(new T.CatmullRomCurve3(pts.map(p => new T.Vector3(...p))), 40, .0065, 6), stringMat);
  tag.add(cord([[0, 0, 0], [-.03, -.2, .02], [0, -.415, .012], [.03, -.2, .02], [.012, 0, 0]]));
  scene.add(tag);
  const loop = cord([[0, -.36, 1.05], [0, -.2, 1.19], [0, .1, 1.21], [0, .35, 1.09], [0, .3, .96], [0, -.25, .96], [0, -.36, 1.05]]);
  tilt.add(loop);

  let W = 0, Hh = 0, phone = false;
  const fit = () => {
    W = cv.clientWidth; Hh = cv.clientHeight; if (!W) return; phone = W < 800;
    renderer.setPixelRatio(Math.min(devicePixelRatio, 1.75)); renderer.setSize(W, Hh, false);
    cam.aspect = W / Hh; cam.updateProjectionMatrix();
  };
  let p = 0, idle = 0, drag = 0, vel = 0, down = null, seen = true, last = 0;
  const read = () => { const r = hero.getBoundingClientRect(); p = clamp(-r.top / (r.height - innerHeight)); };
  const V = (x, y, z) => new T.Vector3(x, y, z), pos = V(), look = V(), a = V(), b = V();

  function pose(t) {
    const zoom = ease(p, .56, .86), cut = ease(p, .2, .26), fall = clamp((p - .22) / .22);
    // Where the bangle sits on screen: right on desktop, lower half on a phone.
    const half = Math.tan(cam.fov * Math.PI / 360), dist = phone ? Math.max(5.6, 2.75 / (half * cam.aspect * 1.75)) : Math.max(5.9, 3.3 / (half * cam.aspect));
    const sx = phone ? 0 : -half * dist * cam.aspect * .43, sy = phone ? half * dist * (Hh < 740 ? .34 : .2) : -.36;
    tilt.rotation.set(.42 + .1 * ease(p, .2, .6), 0, -.2 * (1 - zoom)); 
    const free = idle + drag, home = Math.round(free / (Math.PI * 2)) * Math.PI * 2;
    spin.rotation.y = free + (home - free) * ease(p, .42, .7);
    tilt.updateMatrixWorld(true);
    a.set(sx, sy, dist); b.set(sx, sy, 0);
    pos.set(phone ? -.05 : -.1, phone ? .78 : .62, phone ? 1.35 : .42); look.set(phone ? -.05 : .12, phone ? .1 : 0, -1);
    if (!phone) { pos.x -= .2 * Math.min(1, cam.aspect / 1.6); look.x -= .5 * Math.min(1, cam.aspect / 1.6) + .02; } else { look.y += .12; }
    tilt.localToWorld(pos); tilt.localToWorld(look);
    cam.position.lerpVectors(a, pos, zoom); look.lerpVectors(b, look, zoom); cam.lookAt(look);
    // Tag: sways, then drops when the string is cut.
    const knot = V(0, -.36, 1.05); tilt.localToWorld(knot);
    tag.position.copy(knot); tag.position.y -= fall * fall * 5; tag.position.x += fall * .5;
    tag.rotation.set(fall * 1.2, fall * 2.2, Math.sin(t * .0011) * .05 + fall * 1.1);
    tag.visible = fall < 1; loop.visible = cut < 1;
    renderer.toneMappingExposure = 1.02 + zoom * .12;
  }
  function frame(t) {
    if (!seen) return; const dt = Math.min(50, t - last); last = t;
    if (!down && !calm.matches) { idle += dt * .00014; }
    if (!down) { drag += vel * dt; vel *= .95; }
    pose(calm.matches ? 0 : t); renderer.render(scene, cam); requestAnimationFrame(frame);
  }
  const see = new IntersectionObserver(([e]) => { const was = seen; seen = e.isIntersecting; if (seen && !was) requestAnimationFrame(frame); });
  see.observe(hero);
  cv.addEventListener('pointerdown', e => { down = e.clientX; vel = 0; cv.classList.add('held'); try { cv.setPointerCapture(e.pointerId); } catch {} });
  cv.addEventListener('pointermove', e => { if (down === null) return; const d = (e.clientX - down) * .006; drag += d; vel = d / 16; down = e.clientX; });
  for (const n of ['pointerup', 'pointercancel']) cv.addEventListener(n, () => { down = null; cv.classList.remove('held'); });
  const size = new ResizeObserver(() => { fit(); read(); }); size.observe(cv);
  addEventListener('scroll', read, { passive: true }); fit(); read(); requestAnimationFrame(frame);
}
