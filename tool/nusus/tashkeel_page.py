# صفحة مراجعة تشكيل الأبيات: python3 tashkeel_page.py out.html
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
P = {p['number']: p for p in json.load(open(f'{REPO}/assets/data/diwan.json'))['poems']}
rows = []
for l in open(f'{HERE}/tashkeel.txt'):
    if not l[:1].isdigit(): continue
    k, s, a, *note = [x.strip() for x in l.split('|')]
    n, v = map(int, k.split(':'))
    o = next(x for x in P[n]['verses'] if x['n'] == v)
    rows.append({'k': k, 's': s, 'a': a, 'note': note[0] if note else '', 'os': o['sadr'], 'oa': o['ajz'], 'page': P[n]['page']})
data = json.dumps(rows, ensure_ascii=False).replace('</', '<\\/')
html = r'''<!DOCTYPE html><html lang="ar" dir="rtl"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>تشكيل الأبيات المتجددة</title>
<meta name="claude:search" content="صفحة مراجعة تشكيل أبيات شعرية من ديوان صوفي تظهر في تطبيق أذكار. لكل بيت نصه كما طُبع ونصه مشكولًا في حقلين قابلين للتعديل، مع زر لتأكيد البيت وزر لنسخ التصحيحات. تصميم أخضر وذهبي على خلفية عاجية بخط نسخي.">
<link href="https://fonts.googleapis.com/css2?family=Amiri:wght@400;700&family=IBM+Plex+Sans+Arabic:wght@400;600&display=swap" rel="stylesheet">
<style>
/* VOICE: هادئ، كمراجعة مصحّح على هامش مخطوط
   IDEA: ورقة تصحيح: الأصل المطبوع صغيرًا، والمشكول كبيرًا قابلًا للتعديل
   PICTURE: البيت المشكول نفسه بخط أميري كبير هو الصورة
   COLOUR and TYPE: عاجي، أخضر #006C35، ذهبي للتنبيهات؛ Amiri و IBM Plex Sans Arabic
   LAYOUT: عمود واحد، شريط ثابت أسفل لنسخ التصحيحات */
:root{color-scheme:light dark;--bg:light-dark(#faf7ef,#0f1a14);--card:light-dark(#fff,#16241c);--ink:light-dark(#1b2a22,#ece6d6);--mute:light-dark(#5d6b62,#a9b3a8);--g:light-dark(#006C35,#3fbf7a);--gold:light-dark(#8a6a12,#d9b45a);--line:light-dark(#e6dfcd,#2a3b31);--warn:light-dark(#fff4d6,#3a3215)}
:root[data-theme=light]{color-scheme:light}:root[data-theme=dark]{color-scheme:dark}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.7 "IBM Plex Sans Arabic",system-ui,sans-serif;overflow-x:clip;padding-bottom:90px}
header{background:var(--g);color:#fff;padding:clamp(24px,4vw,44px) max(5vw,16px) 22px}
header h1{font:700 clamp(30px,5vw,44px)/1.15 Amiri,serif;margin:0 0 6px;color:#f3d98b}
header p{margin:0 auto;max-width:62ch;opacity:.93}
.wrap{max-width:820px;margin:auto;padding:0 16px}
.it{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:12px 16px;margin:12px 0}
.it.ok{border-color:var(--g)}
.hd{display:flex;gap:8px;align-items:center;font-size:13px;color:var(--mute)}
.hd b{color:var(--g)}
.orig{font:17px/1.8 Amiri,serif;color:var(--mute);margin:2px 0 6px}
.ed{display:grid;grid-template-columns:1fr 1fr;gap:8px}
@media(max-width:640px){.ed{grid-template-columns:1fr}}
.ed textarea{font:23px/1.9 Amiri,serif;resize:vertical;min-height:56px;height:62px;width:100%;border:1px solid var(--line);border-radius:10px;padding:6px 10px;background:var(--bg);color:var(--ink)}
.ed textarea.chg{border-color:var(--gold);background:var(--warn)}
.note{background:var(--warn);color:var(--gold);border-radius:8px;padding:4px 10px;font-size:14px;margin-top:8px}
.ctl{display:flex;gap:8px;margin-top:8px;flex-wrap:wrap}
.ctl button{font:600 15px "IBM Plex Sans Arabic",sans-serif;min-height:40px;padding:0 14px;border-radius:10px;border:1px solid var(--line);background:transparent;color:var(--ink);cursor:pointer}
.ctl button[aria-pressed=true]{background:var(--g);border-color:var(--g);color:#fff}
.ctl input{flex:1 1 200px;font:16px "IBM Plex Sans Arabic",sans-serif;min-height:40px;border:1px solid var(--line);border-radius:10px;padding:0 10px;background:var(--bg);color:var(--ink)}
button:focus-visible,input:focus-visible,textarea:focus-visible{outline:2px solid var(--gold);outline-offset:2px}
.bar{position:fixed;inset-inline:0;bottom:0;background:var(--card);border-top:1px solid var(--line);padding:10px max(5vw,16px);display:flex;gap:12px;align-items:center}
.bar span{flex:1;font-size:14px;color:var(--mute)}
.bar button{font:600 16px "IBM Plex Sans Arabic",sans-serif;min-height:44px;padding:0 20px;border:0;border-radius:12px;background:var(--g);color:#fff;cursor:pointer}
</style></head><body>
<header><div class="wrap" style="padding:0"><h1>تشكيل الأبيات المتجددة</h1>
<p>هذه أبيات «رشفات المدام» التي تظهر في بطاقة الرئيسية، مشكولةً تشكيلًا كاملًا. فوق كل بيت نصه كما طُبع في الديوان. صحّح التشكيل في الحقلين مباشرة، أو اكتب ملاحظة، واضغط «صحيح» للبيت السليم. الأبيات المعلَّمة باللون الذهبي فيها موضع أرجو أن تنتبه له. في الآخر اضغط «انسخ تصحيحاتي» وألصقها في المحادثة.</p></div></header>
<main class="wrap" id="list"></main>
<div class="bar"><span id="stat"></span><button id="copy">انسخ تصحيحاتي</button></div>
<script>
{
const R=__DATA__;
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const KEY='uns-tashkeel-review-v1';let S={};try{S=JSON.parse(localStorage.getItem(KEY)||'{}')}catch(e){}
const save=()=>{try{localStorage.setItem(KEY,JSON.stringify(S))}catch(e){}};
const list=document.getElementById('list');
list.innerHTML=R.map((r,i)=>{const s=S[r.k]||{};const [p,v]=r.k.split(':');
 return '<div class="it'+(s.ok?' ok':'')+'" data-i="'+i+'"><div class="hd"><b>'+(i+1)+'</b><span>القصيدة '+p+'، البيت '+v+' (ص '+r.page+')</span></div>'+
 '<div class="orig">'+esc(r.os)+' ... '+esc(r.oa)+'</div><div class="ed"><textarea data-f="s" aria-label="الصدر">'+esc(s.s??r.s)+'</textarea><textarea data-f="a" aria-label="العجز">'+esc(s.a??r.a)+'</textarea></div>'+
 (r.note?'<div class="note">'+esc(r.note)+'</div>':'')+
 '<div class="ctl"><button data-act="ok" aria-pressed="'+(!!s.ok)+'">صحيح</button><input data-f="n" placeholder="ملاحظة على هذا البيت" value="'+esc(s.n||'')+'"></div></div>'}).join('');
const mark=()=>{for(const el of list.querySelectorAll('.it')){const r=R[el.dataset.i];for(const t of el.querySelectorAll('textarea'))t.classList.toggle('chg',t.value.trim()!==r[t.dataset.f].trim());}};
const stat=()=>{const v=R.map(r=>S[r.k]||{});const ch=R.filter(r=>{const s=S[r.k]||{};return (s.s!==undefined&&s.s.trim()!==r.s)||(s.a!==undefined&&s.a.trim()!==r.a)||s.n}).length;
 document.getElementById('stat').textContent='تم تأكيد '+v.filter(s=>s.ok).length+' من '+R.length+' · تصحيحات '+ch;};
mark();stat();
list.addEventListener('input',e=>{const t=e.target,el=t.closest('.it');if(!el||!t.dataset.f)return;const r=R[el.dataset.i];(S[r.k]=S[r.k]||{})[t.dataset.f]=t.value;save();mark();stat();});
list.addEventListener('click',e=>{const b=e.target.closest('button[data-act=ok]');if(!b)return;const el=b.closest('.it'),r=R[el.dataset.i],s=S[r.k]=S[r.k]||{};s.ok=!s.ok;b.setAttribute('aria-pressed',s.ok);el.classList.toggle('ok',s.ok);save();stat();});
document.getElementById('copy').addEventListener('click',async e=>{const L=[];
 R.forEach((r,i)=>{const s=S[r.k]||{};const ns=(s.s??r.s).trim(),na=(s.a??r.a).trim();if(ns!==r.s||na!==r.a||s.n)L.push((i+1)+' ['+r.k+']'+(ns!==r.s||na!==r.a?'\n'+ns+' | '+na:'')+(s.n?'\nملاحظة: '+s.n:''));});
 const txt=L.length?'تصحيحاتي على تشكيل الأبيات:\n\n'+L.join('\n\n'):'راجعت تشكيل الأبيات: كله صحيح.';
 try{await navigator.clipboard.writeText(txt);e.target.textContent='نُسخت ✓'}catch(err){e.target.textContent='لم يُسمح بالنسخ'}setTimeout(()=>e.target.textContent='انسخ تصحيحاتي',2000);});
}
</script></body></html>'''
open(sys.argv[1], 'w').write(html.replace('__DATA__', data))
