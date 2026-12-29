/* Traditional Chinese text -> PrimeTTS phone/tone/lang ids (Taiwan readings). Needs pinyinPro and OpenCC globals or args. */
(function (root, make) { if (typeof module === 'object') module.exports = make; else root.makeTwFront = make; })(this, function (pinyin, t2s) {
  const SYM = ['_blank','_pad','UNK','SP', ...Array.from({ length: 37 }, (_, i) => String.fromCharCode(0x3105 + i)),
    ...'AA AE AH AO AW AY B CH D DH EH ER EY F G HH IH IY JH K L M N NG OW OY P R S SH T TH UH UW V W Y Z ZH'.split(' '), ',', '.', '?', '!', '…', '-', "'", 'ㄭ'];
  const ID = Object.fromEntries(SYM.map((s, i) => [s, i]));
  const INI = { b:'ㄅ',p:'ㄆ',m:'ㄇ',f:'ㄈ',d:'ㄉ',t:'ㄊ',n:'ㄋ',l:'ㄌ',g:'ㄍ',k:'ㄎ',h:'ㄏ',j:'ㄐ',q:'ㄑ',x:'ㄒ',zh:'ㄓ',ch:'ㄔ',sh:'ㄕ',r:'ㄖ',z:'ㄗ',c:'ㄘ',s:'ㄙ' };
  const FIN = { a:'ㄚ',o:'ㄛ',e:'ㄜ',ai:'ㄞ',ei:'ㄟ',ao:'ㄠ',ou:'ㄡ',an:'ㄢ',en:'ㄣ',ang:'ㄤ',eng:'ㄥ',er:'ㄦ',ong:'ㄨㄥ',
    i:'ㄧ',ia:'ㄧㄚ',ie:'ㄧㄝ',iao:'ㄧㄠ',iu:'ㄧㄡ',ian:'ㄧㄢ',in:'ㄧㄣ',iang:'ㄧㄤ',ing:'ㄧㄥ',iong:'ㄩㄥ',io:'ㄧㄛ',
    u:'ㄨ',ua:'ㄨㄚ',uo:'ㄨㄛ',uai:'ㄨㄞ',ui:'ㄨㄟ',uan:'ㄨㄢ',un:'ㄨㄣ',uang:'ㄨㄤ','ü':'ㄩ','üe':'ㄩㄝ','üan':'ㄩㄢ','ün':'ㄩㄣ' };
  const ZERO = { yi:'ㄧ',ya:'ㄧㄚ',ye:'ㄧㄝ',yao:'ㄧㄠ',you:'ㄧㄡ',yan:'ㄧㄢ',yin:'ㄧㄣ',yang:'ㄧㄤ',ying:'ㄧㄥ',yong:'ㄩㄥ',yo:'ㄧㄛ',yu:'ㄩ',yue:'ㄩㄝ',yai:'ㄧㄞ',yuan:'ㄩㄢ',yun:'ㄩㄣ',
    wu:'ㄨ',wa:'ㄨㄚ',wo:'ㄨㄛ',wai:'ㄨㄞ',wei:'ㄨㄟ',wan:'ㄨㄢ',wen:'ㄨㄣ',wang:'ㄨㄤ',weng:'ㄨㄥ' };
  function zhuyin(py) {
    const m = /^([a-zü]+)([0-5])$/.exec(py); if (!m) return null; const s = m[1], tone = +m[2] || 5;
    if (ZERO[s]) return [ZERO[s], tone]; if (FIN[s] && /^[aoe]/.test(s)) return [FIN[s], tone];
    const i = /^(zh|ch|sh|[bpmfdtnlgkhjqxrzcs])/.exec(s)?.[0]; if (!i) return null; let f = s.slice(i.length);
    if (/^(zh|ch|sh|r|z|c|s)$/.test(i) && f === 'i') return [INI[i] + 'ㄭ', tone];
    if ('jqx'.includes(i)) f = f.replace(/^u/, 'ü'); if (f === 'ue') f = 'üe';
    return FIN[f] ? [INI[i] + FIN[f], tone] : null;
  }
  /* Taiwan readings that differ from the mainland dictionary: single characters, then words. */
  const CH = { 期:'qi2',企:'qi4',微:'wei2',危:'wei2',薇:'wei2',識:'shi4',質:'zhi2',擊:'ji2',息:'xi2',惜:'xi2',昔:'xi2',夕:'xi4',析:'xi1',液:'yi4',亞:'ya4',突:'tu2',究:'jiu4',
    績:'ji1',跡:'ji1',職:'zhi2',播:'bo4',綜:'zong4',築:'zhu2',跌:'die2',髮:'fa3',俄:'e4',緝:'qi4',淑:'shu2',叔:'shu2',諷:'feng4',偽:'wei4',帆:'fan2',菌:'jun4',癌:'ai2',召:'zhao4',誼:'yi2',
    頸:'jing3',傍:'bang4',暫:'zhan4',熟:'shou2',攜:'xi1',閩:'min3',崖:'yai2',垃:'le4',圾:'se4',署:'shu4',檔:'dang3',囊:'nang2',隻:'zhi1',繫:'xi4',寂:'ji2',縱:'zong4',唯:'wei2',蝸:'gua1',嚼:'jue2',嗯:'en5',儸:'luo2',剖:'pou3' };
  const WD = { 縱橫:'zong4 heng2',暴露:'pu4 lu4',法國:'fa4 guo2',發酵:'fa1 xiao4',血液:'xie3 yi4',主角:'zhu3 jue2',角色:'jue2 se4',包括:'bao1 gua1',說服:'shui4 fu2',下載:'xia4 zai4',頭髮:'tou2 fa3',
    星期:'xing1 qi2',懸崖:'xuan2 yai2',多少:'duo1 shao3',音樂:'yin1 yue4',重複:'chong2 fu4',因為:'yin1 wei4',處理:'chu3 li3',研究:'yan2 jiu4',建築:'jian4 zhu2',休息:'xiu1 xi2',訊息:'xun4 xi2',知識:'zhi1 shi4',意識:'yi4 shi4' };
  const D = '零一二三四五六七八九';
  function num(n) {
    if (/^0\d/.test(n) || n.length > 8) return [...n].map(c => D[c]).join(''); let v = +n; if (!v) return '零';
    const small = x => { let o = '', z = false; [[1000,'千'],[100,'百'],[10,'十'],[1,'']].forEach(([b, u]) => { const q = Math.floor(x / b) % 10; if (q) { o += (z && o ? '零' : '') + D[q] + u; z = false; } else z = true; }); return o; };
    const hi = Math.floor(v / 10000), lo = v % 10000;
    return ((hi ? small(hi) + '萬' + (lo && lo < 1000 ? '零' : '') : '') + (lo ? small(lo) : '')).replace(/^一十/, '十');
  }
  const LET = 'EY|B IY|S IY|D IY|IY|EH F|JH IY|EY CH|AY|JH EY|K EY|EH L|EH M|EH N|OW|P IY|K Y UW|AA R|EH S|T IY|Y UW|V IY|D AH B AH L Y UW|EH K S|W AY|Z IY'.split('|');
  const norm = s => s.replace(/(\d{4})(?=\s*年)/g, m => [...m].map(c => D[c]).join('')).replace(/(\d),(?=\d{3})/g, '$1')
    .replace(/(\d+)(?:\.(\d+))?\s*[%％]/g, (_, a, b) => '百分之' + num(a) + (b ? '點' + [...b].map(c => D[c]).join('') : ''))
    .replace(/(\d+)\.(\d+)/g, (_, a, b) => num(a) + '點' + [...b].map(c => D[c]).join('')).replace(/\d+/g, num)
    .replace(/[，、：；,:;]/g, ',').replace(/[。．]/g, '.').replace(/？/g, '?').replace(/！/g, '!').replace(/…+|⋯+/g, '…').replace(/[—─–]+/g, ',');
  /* english(word) -> ['HH','AH0',...] or null; without it, words are spelled out. */
  return function (text, english) {
    text = norm(text); const cs = [...text], sim = [...t2s(text)];
    const src = sim.length === cs.length ? sim.join('') : text;
    const py = pinyin(src, { type: 'array', toneType: 'num', toneSandhi: false }); // one entry per character
    cs.forEach((c, i) => { if (CH[c]) py[i] = CH[c]; });
    for (const w in WD) for (let p = text.indexOf(w); p >= 0; p = text.indexOf(w, p + 1)) { const at = [...text.slice(0, p)].length; WD[w].split(' ').forEach((r, k) => py[at + k] = r); }
    const ph = [], tn = [], lg = [], add = (p, t, l) => { if (p in ID) { ph.push(ID[p]); tn.push(t); lg.push(l); } };
    for (let i = 0; i < cs.length; i++) {
      const c = cs[i];
      if (/\p{Script=Han}/u.test(c)) { const z = zhuyin((py[i] || '').replace(/v/g, 'ü')); if (z) [...z[0]].forEach(u => add(u, z[1], 0)); }
      else if (/[A-Za-z]/.test(c)) { let j = i; while (j < cs.length && /[A-Za-z']/.test(cs[j])) j++;
        const w = cs.slice(i, j).join(''), e = english?.(w) || [...w.toUpperCase()].filter(x => /[A-Z]/.test(x)).flatMap(x => LET[x.charCodeAt(0) - 65].split(' ').map(p => p + (/^[AEIOU]/.test(p) ? '1' : '')));
        e.forEach(p => { const m = /^([A-Z]+)(\d?)$/.exec(p); if (m) add(m[1], +m[2] || 0, 1); }); add('SP', 0, 1); i = j - 1; }
      else if (',.?!…-'.includes(c)) add(c, 0, 0);
      else if (/\s/.test(c) && ph.length && ph.at(-1) !== ID.SP) add('SP', 0, 0);
    }
    const blank = a => { const o = new Array(a.length * 2 + 1).fill(0); a.forEach((v, i) => o[i * 2 + 1] = v); return o; };
    return { n: ph.length, x: blank(ph), tone: blank(tn), lang: blank(lg), debug: ph.map((p, i) => SYM[p] + tn[i]).join(' ') };
  };
});
