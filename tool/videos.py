"""يحدّث content/videos.json بفيديوهات قناة البروفيسور الشيخ الفاتح على يوتيوب.

يقرأ قائمة كل المقاطع بـ yt-dlp، وتواريخ الأحدث من RSS القناة، ويحتفظ بما سبق جمعه.
"""
import json, re, subprocess, sys, urllib.request
from datetime import datetime, timezone
from html import unescape

CHANNEL_ID = "UCT3pMQiyc1KXZDieqtlr4nQ"
OUT = "content/videos.json"


def load_old():
    try:
        with open(OUT, encoding="utf-8") as f:
            return {v["id"]: v for v in json.load(f).get("videos", [])}
    except Exception:
        return {}


def from_ytdlp():
    url = f"https://www.youtube.com/playlist?list=UU{CHANNEL_ID[2:]}"
    r = subprocess.run(
        ["yt-dlp", "--flat-playlist", "--dump-json", "--no-warnings", url],
        capture_output=True, text=True, timeout=900,
    )
    out = []
    for line in r.stdout.splitlines():
        try:
            j = json.loads(line)
        except ValueError:
            continue
        if j.get("id") and j.get("title"):
            d = j.get("timestamp") or j.get("release_timestamp")
            date = datetime.fromtimestamp(d, timezone.utc).strftime("%Y-%m-%d") if d else ""
            out.append({"id": j["id"], "title": j["title"].strip(), "date": date})
    print(f"yt-dlp: {len(out)} videos; exit {r.returncode}; {r.stderr[-400:]}", file=sys.stderr)
    return out


def from_rss():
    url = f"https://www.youtube.com/feeds/videos.xml?channel_id={CHANNEL_ID}"
    try:
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        xml = urllib.request.urlopen(req, timeout=30).read().decode("utf-8")
    except Exception as e:
        print(f"rss: {e}", file=sys.stderr)
        return []
    out = []
    for e in re.findall(r"<entry>(.*?)</entry>", xml, re.S):
        vid = re.search(r"<yt:videoId>(.*?)</yt:videoId>", e)
        title = re.search(r"<title>(.*?)</title>", e, re.S)
        pub = re.search(r"<published>(.*?)</published>", e)
        if vid and title:
            out.append({"id": vid.group(1), "title": unescape(title.group(1)).strip(),
                        "date": pub.group(1)[:10] if pub else ""})
    print(f"rss: {len(out)} videos", file=sys.stderr)
    return out


def main():
    old = load_old()
    listed = from_ytdlp()
    rss = {v["id"]: v for v in from_rss()}
    if not listed and not rss:
        sys.exit("no videos fetched; keeping the old file")
    order = [v["id"] for v in listed] or list(rss)
    vids = {}
    for v in listed:
        vids[v["id"]] = v
    for i, v in rss.items():
        vids[i] = {**vids.get(i, {}), **v}
    # ما سبق جمعه ولم يظهر هذه المرة (عند تعذّر القائمة الكاملة) يبقى.
    for i, v in old.items():
        if i not in vids:
            vids[i] = v
            order.append(i)
        elif not vids[i].get("date") and v.get("date"):
            vids[i]["date"] = v["date"]
    # الأحدث أولًا: المؤرخ بتاريخه، وما سواه على ترتيب القناة.
    ordered = [vids[i] for i in dict.fromkeys(list(rss) + order)]
    data = {
        "channel": {"id": CHANNEL_ID, "title": "البروفيسور الشيخ الفاتح",
                    "url": "https://www.youtube.com/@fatehna1"},
        "videos": ordered,
    }
    with open(OUT, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=0)
        f.write("\n")
    print(f"wrote {len(ordered)} videos", file=sys.stderr)


main()
