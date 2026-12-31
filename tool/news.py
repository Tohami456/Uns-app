"""يجهّز منشورات صفحة المسيد على فيسبوك في مجلد، ليُنشر في إصدار `news`.

يقرأ آخر المنشورات بالواجهة الرسمية (Graph API) برمز الصفحة FB_PAGE_TOKEN.
روابط صور فيسبوك مؤقتة، فتُحفظ الصور مع الأخبار. وما حُذف من الصفحة يختفي من القائمة.
"""
import json, os, re, sys, urllib.error, urllib.parse, urllib.request

API = "https://graph.facebook.com/v26.0/me/published_posts"
FILES = "https://github.com/Tohami456/Uns-app/releases/download/news/"
LIMIT = 30


def fetch(token):
    q = urllib.parse.urlencode({
        "fields": "id,message,created_time,permalink_url,full_picture",
        "limit": LIMIT,
    })
    req = urllib.request.Request(f"{API}?{q}", headers={"Authorization": f"Bearer {token}"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.load(r)["data"]
    except urllib.error.HTTPError as e:
        sys.exit(f"facebook: HTTP {e.code}: {e.read().decode('utf-8', 'replace')[:500]}")


def split_title(message):
    """السطر الأول عنوان وما بعده نص؛ والسطر الطويل يُختصر ويبقى النص كاملًا."""
    first, _, rest = message.strip().partition("\n")
    first = first.strip()
    if len(first) <= 90:
        return first, rest.strip()
    return first[:80].rsplit(" ", 1)[0] + "…", message.strip()


def to_item(post):
    message = (post.get("message") or "").strip()
    if not message:
        return None
    title, body = split_title(message)
    return {
        "id": "fb-" + re.sub(r"\W", "-", post["id"]),
        "title": title,
        "body": body,
        "date": post["created_time"][:10],
        "url": post.get("permalink_url", ""),
    }


def main(out):
    items = []
    for post in fetch(os.environ["FB_PAGE_TOKEN"]):
        item = to_item(post)
        if not item:
            continue
        if post.get("full_picture"):
            name = item["id"] + ".jpg"
            try:
                with urllib.request.urlopen(post["full_picture"], timeout=60) as r:
                    data = r.read()
                with open(os.path.join(out, name), "wb") as f:
                    f.write(data)
                item["image"] = FILES + name
            except Exception as e:
                print(f"image of {item['id']}: {type(e).__name__}", file=sys.stderr)
        items.append(item)
    with open(os.path.join(out, "news.json"), "w", encoding="utf-8") as f:
        json.dump({"news": items}, f, ensure_ascii=False, indent=0)
    print(f"{len(items)} posts", file=sys.stderr)


if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    main(sys.argv[1])
