"""Prépare les réglages de Firefox à partir de listes "Nom|adresse".

  reglages.py policies MODELE  Nom|adresse ...   -> policies.json avec les favoris
  reglages.py vignettes        Nom|adresse ...   -> lignes user.js pour la page d'accueil
"""
import base64
import hashlib
import json
import sys

# Vignettes ajoutées par Fedora ou Firefox, qui ne doivent pas revenir
REFUSEES = ["https://start.fedoraproject.org/", "https://fedoraproject.org/", "https://www.fedoraproject.org/",
            "https://getfedora.org/", "https://www.reddit.com/", "https://reddit.com/", "https://www.wikipedia.org/"]


def couples(liste):
    for x in liste:
        nom, sep, adresse = x.partition("|")
        if not (sep and nom.strip() and adresse.startswith(("https://", "http://"))):
            sys.exit(f"Ligne incorrecte dans config.sh : {x!r} (attendu : Nom|https://...)")
        yield nom.strip(), adresse.strip()


def policies(modele, *favoris):
    with open(modele, encoding="utf-8") as f:
        d = json.load(f)
    d["policies"]["Bookmarks"] = [{"Title": n, "URL": u, "Placement": "toolbar"} for n, u in couples(favoris)]
    print(json.dumps(d, ensure_ascii=False, indent=2))


def vignettes(*liste):
    sites = list(couples(liste))

    def pref(nom, valeur):
        print(f'user_pref("{nom}", {json.dumps(valeur, ensure_ascii=False)});')

    pref("browser.newtabpage.pinned",
         json.dumps([{"url": u, "label": n, "title": n} for n, u in sites], ensure_ascii=False))
    pref("browser.newtabpage.blocked",
         json.dumps({base64.b64encode(hashlib.md5(u.encode()).digest()).decode(): 1 for u in REFUSEES}))
    pref("browser.topsites.useRemoteSetting", False)
    pref("browser.newtabpage.activity-stream.default.sites", ",".join(u for _, u in sites))


if __name__ == "__main__":
    {"policies": policies, "vignettes": vignettes}[sys.argv[1]](*sys.argv[2:])
