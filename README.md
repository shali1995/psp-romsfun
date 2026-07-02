# PEPE PSP (romsfun)

A **store (plugin) for PEPEstore** — the one-tap PS Vita homebrew app that browses and installs
PSP / PS&nbsp;Vita games directly on the console. A "store" is just a GitHub repo the app downloads
and merges into its game list. Anyone can make one — this is a working example for **PSP**
games from **romsfun.me**.

**Add it in the app:** `START → Stores → Add a store →` type `shali1995/psp-romsfun`

---

## What's in a store

| File | What it does |
|------|--------------|
| `store.json`   | Manifest the app reads first — `id`, `name`, `platform`, and a per-file `version` list (this is what drives updates). |
| `catalog.lua`  | The game database. A Lua file: `return { {game}, {game}, ... }`. |
| `cov_index.lua`| Byte offset + length of each cover inside `covers.pak`, keyed by the game's **position** in `catalog.lua`. |
| `covers.pak`   | Every cover thumbnail (200×320 JPEG) concatenated into one blob. |
| `resolver.lua` | The only "live" code — turns a game/variant into a real download URL at download time. |

## How the app uses it

1. You add the store by `user/repo`. The app fetches `store.json` from
   `raw.githubusercontent.com/shali1995/psp-romsfun/main/` (falls back to `master`).
2. It downloads every file in the manifest into `ux0:data/pepestore/stores/psp-romsfun/`.
3. It validates `catalog.lua`, loads `resolver.lua`, and merges the games into the browse list
   (tagged by store — filterable via the **Store** filter).
4. Covers are read straight out of `covers.pak` — **browsing is fully offline and instant.**
5. **Updates:** each file in `store.json` has a `version`. On *Update* the app compares your
   local versions to GitHub's and re-downloads **only the files whose number changed**. Tweak the
   resolver? Bump `resolver.lua`'s version and users pull ~2&nbsp;KB, not the whole `covers.pak`.

## `catalog.lua` — the game database

One Lua table per game. Only **`display_name`**, **`console`**, and a way to download
(**`variants[]`** or a direct field) are required; everything else just enriches the detail page.
The game's **position in the array** is its cover index (`cov_index[position]`).

- **`console`** decides the install path: `psp` → extracted to `ux0:pspemu` (ISO / EBOOT),
  `psvita` → installed as an app bubble.

Each game has a **`variants[]`** list (one row per region/version). Each variant's `url` points
at romsfun.me's `download_list` page — **not** a direct file. The real link is fetched live (see below).

```lua
return {
  { id="ace-combat-x", display_name="Ace Combat X: Skies of Deception",
    console="psp", store="psp-romsfun", cover_url="https://…",
    downloads=1929, size="759.89 M", rating=4.6, region="USA",
    variants={
      { idx=2, filename="Ace Combat X … (USA).zip", size="760.29 M",
        container="zip", region="USA", languages={},
        url="https://romsfun.me/download/ace-combat-x-…/2/download_list" },
      -- …one per region / version
    } },
}
```

## `resolver.lua` — how downloads are found

This is the heart of a store. The app calls it the moment the user hits **Download**:

```lua
resolve(ctx, game, variant) -> url, referer      -- or  nil, "reason"
```

- **`ctx.get(url, referer)`** — HTTP GET, follows redirects, returns the page body (or `nil`).
- **`ctx.urlenc(s)`** — URL-encode spaces / parens.
- **`game`** — the catalog entry. **`variant`** — the chosen download row (or `nil` for a single-file game).

**This store resolves live, on the Vita.** The catalog stores **no** final URLs — each variant's
`url` is a romsfun.me `download_list` page. At download time the resolver fetches that page and scrapes
the real file link out of the HTML:

```lua
resolve = function(ctx, game, variant)
  local listurl = (variant and variant.url) or game.page_url
  local html = ctx.get(listurl, "https://romsfun.me/")               -- fetch the download page
  local link = html:match('href="(https?://data%.romsfun%.me/[^"]+%.zip)"')  -- scrape the direct link
            or html:match('href="(https?://[^"]+%.7z)"')
  if not link then return nil, "no direct link in list" end
  return ctx.urlenc(link), listurl                                    -- 2nd value = Referer for the download
end
```

**Why live?** romsfun.me's direct links rotate / expire, so resolving at download time keeps them fresh
without having to re-ship the whole catalog.

> ⚠️ **On-device limits.** The Vita runs plain HTTP + Lua string-matching only — **no JavaScript
> engine and no Cloudflare bypass.** If a site hides its link behind JS or a Cloudflare challenge,
> it can't be resolved on the Vita. Use sites where the link is in the HTML (or reachable through a
> `download_list`-style page), or pre-resolve the URLs into `catalog.lua` at scrape time.

## Make your own store

1. Scrape a site into `catalog.lua` (games + how to download each).
2. Pack covers into `covers.pak` + `cov_index.lua` (offset/length per game position).
3. Write `resolver.lua` that turns a `game`/`variant` into a direct URL.
4. Write `store.json` listing every file with a `version` + `sha256`.
5. Push to a public GitHub repo. Users add it by `user/repo`; bump a file's `version` to ship updates.

---

*Community content. Only download games you legally own — we're not responsible for how a store is used.*
