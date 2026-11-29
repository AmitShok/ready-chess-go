-- Ready Chess Go: unlockable board themes. For each theme, four 32 x 32 tiles:
--   tile_<id>_light / tile_<id>_dark                 plain ranks
--   tile_<id>_blood_light / tile_<id>_blood_dark     patrol ranks (stained)
-- The default Crypt Marble board lives in art_board.lua.
local L = dofile(app.params["root"] .. "/tools/art_lib.lua")
local S = 32

-- Patterns ------------------------------------------------------------------------
-- Each pattern fills canvas c from base colour b; `dark` says whether this is the
-- dark square (its veins and cracks are drawn lighter rather than darker).

local function marble(c, b, seed, dark, o)
  c:fill(function(x, y)
    local n = L.fbm(x, y, S, seed)
    return L.add(L.shade(b, 0.86 + n * 0.28), (L.hash(x, y, seed + 3) - 0.5) * 9)
  end)
  local k = dark and 1.4 or 0.75
  for v = 0, 2 do
    local y0 = math.floor(L.hash(v, 1, seed) * S)
    if o.vein then
      -- coloured veins (gold leaf in the Gilded board)
      local x, y = 0, y0
      for i = 1, S + 4 do
        c:wpx(x, y, L.mix(c:get(x, y), o.vein, 0.75))
        local r = L.hash(i, v, seed + 9)
        x = x + 1
        if r < 0.33 then y = y - 1 elseif r > 0.66 then y = y + 1 end
      end
    else
      c:vein(0, y0, S + 4, k, seed + v * 11, 1)
    end
  end
end

-- Slate: uneven quarters, mortar seams, cracks.
local function slate(c, b, seed, dark, o)
  c:fill(function(x, y)
    local n = L.fbm(x, y, S, seed)
    local q = L.hash(math.floor(x / 16), math.floor(y / 16), seed + 5) * 0.16
    return L.add(L.shade(b, 0.8 + n * 0.3 + q), (L.hash(x, y, seed + 4) - 0.5) * 10)
  end)
  local k = dark and 0.55 or 0.6
  for i = 0, S - 1 do
    c:tint(i, 15 + ((i > 20) and 1 or 0), k)
    c:tint(15 + ((i > 9) and 1 or 0), i, k)
  end
  c:vein(3, 5, 9, dark and 1.3 or 0.7, seed + 1, 1)
  c:vein(19, 26, 10, dark and 1.3 or 0.7, seed + 2, 1)
  if o.moss then
    c:fill(function(x, y)
      local col = c:get(x, y)
      local m = L.vnoise(x, y, 8, S, seed + 30) * 0.7 + L.vnoise(x, y, 4, S, seed + 31) * 0.3
      if m > 0.55 then
        col = L.mix(col, L.add(o.moss, (L.hash(x, y, seed + 32) - 0.5) * 30), L.clamp((m - 0.55) * 4.0, 0, 0.9))
      end
      return col
    end)
  end
end

-- Wood: three planks running across the rank, with grain, seams and a knot.
local function wood(c, b, seed, dark, o)
  c:fill(function(x, y)
    local plank = math.floor(y / 11)
    local pk = 0.9 + L.hash(plank, 0, seed) * 0.2
    local grain = L.vnoise(x, y * 6, 16, S, seed + plank) * 0.25 + L.vnoise(x * 2, y * 8, 8, S * 2, seed + 7) * 0.12
    local col = L.shade(b, pk * (0.82 + grain))
    if y % 11 == 0 then col = L.shade(b, 0.45) end
    return L.add(col, (L.hash(x, y, seed + 2) - 0.5) * 6)
  end)
  -- a knot
  local kx, ky = 6 + math.floor(L.hash(1, 2, seed) * 18), 4 + math.floor(L.hash(2, 1, seed) * 20)
  for y = -2, 2 do
    for x = -3, 3 do
      if (x * x) / 9 + (y * y) / 4 <= 1 then c:tint(kx + x, ky + y, (x * x + y * y < 2) and 0.55 or 0.8) end
    end
  end
  -- nail heads at the plank ends
  for p = 0, 2 do c:tint(2, p * 11 + 5, 1.5); c:tint(S - 3, p * 11 + 5, 1.5) end
end

-- Ice: clear and smooth, with bright fracture lines and trapped bubbles.
local function ice(c, b, seed, dark, o)
  c:fill(function(x, y)
    local n = L.vnoise(x, y, 16, S, seed) * 0.6 + L.vnoise(x, y, 8, S, seed + 1) * 0.4
    return L.add(L.shade(b, 0.88 + n * 0.25), (L.hash(x, y, seed + 2) - 0.5) * 4)
  end)
  for v = 0, 2 do
    c:vein(math.floor(L.hash(v, 7, seed) * 8), math.floor(L.hash(v, 3, seed) * S), 26, dark and 1.6 or 1.25, seed + v * 5, 1)
  end
  for i = 0, 5 do
    c:tint(math.floor(L.hash(i, 11, seed) * S), math.floor(L.hash(i, 12, seed) * S), 1.45)
  end
end

local PATTERNS = { marble = marble, slate = slate, wood = wood, ice = ice }

-- Blood stains for the patrol ranks.
local function stain(c, blood, seed)
  c:fill(function(x, y)
    local col = c:get(x, y)
    local s = L.vnoise(x, y, 8, S, seed + 21) * 0.7 + L.vnoise(x, y, 4, S, seed + 22) * 0.3
    if s > 0.52 then col = L.mix(col, blood, L.clamp((s - 0.52) * 5.0, 0, 0.8)) end
    return col
  end)
end

local function theme(id, pattern, light, dark, seed, o)
  o = o or {}
  local blood = o.blood or L.rgb("5a2420")
  for _, v in ipairs({ { "light", light, false }, { "dark", dark, true } }) do
    for _, stained in ipairs({ false, true }) do
      local c = L.canvas(S, S)
      local base = stained and L.shade(v[2], 0.85) or v[2]
      PATTERNS[pattern](c, base, seed + (v[3] and 50 or 0), v[3], o)
      if stained then stain(c, v[3] and L.shade(blood, 0.55) or blood, seed + 77) end
      c:bevel(1.16, 0.62)
      c:save("tile_" .. id .. (stained and "_blood_" or "_") .. v[1])
    end
  end
end

theme("bloodstone", "marble", L.rgb("7e3b34"), L.rgb("1e0e11"), 201, { blood = L.rgb("2a0806") })
theme("overgrown", "slate", L.rgb("5e6150"), L.rgb("1d201a"), 211, { moss = L.rgb("3f5a2a") })
theme("frozen", "ice", L.rgb("8aa3b6"), L.rgb("1c2a3b"), 221, { blood = L.rgb("6a2a36") })
theme("walnut", "wood", L.rgb("8b6a47"), L.rgb("35221a"), 231)
theme("ashen", "slate", L.rgb("6a6664"), L.rgb("211f20"), 241)
theme("gilded", "marble", L.rgb("a68c52"), L.rgb("231a12"), 251, { vein = L.rgb("e8c46a") })

print("board themes ok")
