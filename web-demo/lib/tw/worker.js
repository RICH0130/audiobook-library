/* Makes Taiwanese Mandarin speech on the device. Messages: {id, op:'load', voice} | {id, op:'say', voice, sid, parts:[text]} */
importScripts('ort.wasm.min.js', 'pinyin-pro.js', 'opencc-t2cn.js', 'front.js');
ort.env.wasm.numThreads = 1; ort.env.wasm.wasmPaths = new URL('./', self.location.href).href;
const front = makeTwFront(pinyinPro.pinyin, OpenCC.Converter({ from: 'tw', to: 'cn' }));
const CACHE = 'tw-voice-1', SR = 16000; let cur = null, cmu = null;
async function model(file, id) {
  const cache = await caches.open(CACHE).catch(() => null), hit = await cache?.match(file); if (hit) return new Uint8Array(await hit.arrayBuffer());
  const r = await fetch(file); if (!r.ok) throw Error('network');
  const total = +r.headers.get('content-length') || 58e6, rd = r.body.getReader(), out = []; let got = 0, last = 0;
  for (;;) { const { done, value } = await rd.read(); if (done) break; out.push(value); got += value.length; if (got - last > 5e5) { last = got; postMessage({ id, progress: Math.min(.99, got / total) }); } }
  const b = new Uint8Array(got); let p = 0; for (const c of out) { b.set(c, p); p += c.length; }
  if (cache) await cache.put(file, new Response(b)).catch(() => {});
  return b;
}
async function load(voice, id) {
  if (cur?.voice === voice) return cur.s;
  if (cur) { await cur.s.release(); cur = null; } // one voice in memory at a time
  const s = await ort.InferenceSession.create(await model(voice, id), { executionProviders: ['wasm'] });
  cur = { voice, s }; return s;
}
async function say({ id, voice, sid, parts }) {
  const s = await load(voice, id), chunks = [], at = []; let n = 0;
  if (!cmu && /[A-Za-z]{3}/.test(parts.join(' '))) cmu = await fetch('cmu.json').then(r => r.json()).catch(() => ({}));
  const en = w => /^[A-Z]{2,4}$/.test(w) ? null : cmu?.[w.toLowerCase()]?.split(' ');
  for (const t of parts) {
    at.push(n / SR * 1000); const o = front(t, en); if (!o.n) continue;
    const I = a => new ort.Tensor('int64', BigInt64Array.from(a, BigInt), [1, a.length]);
    const feed = { x: I(o.x), tone: I(o.tone), lang: I(o.lang), x_lengths: new ort.Tensor('int64', [BigInt(o.x.length)], [1]), noise_scale: new ort.Tensor('float32', [.667], [1]), length_scale: new ort.Tensor('float32', [1.05], [1]) };
    if (s.inputNames.includes('sid')) feed.sid = new ort.Tensor('int64', [BigInt(sid)], [1]);
    const { wav } = await s.run(feed), a = wav.data; chunks.push([n, a]); n += a.length + Math.round(SR * (t.endsWith('\n') ? .45 : .2));
  }
  n = Math.max(n, SR / 10); const b = new ArrayBuffer(44 + n * 2), v = new DataView(b), pcm = new Int16Array(b, 44), w = (o, t) => [...t].forEach((c, i) => v.setUint8(o + i, c.charCodeAt(0)));
  w(0, 'RIFF'); v.setUint32(4, 36 + n * 2, true); w(8, 'WAVEfmt '); v.setUint32(16, 16, true); v.setUint16(20, 1, true); v.setUint16(22, 1, true); v.setUint32(24, SR, true); v.setUint32(28, SR * 2, true); v.setUint16(32, 2, true); v.setUint16(34, 16, true); w(36, 'data'); v.setUint32(40, n * 2, true);
  for (const [o, a] of chunks) for (let i = 0; i < a.length; i++) pcm[o + i] = Math.max(-1, Math.min(1, a[i] * 1.6)) * 32767;
  return { audio: b, at };
}
let chain = Promise.resolve();
onmessage = ({ data }) => { chain = chain.then(async () => {
  try { if (data.op === 'load') { await load(data.voice, data.id); postMessage({ id: data.id, done: true }); } else { const r = await say(data); postMessage({ id: data.id, done: true, ...r }, [r.audio]); } }
  catch (e) { postMessage({ id: data.id, error: String(e?.message || e) }); }
}); };
