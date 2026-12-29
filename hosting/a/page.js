// The page is one day: the scroll carries the sky from night to night, and one phone through it.
import * as T from './three.js';

const root = document.documentElement;
const $ = (s) => document.querySelector(s), $$ = (s) => [...document.querySelectorAll(s)];
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const lerp = (a, b, t) => a + (b - a) * t;
const smooth = (t) => { t = clamp(t); return t * t * t * (t * (6 * t - 15) + 10); };
const damp = (a, b, k, dt) => lerp(b, a, Math.exp(-k * dt));

// Words rise one after another.
for (const e of $$('.scene:not(.hero) h2, .scene:not(.hero) .cap>p:not(.hint)')) {
  const words = e.textContent.trim().split(/\s+/);
  e.textContent = '';
  words.forEach((w, i) => {
    const s = document.createElement('span');
    s.className = 'w'; s.textContent = w; s.style.setProperty('--i', i * .8);
    e.append(s, ' ');
  });
  e.style.setProperty('--n', words.length * .8 + 1);
}
for (const e of $$('.scene:not(.hero) .stores, #bead, .hint, .qr')) e.classList.add('fade');

const quiet = matchMedia('(prefers-reduced-motion: reduce)').matches;
let gl = null;
if (!quiet) try { gl = new T.WebGLRenderer({ canvas: $('#gl'), antialias: true, powerPreference: 'high-performance' }); } catch { /* the quiet page */ }
if (gl) start(gl); else root.classList.add('still', 'ready');

function start(R) {
  const scene = new T.Scene(), cam = new T.PerspectiveCamera(30, 1, .1, 60);
  cam.position.z = 9;
  const loader = new T.TextureLoader();
  const pic = (n, raw) => { const t = loader.load(`a/${n}.webp`); if (!raw) t.colorSpace = T.SRGBColorSpace; t.anisotropy = 8; return t; };
  const C = (h) => new T.Color(h);
  const rawColor = (h) => new T.Color().setHex(h, T.LinearSRGBColorSpace);

  // ---------------------------------------------------------------- sky
  const day = [ // top, middle, horizon, light x, light y, sun, moon, stars, clouds
    [0x060d26, 0x1a1f52, 0x55356e, .44, .82, 0, 1, 1, .25],
    [0x14245a, 0x74487c, 0xf5966b, .74, .20, 1, 0, .35, .7],
    [0x174f8c, 0x3f86b8, 0xf0cfa0, .50, .82, 1, 0, 0, 1],
    [0x052b2a, 0x0d5a4c, 0xd2ab55, .265, .50, .5, 0, .12, .5],
    [0x23407c, 0xa06a70, 0xffbd6b, .22, .40, 1, 0, 0, .9],
    [0x24164a, 0x9a3a5c, 0xff8a3c, .50, .17, 1, 0, .2, .9],
    [0x060822, 0x26184f, 0x7b3060, .20, .86, 0, 1, 1, .2],
    [0x050a22, 0x141f4d, 0x43306a, .47, .80, 0, 1, 1, .15],
  ].map(([a, b, c, ...r], i) => ({ a: rawColor(a), b: rawColor(b), c: rawColor(c), r, slim: [[.13, .55], [.86, .24], [.80, .66], [.5, .62], [.16, .52], [.5, .20], [.10, .58], [.88, .53]][i] }));
  const U = { top: { value: C(0) }, mid: { value: C(0) }, low: { value: C(0) }, orb: { value: new T.Vector2() }, f: { value: new T.Vector4() }, time: { value: 0 }, asp: { value: 1 }, p: { value: 0 } };
  const sky = new T.Mesh(new T.PlaneGeometry(2, 2), new T.ShaderMaterial({
    depthTest: false, depthWrite: false, uniforms: U,
    vertexShader: 'varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,1.,1.);}',
    fragmentShader: `precision highp float;varying vec2 v;uniform vec3 top,mid,low;uniform vec2 orb;uniform vec4 f;uniform float time,asp,p;
      float h(vec2 q){q=fract(q*vec2(123.34,456.21));q+=dot(q,q+45.32);return fract(q.x*q.y);}
      float n(vec2 q){vec2 i=floor(q),g=fract(q);g=g*g*(3.-2.*g);return mix(mix(h(i),h(i+vec2(1,0)),g.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),g.x),g.y);}
      float fbm(vec2 q){return n(q)*.55+n(q*2.1+7.)*.3+n(q*4.3+3.)*.15;}
      void main(){
        vec3 c=mix(low,mid,smoothstep(.04,.46,v.y));c=mix(c,top,smoothstep(.36,1.,v.y));
        vec2 q=vec2((v.x-.5)*asp,v.y),o=vec2((orb.x-.5)*asp,orb.y);float d=length(q-o);
        // clouds, lit from the side of the sun
        vec2 k=vec2(q.x*1.5+time*.012,q.y*4.6-p*.55);float a=smoothstep(.46,.86,fbm(k+fbm(k*.7)*.8));
        c=mix(c,mix(mid,low+.12,smoothstep(1.1,0.,d)),a*f.w*.55*smoothstep(.02,.3,v.y));
        // sun
        float ang=atan(q.y-o.y,q.x-o.x);float ray=.5+.5*n(vec2(ang*5.,time*.12))*n(vec2(ang*11.+4.,time*.08+9.));
        vec3 warm=mix(vec3(1.,.93,.74),low+.2,.25);
        c+=f.x*warm*(exp(-d*7.)*.75+exp(-d*2.3)*.34*ray);c=mix(c,vec3(1.,.97,.86),f.x*smoothstep(.062,.05,d));
        // crescent
        float m=smoothstep(.066,.0625,d)*smoothstep(.058,.062,length(q-o-vec2(-.030,.016)));
        c+=f.y*vec3(1.,.86,.6)*exp(-d*7.5)*.34;c=mix(c,vec3(1.,.93,.75),m*f.y);
        // stars, and one that falls
        for(int L=0;L<2;L++){float s=L==0?26.:52.;vec2 z=(q+vec2(0.,p*(L==0?.10:.05)))*s;vec2 i=floor(z);float r=h(i+float(L)*17.);
          vec2 g=fract(z)-.5-(vec2(h(i+3.),h(i+9.))-.5)*.7;float b=step(.80,r)*smoothstep(.10*r,0.,length(g))*(.55+.45*sin(time*(1.+r*2.)+r*60.));
          c+=vec3(1.,.95,.84)*b*f.z*smoothstep(.12,.5,v.y)*(1.-a*.7);}
        float ft=fract(time*.085);vec2 fs=vec2(mix(.5,-.6,ft*6.)*asp*.8,.95-ft*6.*.34),e=q-fs;vec2 dir=normalize(vec2(1.1*asp*.8,.34));
        float al=dot(e,dir);c+=f.z*step(ft,.166)*sin(ft*18.9)*smoothstep(.0028,0.,abs(dot(e,vec2(-dir.y,dir.x))))*smoothstep(.22,0.,al)*step(0.,al);
        c+=(h(gl_FragCoord.xy+fract(time))-.5)/160.;gl_FragColor=vec4(c,1.);}`,
  }));
  sky.frustumCulled = false; sky.renderOrder = -20;
  scene.add(sky);

  // ---------------------------------------------------------------- the city
  const paths = [
    ['M0 300V214h70v-22h54v22h60v-38h12v-46l6-16 6 16v46h12v38h70c0-44 30-66 58-78 28 12 58 34 58 78h84v-26h66v26h92v-62h10v-52l7-18 7 18v52h10v62h70c4-30 22-44 40-52 18 8 36 22 40 52h96v-34h58v34h84v-54h10v-44l6-16 6 16v44h10v54h58c0-38 26-56 50-66 24 10 50 28 50 66h70v-20h64v20h50v86z', 300],
    ['M0 360V292h150v-24h64v24h196v-20h26V126h-8v-12h8V62l11-34 11 34v52h8v12h-8v146h30v-40h44c6-66 62-104 158-140l10-34 10 34c96 36 152 74 158 140h44v40h30V126h-8v-12h8V62l11-34 11 34v52h8v12h-8v146h26v20h170v-30h72v30h218v68z', 360],
  ];
  const windows = 'M604 336v-40a13 13 0 0 1 26 0v40zM652 336v-40a13 13 0 0 1 26 0v40zM700 336v-50a20 20 0 0 1 40 0v50zM762 336v-40a13 13 0 0 1 26 0v40zM810 336v-40a13 13 0 0 1 26 0v40z';
  function paint(d, h, color) {
    const c = document.createElement('canvas'); c.width = 2048; c.height = Math.round(2048 * h / 1440);
    const x = c.getContext('2d'); x.scale(2048 / 1440, 2048 / 1440); x.fillStyle = color; x.fill(new Path2D(d));
    const t = new T.CanvasTexture(c); t.wrapS = T.RepeatWrapping; t.anisotropy = 8; return t;
  }
  const city = [[0, -9, 3.1, .42, .32], [0, -6.5, 2.0, .66, 0], [1, -4.2, 2.35, .92, 0]].map(([n, z, h, dark, shift], i) => {
    const w = h * 1440 / paths[n][1], m = new T.Mesh(new T.PlaneGeometry(w * 3, h), new T.MeshBasicMaterial({ map: paint(...paths[n], '#fff'), transparent: true, depthWrite: false }));
    m.material.map.repeat.x = 3; m.material.map.offset.x = shift; m.position.z = z; m.renderOrder = -15 + i; scene.add(m);
    return { m, z, h, dark };
  });
  const lights = new T.Mesh(new T.PlaneGeometry(2.35 * 4, 2.35), new T.MeshBasicMaterial({ map: paint(windows, 360, '#ffc060'), transparent: true, depthWrite: false }));
  lights.renderOrder = -11; city[2].m.add(lights);

  // ---------------------------------------------------------------- light for the solid things
  {
    const room = new T.Scene(), add = (c, i, s, p) => { const m = new T.Mesh(new T.BoxGeometry(...s), new T.MeshBasicMaterial({ color: C(c).multiplyScalar(i), side: T.DoubleSide })); m.position.set(...p); room.add(m); };
    add('#20264a', 1, [30, 30, 30], [0, 0, 0]);
    add('#fff1d6', 9, [6, 5, .1], [-7, 7, 5]); add('#ffd9a0', 7, [.4, 12, 3], [9, 0, 4]); add('#b9c9ff', 5, [.4, 12, 2], [-10, 0, 2]); add('#ffffff', 5, [8, .3, 3], [0, -8, 6]); add('#fff', 3, [3, 8, .1], [5, 2, 12]);
    const pm = new T.PMREMGenerator(R); scene.environment = pm.fromScene(room, .03).texture; pm.dispose();
  }
  const sunLight = new T.DirectionalLight('#fff', 1.6); sunLight.position.set(-3, 4, 6); scene.add(sunLight);

  // ---------------------------------------------------------------- the phone
  const W = 1.385, H = 3;
  function round(w, h, r) {
    const s = new T.Shape(), x = w / 2, y = h / 2;
    s.moveTo(-x + r, -y); s.lineTo(x - r, -y); s.absarc(x - r, -y + r, r, -Math.PI / 2, 0); s.lineTo(x, y - r); s.absarc(x - r, y - r, r, 0, Math.PI / 2);
    s.lineTo(-x + r, y); s.absarc(-x + r, y - r, r, Math.PI / 2, Math.PI); s.lineTo(-x, -y + r); s.absarc(-x + r, -y + r, r, Math.PI, Math.PI * 1.5); return s;
  }
  const phone = new T.Group(), rig = new T.Group(); rig.add(phone); scene.add(rig);
  const shell = new T.ExtrudeGeometry(round(W + .055, H + .055, .2), { depth: .085, bevelSize: .035, bevelThickness: .035, bevelSegments: 5, curveSegments: 20 }); shell.translate(0, 0, -.0425);
  phone.add(new T.Mesh(shell, new T.MeshStandardMaterial({ color: '#c8b48c', metalness: 1, roughness: .24 })));
  const glass = new T.MeshPhysicalMaterial({ color: '#05070f', roughness: .12, metalness: .2, clearcoat: 1 });
  const plate = (z, m, w = W + .05, h = H + .05, r = .195) => { const o = new T.Mesh(new T.ShapeGeometry(round(w, h, r), 20), m); o.position.z = z; phone.add(o); return o; };
  plate(.0785, glass);
  const back = plate(-.0785, new T.MeshPhysicalMaterial({ color: '#0b3f33', roughness: .3, metalness: .35, clearcoat: 1, clearcoatRoughness: .1 })); back.rotation.y = Math.PI;
  const mark = loader.load('a/icon.png'); mark.colorSpace = T.SRGBColorSpace;
  const seal = new T.Mesh(new T.PlaneGeometry(.52, .52), new T.MeshStandardMaterial({ map: mark, transparent: true, roughness: .35, metalness: .4 })); seal.rotation.y = Math.PI; seal.position.set(0, .1, -.081); phone.add(seal);
  for (const [x, y] of [[.44, 1.22], [.44, .92], [.16, 1.22]]) {
    const o = new T.Mesh(new T.CylinderGeometry(.115, .115, .06, 32), new T.MeshStandardMaterial({ color: '#d8c394', metalness: 1, roughness: .2 })), g = new T.Mesh(new T.CylinderGeometry(.085, .085, .064, 32), glass);
    o.rotation.x = Math.PI / 2; o.position.set(x, y, -.095); o.add(g); phone.add(o);
  }
  const names = ['home', 'prayer', 'mushaf', 'khatma', 'qibla', 'adhkar', 'ramadan', 'home'];
  const seen = {}, shots = names.map((n) => seen[n] || (seen[n] = pic(n, true)));
  const S = { a: { value: shots[0] }, b: { value: shots[1] }, k: { value: 0 }, turn: { value: 0 }, lit: { value: 0 } };
  const screenGeo = new T.ShapeGeometry(round(W, H, .17), 20);
  const screen = new T.Mesh(screenGeo, new T.ShaderMaterial({
    uniforms: S,
    vertexShader: `varying vec2 v;void main(){v=position.xy/vec2(${W},${H}.)+.5;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}`,
    fragmentShader: `varying vec2 v;uniform sampler2D a,b;uniform float k,turn,lit;
      void main(){float e=k*1.5-.25,y=v.y+.055*sin(v.x*5.+k*9.)+.02*sin(v.x*13.-k*14.);float m=smoothstep(e+.004,e-.004,y),w=exp(-abs(y-e)*13.)*step(.001,k)*step(k,.999);
        vec2 off=vec2(0.,w*.05);vec3 A=texture2D(a,clamp(v+off+vec2(0.,-k*.10),0.,1.)).rgb*(1.-.35*k),B=texture2D(b,clamp(v-off+vec2(0.,(1.-k)*.10),0.,1.)).rgb;
        vec3 c=mix(A,B,m)+vec3(1.,.74,.32)*w*w*.9;
        float s=v.x*.8+v.y*.45+turn*1.7;c+=.10*smoothstep(.16,0.,abs(fract(s*.5)-.5));
        gl_FragColor=vec4(c*lit,1.);}`,
  }));
  screen.position.z = .0795; phone.add(screen);

  // Things that rise out of the screen. Each knows where it lies in the picture.
  const shade = (() => { const c = document.createElement('canvas'); c.width = 256; c.height = 128; const x = c.getContext('2d'); x.filter = 'blur(14px)'; x.fillStyle = '#000'; x.fillRect(34, 34, 188, 60); return new T.CanvasTexture(c); })();
  function lift(name, w, h, y, to, at, late = 0) {
    const g = new T.Group(), m = new T.Mesh(new T.PlaneGeometry(w, h), new T.MeshBasicMaterial({ map: pic(name), transparent: true }));
    const s = new T.Mesh(new T.PlaneGeometry(w * 1.36, h * 2.1), new T.MeshBasicMaterial({ map: shade, transparent: true, opacity: .0, depthWrite: false })); s.position.set(0, -.07, -.06);
    g.add(s, m); phone.add(g); return { g, m, s, y, to, at, late };
  }
  const cw = 990 / 1080 * W, ch = (px) => px / 1080 * W, yy = (px) => (.5 - px / 2340) * H;
  const cards = [
    lift('k_next', cw, ch(237), yy(839), [.30, .72, .78, 1.22], 1, 0),
    lift('k_fajr', cw, ch(160), yy(1073), [-.26, .13, .52, 1.06], 1, .08),
    lift('k_dhuhr', cw, ch(161), yy(1435), [.22, -.26, .62, 1.06], 1, .14),
    lift('k_asr', cw, ch(157), yy(1613), [-.20, -.64, .74, 1.06], 1, .2),
    lift('k_maghrib', cw, ch(158), yy(1793), [.26, -1.04, .9, 1.12], 1, .26),
    lift('k_adhkar', cw, ch(728), yy(712), [.0, .62, .62, 1.16], 5, .05),
  ];

  // The compass, a disc with a gold rim.
  const dial = new T.Group(); phone.add(dial);
  const face = new T.Mesh(new T.PlaneGeometry(ch(920), ch(920)), new T.MeshBasicMaterial({ map: pic('dial'), transparent: true })); face.position.z = .034;
  const rim = new T.Mesh(new T.CylinderGeometry(ch(451), ch(444), .06, 72), new T.MeshStandardMaterial({ color: '#dcae4e', metalness: 1, roughness: .22 })); rim.rotation.x = Math.PI / 2;
  const dialShade = new T.Mesh(new T.PlaneGeometry(1.7, 1.9), new T.MeshBasicMaterial({ map: shade, transparent: true, opacity: .5, depthWrite: false })); dialShade.position.set(0, -.08, -.1);
  dial.add(dialShade, rim, face);

  // Pages of the mushaf stand around the phone, in their order.
  const pages = new T.Group(); rig.add(pages);
  const sheet = new T.PlaneGeometry(1.24, 1.99, 14, 1);
  for (let i = 0, p = sheet.attributes.position; i < p.count; i++) p.setZ(i, p.getX(i) ** 2 * .22);
  const leaves = [1, 2, 3, 4, 5, 6, 7].map((n) => { const m = new T.Mesh(sheet, new T.MeshBasicMaterial({ map: pic('p' + n), side: T.DoubleSide, transparent: true })); pages.add(m); return m; });

  // Thirty petals, one for each part, turning gold.
  const petal = new T.Shape(); petal.moveTo(0, 0); petal.bezierCurveTo(.17, .2, .15, .52, 0, .82); petal.bezierCurveTo(-.15, .52, -.17, .2, 0, 0);
  const petalGeo = new T.ExtrudeGeometry(petal, { depth: .02, bevelSize: .018, bevelThickness: .02, bevelSegments: 3, curveSegments: 12 });
  const flower = new T.InstancedMesh(petalGeo, new T.MeshStandardMaterial({ metalness: .75, roughness: .28 }), 30); flower.frustumCulled = false; phone.add(flower);
  const plain = C('#2c7a66'), gold = C('#f3c14f'), tint = C(0), bit = new T.Object3D();

  // Thirty-three beads on a cord.
  const string = new T.Group(), amber = new T.MeshPhysicalMaterial({ color: '#c4560f', roughness: .16, clearcoat: 1, metalness: .05, emissive: '#5a1c00', emissiveIntensity: .55 });
  const beads = new T.InstancedMesh(new T.SphereGeometry(.098, 28, 20), amber, 33); beads.frustumCulled = false;
  const imam = new T.Mesh(new T.CapsuleGeometry(.07, .2, 8, 20), new T.MeshStandardMaterial({ color: '#e8bd62', metalness: 1, roughness: .2 }));
  string.add(beads, imam); phone.add(string);
  const ringAt = (a, o) => o.set(Math.cos(a) * 1.16, Math.sin(a) * .34 + Math.sin(a * 2) * .04, Math.sin(a) * 1.05);

  // ---------------------------------------------------------------- lanterns
  const lampPics = ['classic', 'melon', 'star'].map((n) => [pic(n + 0), pic(n + 1)]);
  const halo = (() => { const c = document.createElement('canvas'); c.width = c.height = 128; const x = c.getContext('2d'), g = x.createRadialGradient(64, 64, 0, 64, 64, 64); g.addColorStop(0, 'rgba(255,186,80,.9)'); g.addColorStop(.3, 'rgba(255,160,50,.32)'); g.addColorStop(1, 'rgba(255,140,30,0)'); x.fillStyle = g; x.fillRect(0, 0, 128, 128); const t = new T.CanvasTexture(c); t.colorSpace = T.SRGBColorSpace; return t; })();
  const lampGeo = new T.PlaneGeometry(.61, 1); lampGeo.translate(0, -.5, 0);
  const cord = new T.PlaneGeometry(.012, 7); cord.translate(0, 3.5, 0);
  let seed = 7; const rnd = () => (seed = seed * 16807 % 2147483647) / 2147483647;
  // x from -1 to 1 across the view, y from its top, depth, size.
  const lamps = [[-.80, .10, 1.2, .95], [.82, .20, 1.0, .9], [-.42, .02, -1.2, .9], [.42, .0, -1.4, .95], [-.94, .42, -.8, .8], [.95, .50, -1, .85], [0, -.03, -2.4, .9], [-.66, .26, -2.6, .9], [.66, .3, -2.8, .9], [-.22, .14, -3.4, .8], [.24, .17, -3.4, .8], [-.98, .12, -3.4, .8], [.98, .08, -3.6, .8], [-.5, .4, -3.8, .7], [.52, .44, -3.8, .7], [.04, .26, -4, .7]]
    .map(([x, y, z, s], i) => {
      const [off, on] = lampPics[i % 3], g = new T.Group(), mk = (o) => new T.MeshBasicMaterial({ transparent: true, depthWrite: false, ...o });
      const o = new T.Mesh(lampGeo, mk({ map: off })), l = new T.Mesh(lampGeo, mk({ map: on, opacity: 0 })), h = new T.Mesh(new T.PlaneGeometry(2.5, 2.5), mk({ map: halo, opacity: 0, blending: T.AdditiveBlending })), c = new T.Mesh(cord, mk({ color: '#8a5f28' }));
      h.position.set(0, -.52, -.02); g.add(h, c, o, l); g.scale.setScalar(s); g.visible = false; scene.add(g);
      [h, c, o, l].forEach((m, j) => { m.renderOrder = (z > 0 ? 20 : -9) + z + j * .01; });
      return { g, l, h, x, y, z, s, on: false, lit: 0, when: 0, f: rnd() * 6, v: .7 + rnd() * .5 };
    });
  const lampGlow = new T.PointLight('#ffae4a', 0, 9); lampGlow.position.set(-1.4, 1.2, 2.2); scene.add(lampGlow);
  function wave(from, now) { for (const l of lamps) if (!l.on) { l.on = true; l.when = now + (from ? l.g.position.distanceTo(from.g.position) * .16 : 0); } }

  // ---------------------------------------------------------------- where the phone stands in each scene
  let tall, unit, vh = 4.823, vw;
  // x, y, size, turn, nod, lean. The first set is for a wide window, the second for a phone.
  const wide = [[-1.75, -.32, 1.1, .42, .06, -.05], [-1.7, -.02, 1.0, -.42 + 6.283, .05, .03], [-1.7, -.02, .98, .30 + 6.283, 0, 0], [-1.75, 0, .86, -.12 + 6.283, .05, 0], [-1.7, -.05, 1.0, -.38 + 6.283, .10, .04], [-1.7, -.05, 1.0, .30 + 6.283, .16, -.02], [-1.7, -.25, 1.02, -.26 + 12.566, 0, .02], [-1.9, -.1, 1.0, .5 + 12.566, .05, -.06]];
  const slim = [[0, -1.72, 1.0, .34, -.10, -.03], [0, -.74, .84, -.34 + 6.283, .03, .02], [0, -.72, .80, .22 + 6.283, 0, 0], [0, -.78, .66, -.10 + 6.283, 0, 0], [0, -.76, .84, -.26 + 6.283, .06, .03], [0, -.92, .80, .22 + 6.283, .14, 0], [0, -.95, .86, -.20 + 12.566, 0, .015], [0, -1.95, 1.0, .36 + 12.566, -.10, -.04]];

  function resize() {
    const w = innerWidth, h = Math.max(innerHeight, $('#gl').clientHeight);
    cam.aspect = w / h; cam.updateProjectionMatrix(); R.setSize(w, h, false);
    vw = vh * cam.aspect; tall = w <= 820; unit = tall ? clamp(vw / 2.22, .7, 1.25) : clamp(vw / 7.2, .72, 1.12); U.asp.value = cam.aspect;
  }
  let dpr = Math.min(devicePixelRatio || 1, 2); R.setPixelRatio(dpr); resize(); addEventListener('resize', resize);

  // ---------------------------------------------------------------- hands
  let px = 0, py = 0, mx = 0, my = 0, spin = 0, vel = 0, drag = null, moved = 0;
  addEventListener('pointermove', (e) => {
    if (e.pointerType === 'mouse') { px = e.clientX / innerWidth * 2 - 1; py = e.clientY / innerHeight * 2 - 1; }
    if (drag === e.pointerId) { const d = e.clientX - lastX; lastX = e.clientX; moved += Math.abs(d); vel = d * .55; spin += d * .009; }
  });
  let lastX = 0;
  addEventListener('pointerdown', (e) => { if (e.target.closest('a,button')) return; drag = e.pointerId; lastX = e.clientX; moved = 0; if (e.pointerType === 'mouse') root.style.userSelect = 'none'; });
  const drop = (e) => { if (drag === e.pointerId) drag = null; root.style.userSelect = ''; };
  addEventListener('pointerup', drop); addEventListener('pointercancel', drop);
  const ray = new T.Raycaster(), v2 = new T.Vector2(), v3 = new T.Vector3();
  addEventListener('click', (e) => {
    if (moved > 8 || e.target.closest('a,button') || Math.abs(p - 6) > .7) return;
    v2.set(e.clientX / innerWidth * 2 - 1, 1 - e.clientY / innerHeight * 2);
    let best = null, near = .34;
    for (const l of lamps) { v3.set(0, -.5, 0).applyMatrix4(l.g.matrixWorld).project(cam); const d = Math.hypot((v3.x - v2.x) * cam.aspect, v3.y - v2.y); if (d < near) { near = d; best = l; } }
    if (!best) return;
    if (best.on) { best.on = false; best.when = 0; } else wave(best, clock);
  });
  let count = 0, turnTo = 0, turnNow = 0;
  $('#bead').addEventListener('click', () => { count = count === 33 ? 1 : count + 1; $('#count').textContent = count; turnTo += Math.PI * 2 / 34; navigator.userActivation?.hasBeenActive && navigator.vibrate?.(count === 33 ? 60 : 12); });

  // ---------------------------------------------------------------- the scroll
  const sections = $$('.scene'), caps = sections.map((s) => s.firstElementChild), N = sections.length;
  let want = 0, p = 0;
  function read() {
    const y = scrollY; let i = 0;
    while (i < N - 1 && y >= sections[i + 1].offsetTop) i++;
    want = i + (y - sections[i].offsetTop) / sections[i].offsetHeight;
  }
  addEventListener('scroll', read, { passive: true }); addEventListener('resize', read);
  read(); p = want;
  // Every scene rests while its words are read, then moves on.
  const rest = (q) => { const i = Math.floor(q); return i + smooth((q - i - .30) / .66); };
  const near = (u, i, wideness = .62) => smooth(1 - Math.abs(u - i) / wideness);

  let greeted = false, clock = 0, last = 0, begun = 0, slow = 0, frames = 0;
  const near3 = C(0), dark = rawColor(0x080e28);
  function frame(ms) {
    requestAnimationFrame(frame);
    const dt = Math.min((ms - last) / 1000 || 0, .05); last = ms; if (!begun) return; clock += dt;
    // Too heavy for this device: draw fewer pixels, not fewer frames.
    frames++; slow += dt; if (frames === 45) { if (slow / 45 > .0215 && dpr > 1) { dpr = Math.max(1, dpr - .25); R.setPixelRatio(dpr); resize(); } frames = slow = 0; }

    p = damp(p, want, 7.5, dt); if (Math.abs(p - want) < .0002) p = want;
    const u = clamp(rest(p), 0, N - 1), i = Math.min(Math.floor(u), N - 2), k = u - i, A = day[i], B = day[i + 1];
    mx = damp(mx, px, 4, dt); my = damp(my, py, 4, dt);
    const intro = 1 - Math.pow(1 - clamp((clock - .15) / 2.3), 4), t = clock;

    // sky and city
    U.top.value.lerpColors(A.a, B.a, k); U.mid.value.lerpColors(A.b, B.b, k); U.low.value.lerpColors(A.c, B.c, k);
    const r = (n) => lerp(A.r[n], B.r[n], k);
    // Sun and moon never share the sky: one goes, then the other comes.
    const turnover = A.r[2] !== B.r[2] && A.r[3] !== B.r[3], late = (n) => !turnover ? r(n) : A.r[n] > B.r[n] ? A.r[n] * clamp(1 - k * 2.2) : B.r[n] * clamp(k * 2.2 - 1.2);
    const spot = (d) => tall ? d.slim : d.r, ok = turnover ? +(k > .5) : k;
    U.orb.value.set(lerp(spot(A)[0], spot(B)[0], ok), lerp(spot(A)[1], spot(B)[1], ok)); U.f.value.set(late(2), late(3), r(4), r(5)); U.time.value = t; U.p.value = p;
    const sink = [0, .15, 1.15, 1.7, .9, .1, 0, 0]; const down = lerp(sink[i], sink[i + 1], k);
    for (const c of city) {
      const far = vh / 9 * (9 - c.z);
      c.m.position.set(-mx * .1 * (9 + c.z) * .4 + (tall ? 0 : c.z * .0), -far / 2 + c.h / 2 - .04 - down * (1 + (9 + c.z) * .1) - (1 - intro) * (c.z + 11) * .16, c.z);
      near3.copy(U.low.value).lerp(dark, c.dark); c.m.material.color.setRGB(near3.r, near3.g, near3.b, T.SRGBColorSpace);
    }
    lights.material.opacity = clamp(r(4) * 1.1) * (.8 + .2 * Math.sin(t * 1.3));
    sunLight.color.setRGB(clamp(U.low.value.r + .35), clamp(U.low.value.g + .3), clamp(U.low.value.b + .25)); sunLight.position.x = (U.orb.value.x - .5) * 9;

    // the phone
    const K = tall ? slim : wide, a = K[i], b = K[i + 1], g = (n) => lerp(a[n], b[n], k), arc = Math.sin(k * Math.PI), sway = p - Math.round(p);
    if (drag === null) { spin += vel * dt; vel *= Math.exp(-2.6 * dt); if (Math.abs(vel) < 2.2) spin = damp(spin, Math.round(spin / 6.2832) * 6.2832, 3, dt); }
    rig.position.set(g(0) * (tall ? 1 : vw / 7.7) + mx * .06, g(1) * (tall ? unit : 1) + Math.sin(t * .9) * .035 - (1 - intro) * 2.6, 0);
    rig.scale.setScalar(g(2) * unit * (1 - arc * .07));
    phone.rotation.set(g(4) + my * .10 + Math.sin(t * .7) * .015, g(3) + mx * .22 + spin + sway * .22 + Math.sin(t * .5) * .035 - (1 - intro) * 4.4, g(5) + arc * (i % 2 ? .05 : -.05));
    S.a.value = shots[i]; S.b.value = shots[i + 1]; S.k.value = clamp((k - .18) / .64); S.turn.value = phone.rotation.y; S.lit.value = smooth((clock - .9) / .9) * (1 - .42 * Math.max(near(u, 1, .7), near(u, 4, .7), near(u, 5, .7)));

    for (const c of cards) {
      const q = smooth(near(u, c.at, .7) * (1.3) - c.late), n = tall ? .42 : 1; c.g.visible = q > .001; if (!c.g.visible) continue;
      c.g.position.set(c.to[0] * q * n, lerp(c.y, c.to[1], q) + Math.sin(t * 1.1 + c.late * 20) * .02 * q, .082 + c.to[2] * q); c.g.scale.setScalar(lerp(1, tall ? 1 + (c.to[3] - 1) * .4 : c.to[3], q));
      c.g.rotation.set(0, -q * .06, 0); c.m.material.opacity = clamp(q * 8); c.s.material.opacity = q * .5;
    }
    { // the compass turns, passes the Qibla and comes back to it
      const q = near(u, 4, .7), z = 1 - clamp(p - 3.62, 0, .55) / .55; dial.visible = q > .001;
      dial.position.set(0, lerp(yy(820), .34, q), .06 + q * .62); dial.scale.setScalar(lerp(1, tall ? 1.36 : 1.62, q)); face.material.opacity = clamp(q * 8); dialShade.material.opacity = q * .55; rim.visible = q > .06;
      dial.rotation.set(-q * .16 + my * .1, 0, z * z * 5.2 * Math.cos(z * 4.5) + Math.sin(t * 1.7) * .012 * q);
    }
    { const q = near(u, 2, .78); pages.visible = q > .001;
      if (pages.visible) leaves.forEach((m, n) => { const th = ((3 - n) * .40 + (p - 2.2) * .62) * q + mx * .05, D = 3.2; m.position.set(Math.sin(th) * D, .06 + q * (tall ? .30 : .12) + Math.sin(t * .8 + n) * .02, (Math.cos(th) - 1) * D * .72 - .34 - Math.abs(n - 3) * .01); m.rotation.y = th * .85; m.material.color.setScalar(.93); m.scale.setScalar(lerp(.6, tall ? 1.12 : 1.3, q)); m.material.opacity = clamp(q * 5 - .3) * (tall ? 1 : clamp((1.95 - m.position.x) / .7)); m.renderOrder = -Math.abs(n - 3) * .1 - .1; }); }
    { const q = near(u, 3, .8); flower.visible = q > .001;
      if (flower.visible) {
        const full = clamp((p - 2.72) / .62) * 30;
        for (let n = 0; n < 30; n++) {
          const o = smooth(q * 1.9 - (n % 2) * .25 - n / 60), an = Math.PI / 2 - n / 30 * Math.PI * 2 - t * .03 - (p - 3) * .5, f = clamp(full - n), rr = lerp(.35, n % 2 ? 1.08 : 1.02, o);
          bit.position.set(Math.cos(an) * rr, Math.sin(an) * rr, -.42 - (n % 2) * .12); bit.rotation.set(0, 0, an - Math.PI / 2); bit.rotateX(-.25 - (1 - o) * 1.1 + Math.sin(t * 1.2 + n) * .03); bit.scale.setScalar(Math.max(.0001, o * (1.12 + .12 * Math.sin(f * Math.PI)))); bit.updateMatrix();
          flower.setMatrixAt(n, bit.matrix); flower.setColorAt(n, tint.lerpColors(plain, gold, f));
        }
        flower.instanceMatrix.needsUpdate = true; flower.instanceColor.needsUpdate = true;
      } }
    { const q = near(u, 5, .72); string.visible = q > .001;
      if (string.visible) {
        turnNow = damp(turnNow, turnTo, 9, dt); const base = -turnNow - (p - 5) * 2.2 - (1 - q) * 2.6;
        for (let n = 0; n < 33; n++) { ringAt(base + (n + 1) / 34 * Math.PI * 2, bit.position); bit.position.multiplyScalar(lerp(.2, 1, q)); bit.rotation.set(0, 0, 0); bit.scale.setScalar(Math.max(.001, q)); bit.updateMatrix(); beads.setMatrixAt(n, bit.matrix); }
        beads.instanceMatrix.needsUpdate = true; ringAt(base, imam.position); imam.position.multiplyScalar(lerp(.2, 1, q)); imam.scale.setScalar(Math.max(.001, q)); string.position.y = -.62; string.rotation.z = -.16;
      } }

    // Ramadan
    const ram = near(u, 6, .85); let glow = 0;
    if (ram > .85 && !greeted) { greeted = true; lamps[0].on = true; lamps[0].when = clock + .2; }
    if (ram < .01) { greeted = false; for (const l of lamps) { l.on = false; l.lit = 0; } }
    lamps.forEach((l, n) => {
      l.g.visible = ram > .001 && !(tall && Math.abs(l.x) < .6) && !(!tall && l.y > .25 && l.x > .4 && l.x < .9); if (!l.g.visible) return;
      const f = (9 - l.z) / 9, q = smooth(ram * 1.5 - (n % 5) * .1), s = l.s * (tall ? .72 : 1);
      l.g.position.set(l.x * vw / 2 * f * (tall ? 1.0 : 1.02) + mx * l.z * -.05, vh / 2 * f - (tall && l.z > 0 ? l.y + .27 : l.y) * vh * f + (1 - q) * 5.5 + (p - 6) * (l.z + 5) * .22, l.z);
      l.g.rotation.z = Math.sin(t * l.v + l.f) * .055 + (want - p) * .5; l.g.scale.setScalar(s);
      l.lit = damp(l.lit, l.on && clock > l.when ? 1 : 0, 5, dt); l.l.material.opacity = l.lit; l.h.material.opacity = l.lit * (.8 + .12 * Math.sin(t * 7 + l.f * 9) * Math.sin(t * 3.1)); glow += l.lit;
    });
    lampGlow.intensity = glow * 1.3 * ram;

    // words
    caps.forEach((c, n) => {
      const d = p - n, inn = n ? clamp((d + (n === N - 1 ? .27 : .20)) / .24) : 1, out = n === N - 1 ? 1 : 1 - clamp((d - .46) / .16);
      c.style.setProperty('--v', inn.toFixed(3)); c.style.setProperty('--o', out.toFixed(3)); c.style.visibility = inn > 0 && out > 0 ? '' : 'hidden';
    });
    R.render(scene, cam);
  }
  requestAnimationFrame(frame);
  // Begin once the first screen can be shown.
  const go = () => { if (!begun) { begun = 1; R.compile(scene, cam); root.classList.add('ready'); } };
  const t0 = setInterval(() => { if (shots[0].image?.complete) { clearInterval(t0); Promise.race([document.fonts.ready, new Promise((r) => setTimeout(r, 1200))]).then(go); } }, 40);
  setTimeout(go, 4000);
}
