"""Build the Firefox settings from "Name|address" lists.

  settings.py policies TEMPLATE  Name|address ...   -> policies.json with the bookmarks
  settings.py shortcuts          Name|address ...   -> user.js lines for the home page
"""
import base64
import hashlib
import json
import sys

# Shortcuts added by Fedora or Firefox that must not come back
BLOCKED = ["https://start.fedoraproject.org/", "https://fedoraproject.org/", "https://www.fedoraproject.org/",
            "https://getfedora.org/", "https://www.reddit.com/", "https://reddit.com/", "https://www.wikipedia.org/"]


def pairs(items):
    for x in items:
        name, sep, address = x.partition("|")
        if not (sep and name.strip() and address.startswith(("https://", "http://"))):
            sys.exit(f"Invalid line in config.sh: {x!r} (expected: Name|https://...)")
        yield name.strip(), address.strip()


def policies(template, *bookmarks):
    with open(template, encoding="utf-8") as f:
        d = json.load(f)
    d["policies"]["Bookmarks"] = [{"Title": n, "URL": u, "Placement": "toolbar"} for n, u in pairs(bookmarks)]
    print(json.dumps(d, ensure_ascii=False, indent=2))


def shortcuts(*items):
    sites = list(pairs(items))

    def pref(name, value):
        print(f'user_pref("{name}", {json.dumps(value, ensure_ascii=False)});')

    pref("browser.newtabpage.pinned",
         json.dumps([{"url": u, "label": n, "title": n} for n, u in sites], ensure_ascii=False))
    pref("browser.newtabpage.blocked",
         json.dumps({base64.b64encode(hashlib.md5(u.encode()).digest()).decode(): 1 for u in BLOCKED}))
    pref("browser.topsites.useRemoteSetting", False)
    pref("browser.newtabpage.activity-stream.default.sites", ",".join(u for _, u in sites))


if __name__ == "__main__":
    {"policies": policies, "shortcuts": shortcuts}[sys.argv[1]](*sys.argv[2:])
