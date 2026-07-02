-- PEPE PSP (romsfun) resolver — romsfun.me download_list -> direct link
-- ctx = { get=function(url,referer)->html|nil, urlenc=function(s)->s }; returns url, referer (or nil, err)
return {
  name = "PEPE PSP (romsfun)",
  resolve = function(ctx, game, variant)
    local url = (variant and variant.url) or game.page_url
    if not url then return nil, "no url" end
    local listurl = url
    if not url:find("download_list") then
      local h0 = ctx.get(url, "https://romsfun.me/")
      if not h0 then return nil, "page fetch failed" end
      local base = h0:match("/download/[%w%-]+%-%d+")
      if not base then return nil, "no /download link" end
      listurl = "https://romsfun.me" .. base .. "/1/download_list"
    end
    local h = ctx.get(listurl, "https://romsfun.me/")
    if not h then return nil, "list fetch failed (Cloudflare?)" end
    local link = h:match('href="(https?://data%.romsfun%.me/[^"]+%.zip)"')
      or h:match('href="(https?://data%.romsfun%.me/[^"]+%.7z)"')
      or h:match('href="(https?://data%.romsfun%.me/[^"]+%.iso)"')
      or h:match('href="(https?://data%.romsfun%.me/[^"]+%.cso)"')
      or h:match('href="(https?://[^"]+%.zip)"')
      or h:match('href="(https?://[^"]+%.7z)"')
    if not link then return nil, "no direct link in list" end
    return ctx.urlenc(link), listurl
  end,
}
