import json, sys
d = json.load(open(sys.argv[1]))
data = json.dumps(d, ensure_ascii=False).replace('</', '<\\/')
html = r'''<!DOCTYPE html>
<html lang="ar" dir="rtl"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>مكتبة النصوص المتجددة</title>
<meta name="claude:search" content="صفحة مراجعة لمكتبة نصوص تظهر في بطاقة الصفحة الرئيسية لتطبيق أذكار: آيات وأحاديث وأبيات شعر مقسمة حسب أوقات اليوم والمناسبات الدينية. يمر القارئ على كل نص ويعلّم عليه بالإبقاء أو الحذف ويكتب ملاحظته، ثم ينسخ الملاحظات. تصميم أخضر وذهبي على خلفية عاجية بخط عربي نسخي.">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Amiri:wght@400;700&family=Amiri+Quran&family=IBM+Plex+Sans+Arabic:wght@400;600&display=swap" rel="stylesheet">
<style>
/* VOICE: هادئ وقور، كمراجعة مخطوط قبل الطبع
   IDEA: كرّاس المراجعة: لكل وقت ورقة، وعلى كل نص ختم «يبقى/يُحذف»
   PICTURE: شريط اليوم من السحر إلى العشاء يدل على ورقة كل وقت
   COLOUR and TYPE: عاجي، أخضر العلم #006C35، ذهبي؛ Amiri للنص و Amiri Quran للآيات
   LAYOUT: عمود واحد للقراءة، روابط الأقسام في أعلى، شريط ملاحظات ثابت أسفل */
:root{color-scheme:light dark;--bg:light-dark(#faf7ef,#0f1a14);--card:light-dark(#fff,#16241c);--ink:light-dark(#1b2a22,#ece6d6);--mute:light-dark(#5d6b62,#a9b3a8);--g:light-dark(#006C35,#3fbf7a);--gold:light-dark(#a8801f,#d9b45a);--line:light-dark(#e6dfcd,#2a3b31);--red:light-dark(#a2341f,#e0735c)}
:root[data-theme=light]{color-scheme:light}:root[data-theme=dark]{color-scheme:dark}
*{box-sizing:border-box;min-width:0}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.7 "IBM Plex Sans Arabic",system-ui,sans-serif;overflow-x:clip;padding-bottom:90px}
header{background:var(--g);color:#fff;padding:clamp(24px,4vw,48px) max(5vw,16px) 22px}
header h1{font:700 clamp(30px,5vw,46px)/1.15 Amiri,serif;margin:0 0 6px;color:#f3d98b}
header p{margin:0;max-width:62ch;opacity:.92}
.day{display:flex;gap:6px;flex-wrap:wrap;margin-top:18px}
.day a{flex:1 1 90px;color:#fff;text-decoration:none;border:1px solid #ffffff40;border-radius:10px;padding:8px 10px;font-size:14px;text-align:center;background:#ffffff14}
.day a b{display:block;font:700 18px Amiri,serif;color:#f3d98b}
.wrap{max-width:820px;margin:auto;padding:0 16px}
.rules{background:var(--card);border:1px solid var(--line);border-radius:16px;padding:18px 20px;margin:22px 0}
.rules h2{font:700 24px Amiri,serif;margin:0 0 6px;color:var(--g)}
.rules ol{margin:0;padding-inline-start:1.3em}.rules li{margin:4px 0}
nav.scroll{display:flex;gap:6px;overflow-x:auto;padding:10px 0;position:sticky;top:0;background:var(--bg);z-index:2}
nav.scroll a{flex:none;font-size:14px;color:var(--g);text-decoration:none;border:1px solid var(--line);border-radius:99px;padding:6px 12px;background:var(--card)}
section{margin:30px 0}
section h2{font:700 30px/1.2 Amiri,serif;margin:0;color:var(--g)}
section .when{color:var(--mute);font-size:14px;margin:2px 0 12px}
.it{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:14px 16px 12px;margin:10px 0;transition:opacity .2s}
.it.off{opacity:.45}.it.off .tx{text-decoration:line-through}
.hd{display:flex;align-items:center;gap:8px;font-size:13px;color:var(--mute);margin-bottom:4px}
.hd .k{border-radius:6px;padding:1px 8px;font-weight:600}
.k.quran{background:#006c3518;color:var(--g)}.k.hadith{background:#a8801f1f;color:var(--gold)}.k.shiir{background:#5d6b6218;color:var(--ink)}
.tx{font:22px/2 Amiri,serif}
.tx.q{font-family:"Amiri Quran",Amiri,serif;font-size:23px;line-height:2.2}
.bt{display:grid;grid-template-columns:1fr 1fr;column-gap:24px;font:21px/1.9 Amiri,serif}
.bt span:nth-child(2n){text-align:left}
@media(max-width:600px){.bt{grid-template-columns:1fr}.bt span:nth-child(2n){padding-inline-start:2em}}
.src{color:var(--mute);font-size:14px;margin-top:2px}
.ctl{display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin-top:8px}
.ctl button{font:600 15px inherit;font-family:inherit;min-height:40px;padding:0 14px;border-radius:10px;border:1px solid var(--line);background:transparent;color:var(--ink);cursor:pointer}
.ctl button[aria-pressed=true]{background:var(--red);border-color:var(--red);color:#fff}
.ctl input{flex:1 1 220px;font:16px inherit;font-family:inherit;min-height:40px;border:1px solid var(--line);border-radius:10px;padding:0 10px;background:var(--bg);color:var(--ink)}
textarea{width:100%;min-height:70px;font:16px/1.6 inherit;font-family:inherit;border:1px dashed var(--line);border-radius:12px;padding:10px;background:var(--card);color:var(--ink)}
button:focus-visible,input:focus-visible,textarea:focus-visible,a:focus-visible{outline:2px solid var(--gold);outline-offset:2px}
.bar{position:fixed;inset-inline:0;bottom:0;background:var(--card);border-top:1px solid var(--line);padding:10px max(5vw,16px);display:flex;gap:12px;align-items:center;z-index:3}
.bar span{flex:1;font-size:14px;color:var(--mute)}
.bar button{font:600 16px inherit;font-family:inherit;min-height:44px;padding:0 20px;border:0;border-radius:12px;background:var(--g);color:#fff;cursor:pointer}
html{scroll-padding-top:64px}
</style></head><body>
<header><div class="wrap" style="padding:0">
<h1>مكتبة النصوص المتجددة</h1>
<p>هذه النصوص ستظهر في البطاقة الوسطى من الصفحة الرئيسية (مكان «الذكر قوتي في الحياة وسلمي»)، وتتبدّل حسب الوقت والمناسبة. راجعها، واحذف ما لا تريده، واكتب ملاحظتك أو نصًا تريد إضافته، ثم اضغط «انسخ ملاحظاتي» وألصقها في المحادثة.</p>
<div class="day" id="day"></div></div></header>
<div class="wrap">
<div class="rules"><h2>كيف يختار التطبيق النص؟</h2><ol>
<li><b>المناسبة أولًا:</b> في يوم المناسبة (أو ليلتها إن كانت ليلية) تظهر نصوصها وحدها.</li>
<li><b>المواسم والجمعة:</b> في رمضان وشهر ربيع الأول وأيام العشر من ذي الحجة، ومن مغرب الخميس إلى مغرب الجمعة، يتناوب نص الموسم مع نص الوقت.</li>
<li><b>ثم الوقت:</b> في بقية الأيام يظهر نص من مجموعة الوقت الحالي (السحر، الصبح، الإشراق، الضحى، الظهر، العصر، الغروب، المغرب، العشاء) مع النصوص العامة.</li>
<li>يتغير النص كلما فتحت التطبيق أو دخل وقت جديد، ويمكن لمس البطاقة لعرض نص آخر.</li>
<li>الآيات منقولة حرفيًا من ملف المصحف الموثق في التطبيق، والأبيات كما هي في الديوان، والأحاديث مع مصدرها.</li>
</ol></div>
<nav class="scroll" id="nav"></nav>
<main id="list"></main>
</div>
<div class="bar"><span id="stat"></span><button id="copy">انسخ ملاحظاتي</button></div>
<script>
{
const D=__DATA__;
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const KIND={quran:'آية',hadith:'حديث',shiir:'شعر من الديوان'};
const KEY='uns-nusus-review-v1';
let S={};try{S=JSON.parse(localStorage.getItem(KEY)||'{}')}catch(e){}
const save=()=>{try{localStorage.setItem(KEY,JSON.stringify(S))}catch(e){}};
const whenText=w=>w.note?w.note:w.slots?'في وقت الورد':w.any?'في أي وقت، مع نصوص الوقت':w.month&&w.hijri?'يوم المناسبة، وطوال الشهر بالتناوب':w.month?'طوال الشهر بالتناوب مع نص الوقت':w.hijri_range?'من ١ إلى ٨ ذي الحجة بالتناوب':w.night?'ليلة المناسبة من المغرب إلى فجر يومها':'يوم المناسبة';
const qtext=t=>esc(t).replace(/ ([٠-٩]+)/g,' \u06DD$1');
const body=it=>it.kind==='shiir'?'<div class="bt">'+it.verses.map(v=>'<span>'+esc(v[0])+'</span><span>'+esc(v[1])+'</span>').join('')+'</div>'
  :'<div class="tx'+(it.kind==='quran'?' q':'')+'">'+(it.kind==='quran'?'﴿'+qtext(it.text)+'﴾':esc(it.text))+'</div>';
const slotGroups=['sahar','fajr','ishraq','duha','dhuhr','asr','ghurub','maghrib','isha'];
document.getElementById('day').innerHTML=slotGroups.map(id=>{const g=D.groups.find(x=>x.id===id);return '<a href="#'+id+'"><b>'+esc(g.title.split(' ')[0])+'</b>'+g.items.length+' نصوص</a>'}).join('');
document.getElementById('nav').innerHTML=D.groups.map(g=>'<a href="#'+g.id+'">'+esc(g.title.replace(/ \(.*\)/,''))+'</a>').join('');
document.getElementById('list').innerHTML=D.groups.map(g=>'<section id="'+g.id+'"><h2>'+esc(g.title)+'</h2><div class="when">'+esc(whenText(g.when))+'</div>'+
 g.items.map(it=>{const s=S[it.id]||{};return '<div class="it'+(s.off?' off':'')+'" data-id="'+it.id+'"><div class="hd"><b>'+it.no+'</b><span class="k '+it.kind+'">'+KIND[it.kind]+'</span></div>'+body(it)+
 '<div class="src">'+esc(it.source)+'</div><div class="ctl"><button aria-pressed="'+(!!s.off)+'" data-act="off">'+(s.off?'سيُحذف':'احذف')+'</button><input data-act="note" placeholder="ملاحظة على هذا النص" value="'+esc(s.note||'')+'"></div></div>'}).join('')+
 '<textarea data-add="'+g.id+'" placeholder="نص تريد إضافته لهذا القسم (آية أو حديث أو أبيات)">'+esc((S['+'+g.id]||{}).add||'')+'</textarea></section>').join('');
const stat=()=>{const v=Object.entries(S);const off=v.filter(([k,x])=>x.off).length,notes=v.filter(([k,x])=>x.note||x.add).length;
 document.getElementById('stat').textContent=off||notes?('محذوف '+off+' · ملاحظات '+notes):'كل النصوص مقبولة حتى الآن';};stat();
const list=document.getElementById('list');
list.addEventListener('click',e=>{const b=e.target.closest('button[data-act=off]');if(!b)return;const card=b.closest('.it'),id=card.dataset.id;
 const s=S[id]=S[id]||{};s.off=!s.off;b.setAttribute('aria-pressed',s.off);b.textContent=s.off?'سيُحذف':'احذف';card.classList.toggle('off',s.off);save();stat();});
list.addEventListener('input',e=>{const t=e.target;if(t.dataset.act==='note'){const id=t.closest('.it').dataset.id;(S[id]=S[id]||{}).note=t.value}else if(t.dataset.add){(S['+'+t.dataset.add]=S['+'+t.dataset.add]||{}).add=t.value}else return;save();stat();});
document.getElementById('copy').addEventListener('click',async e=>{const L=[];
 for(const g of D.groups){const rows=[];for(const it of g.items){const s=S[it.id]||{};if(s.off||s.note)rows.push('- '+it.no+(s.off?' احذف':'')+(s.note?' — '+s.note:''));}
  const a=(S['+'+g.id]||{}).add;if(a)rows.push('- إضافة: '+a);if(rows.length)L.push(g.title+':\n'+rows.join('\n'));}
 const txt=L.length?'ملاحظاتي على مكتبة النصوص:\n\n'+L.join('\n\n'):'راجعت مكتبة النصوص: كلها مقبولة.';
 try{await navigator.clipboard.writeText(txt);e.target.textContent='نُسخت ✓'}catch(err){e.target.textContent='لم يُسمح بالنسخ'}setTimeout(()=>e.target.textContent='انسخ ملاحظاتي',2000);});
}
</script></body></html>'''
open(sys.argv[2], 'w').write(html.replace('__DATA__', data))
