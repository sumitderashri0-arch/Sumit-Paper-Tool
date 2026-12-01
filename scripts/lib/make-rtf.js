// Usage: node make-rtf.js input.txt output.rtf   (Unicode Hindi -> Kruti Dev 010 RTF)
const fs = require('fs');
const [,, inp, out] = process.argv;
const C = '[क-ह]़?';
const pairs = [
 ['क्ष्','{'],['क्ष','{k'],['त्र','='],['ज्ञ','K'],['श्र','J'],['द्ध',')'],['द्व','}'],['द्य','|'],['त्त','Ùk'],['क्त','Dr'],
 ['ट्र','Vª'],['ड्र','Mª'],['प्र','iz'],['क्र','Ø'],['फ्र','Ý'],['रु','#'],['रू',':'],['कृ','Ñ'],['दृ','–'],['हृ','â'],
 ['ड़','M+'],['ढ़','<+'],
 ['क्','D'],['ख्','['],['ग्','X'],['घ्','?'],['च्','P'],['ज्','T'],['ण्','.'],['त्','R'],['थ्','F'],['ध्','/'],['न्','U'],['प्','I'],['ब्','C'],['भ्','H'],['म्','E'],['य्','¸'],['ल्','Y'],['व्','O'],['श्','“'],['ष्','’'],['स्','L'],
 ['आ','vk'],['ओ','vks'],['औ','vkS'],['ऑ','vkW'],['अ','v'],['इ','b'],['ई','Ã'],['उ','m'],['ऊ','Å'],['ऐ',',s'],['ए',','],['ऋ','_'],
 ['क','d'],['ख','[k'],['ग','x'],['घ','?k'],['च','p'],['छ','N'],['ज','t'],['झ','>'],['ट','V'],['ठ','B'],['ड','M'],['ढ','<'],['ण','.k'],['त','r'],['थ','Fk'],['द','n'],['ध','/k'],['न','u'],['प','i'],['फ','Q'],['ब','c'],['भ','Hk'],['म','e'],['य',';'],['र','j'],['ल','y'],['व','o'],['श','“k'],['ष','’k'],['स','l'],['ह','g'],
 ['०','å'],['ॉ','kW'],['ो','ks'],['ौ','kS'],['ा','k'],['ी','h'],['ु','q'],['ू','w'],['ृ','`'],['े','s'],['ै','S'],['ं','a'],['ँ','¡'],['ः','%'],['्','~'],['़','+'],['।','A']
];
function kruti(s) {
  s = s.replace(new RegExp(`र्((?:${C}्)*${C}[ािीुूृेैोौंँ]*)`, 'g'), '$1\u0001');
  s = s.replace(new RegExp(`((?:${C}्)*${C})ि`, 'g'), '\u0002$1');
  // consonant + ्र (other than the ligatures) -> consonant followed by z
  s = s.replace(/([कखगघजदनबभमवसह])्र/g, (m, c) => (c === 'क' ? 'Ø' : c + '\u0003'));
  for (const [u, k] of pairs) s = s.split(u).join(k);
  return s.replace(/\u0001/g, 'Z').replace(/\u0002/g, 'f').replace(/\u0003/g, 'z');
}
const cp = {'–':'96','—':'97','’':'92','‘':'91','“':'93','”':'94'};
function esc(s) {
  let r = '';
  for (const ch of s) {
    const n = ch.codePointAt(0);
    if (ch === '\\' || ch === '{' || ch === '}') r += '\\' + ch;
    else if (n < 128) r += ch;
    else if (cp[ch]) r += "\\'" + cp[ch];
    else if (n <= 255) r += "\\'" + n.toString(16).padStart(2, '0');
    else throw new Error('Unmapped character ' + ch);
  }
  return r;
}
const sym = {'∠':'d0','≥':'b3','≤':'a3','π':'70','θ':'71'};
function run(text) {
  return text.split(/(\^\{[^}]*\}|[∠≥≤πθ∥]|[ऀ-ॿ]+(?: +[ऀ-ॿ]+)*)/).filter(Boolean).map(p => {
    if (p === '∥') return '||';
    if (p.startsWith('^{')) return `{\\super ${esc(p.slice(2, -1))}}`;
    if (sym[p]) return `{\\f2 \\'${sym[p]}}`;
    if (/[ऀ-ॿ]/.test(p)) return `{\\f0\\fs26 ${esc(kruti(p))}}`;
    return esc(p);
  }).join('');
}
const Q = '\\pard\\li720\\fi-720\\tx720\\qj ';
const O = '\\pard\\li720\\tx2880\\tx4600 ';
const body = fs.readFileSync(inp, 'utf8').split(/\r?\n/).filter(Boolean).map(line => {
  const [t, ...f] = line.split('|');
  if (t === 'H') return `\\pard\\qc\\b ${run(f[0])}\\b0\\par`;
  if (t === 'Q') return `${Q}${run(f[0])}\\tab ${run(f[1])}\\par`;
  if (t === 'X') return `${O}${run(f[0])}\\par`;
  const ans = f[2] ? `\\tab{\\b ${run(f[2])}}` : '';
  return `${O}${run(f[0])}\\tab ${run(f[1] || '')}${ans}\\par`;
});
fs.writeFileSync(out, '{\\rtf1\\ansi\\ansicpg1252\\deff1{\\fonttbl{\\f0\\fnil Kruti Dev 010;}{\\f1\\froman Times New Roman;}{\\f2\\fnil\\fcharset2 Symbol;}}\n\\f1\\fs22\n' + body.join('\n') + '\n}\n', 'ascii');
console.log('paragraphs:', body.length);
