"""يولّد sw.js بعد `flutter build web` ليعمل أُنْس دون إنترنت بعد أول فتح.

    python3 tool/web_sw.py build/web

القائمة تحمل بصمة كل ملف، فلا يُنزَّل عند التحديث إلا ما تغيّر.
"""
import hashlib
import json
import sys
from pathlib import Path
from urllib.parse import quote

# محركات رسم لا يستعملها سفاري، ورموز التنقيح: تُجلب من الشبكة إن طلبها متصفح آخر.
SKIP_DIRS = ('canvaskit/chromium/', 'canvaskit/webparagraph/')
SKIP_NAMES = ('skwasm', 'wimp')

TEMPLATE = """'use strict';
const FILES = %(files)s;
const APP = 'ons-app-%(version)s';
const DATA = 'ons-quran';
const ROOT = self.registration.scope;

self.addEventListener('install', (e) => e.waitUntil((async () => {
  const cache = await caches.open(APP);
  const olds = (await caches.keys()).filter((k) => k.startsWith('ons-app-') && k !== APP);
  const kept = {};
  for (const k of olds) {
    const c = await caches.open(k);
    const list = await c.match(ROOT + '__files');
    if (list) kept[k] = { c, files: await list.json() };
  }
  const queue = Object.entries(FILES);
  const work = async () => {
    for (let f; (f = queue.shift());) {
      const [path, hash] = f;
      const url = ROOT + path;
      let res;
      for (const o of Object.values(kept)) {
        if (o.files[path] === hash && (res = await o.c.match(url))) break;
      }
      if (!res) res = await fetch(url, { cache: 'no-cache' });
      if (!res.ok) throw new Error(path);
      await cache.put(url, res);
    }
  };
  await Promise.all(Array.from({ length: 6 }, work));
  await cache.put(ROOT + '__files', new Response(JSON.stringify(FILES)));
})()));

// النسخة الجديدة تعمل عند الفتح التالي، فلا تختلط ملفات نسختين في جلسة واحدة.
self.addEventListener('activate', (e) => e.waitUntil((async () => {
  for (const k of await caches.keys()) {
    if (k.startsWith('ons-app-') && k !== APP) await caches.delete(k);
  }
  await self.clients.claim();
})()));

self.addEventListener('fetch', (e) => {
  if (e.request.method !== 'GET') return;
  const url = e.request.url.split(/[?#]/)[0];
  if (/\\/content\\/quran\\/[^/]+$/.test(url)) return e.respondWith(quran(e.request, url));
  if (!url.startsWith(ROOT)) return;
  const path = url.slice(ROOT.length) || 'index.html';
  if (path in FILES) e.respondWith(app(e.request, ROOT + path));
});

async function app(req, url) {
  return (await (await caches.open(APP)).match(url)) || fetch(req);
}

// السور: من الشبكة، وإلا آخر ما نُزِّل منها.
async function quran(req, url) {
  const cache = await caches.open(DATA);
  try {
    const res = await fetch(req);
    if (res.ok) await cache.put(url, res.clone());
    return res;
  } catch (err) {
    const old = await cache.match(url);
    if (old) return old;
    throw err;
  }
}
"""


def main(root: Path) -> None:
    files, size = {}, 0
    for f in sorted(root.rglob('*')):
        path = f.relative_to(root).as_posix()
        if (
            not f.is_file()
            or path in ('sw.js', 'flutter_service_worker.js', '.last_build_id')
            or path.endswith(('.symbols', '.map'))
            or path.startswith(SKIP_DIRS)
            or (path.startswith('canvaskit/') and f.name.startswith(SKIP_NAMES))
        ):
            continue
        files[quote(path)] = hashlib.sha256(f.read_bytes()).hexdigest()[:16]
        size += f.stat().st_size
    listing = json.dumps(files, indent=0)
    version = hashlib.sha256(listing.encode()).hexdigest()[:12]
    (root / 'sw.js').write_text(TEMPLATE % {'files': listing, 'version': version})
    print(f'sw.js: {len(files)} files, {size / 1e6:.1f} MB, {version}')


if __name__ == '__main__':
    main(Path(sys.argv[1]))
