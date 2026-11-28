-- Ready Chess Go: the board itself. 32 x 32 tiling textures for every lane.
--   tile_bone / tile_ebony               the plain ranks (worn marble, bone and ebony)
--   tile_blood_bone / tile_blood_ebony   patrol ranks, stained where pieces were taken
--   tile_stone                           the Queen's Line flagstones
--   tile_off                             the cobbles beyond the a- and i-files
--   carpet                               the Queen's Line runner (tiles along its length)
--   rock                                 broken columns, floating slabs, obelisks
--   abyss                                what you see below a broken rank
--   gold                                 promotion squares
local L = dofile(app.params["root"] .. "/tools/art_lib.lua")
local S = 32

-- Marble: soft fbm clouds plus a couple of long veins and chipped corners.
local function marble(name, base, vein_k, seed, opts)
  opts = opts or {}
  local c = L.canvas(S, S)
  c:fill(function(x, y)
    local n = L.fbm(x, y, S, seed)
    local grain = (L.hash(x, y, seed + 3) - 0.5) * (opts.grain or 10)
    local col = L.add(L.shade(base, 0.86 + n * 0.28), grain)
    if opts.stain then
      local s = L.vnoise(x, y, 8, S, seed + 21) * 0.7 + L.vnoise(x, y, 4, S, seed + 22) * 0.3
      if s > opts.stain_cut then
        col = L.mix(col, opts.stain, L.clamp((s - opts.stain_cut) * 5.0, 0, 0.85))
      end
    end
    return col
  end)
  for v = 0, (opts.veins or 2) - 1 do
    local y0 = math.floor(L.hash(v, 1, seed) * S)
    c:vein(0, y0, S + 4, vein_k, seed + v * 11, 1)
  end
  -- chips knocked off the corners over the centuries
  for i = 0, 5 do
    local cx = (L.hash(i, 2, seed) < 0.5) and 0 or S - 1
    local cy = (L.hash(i, 3, seed) < 0.5) and 0 or S - 1
    local dx = math.floor(L.hash(i, 4, seed) * 3)
    c:tint(cx + ((cx == 0) and dx or -dx), cy, 0.6)
  end
  c:bevel(1.18, 0.62)
  c:save(name)
end

local bone = L.rgb("8c836d")
local ebony = L.rgb("26232b")
local blood = L.rgb("5a2420")
local dried = L.rgb("30120f")

marble("tile_bone", bone, 0.78, 11, { grain = 9 })
marble("tile_ebony", ebony, 1.35, 23, { grain = 6, veins = 3 })
marble("tile_blood_bone", L.shade(bone, 0.82), 0.78, 37, { grain = 10, stain = blood, stain_cut = 0.52 })
marble("tile_blood_ebony", L.shade(ebony, 0.95), 1.3, 41, { grain = 6, stain = dried, stain_cut = 0.5, veins = 3 })

-- Flagstone: four uneven slabs with mortar lines and cracks.
do
  local c = L.canvas(S, S)
  local base = L.rgb("37343c")
  c:fill(function(x, y)
    local n = L.fbm(x, y, S, 51)
    return L.add(L.shade(base, 0.85 + n * 0.3), (L.hash(x, y, 52) - 0.5) * 8)
  end)
  for i = 0, S - 1 do
    c:tint(i, 15 + ((i > 18) and 1 or 0), 0.55)
    c:tint(14, i, 0.55)
  end
  c:vein(2, 6, 10, 0.7, 53, 1)
  c:vein(18, 24, 12, 0.7, 54, 1)
  c:bevel(1.15, 0.65)
  c:save("tile_stone")
end

-- Off-board cobbles: dark, rounded stones in a loose grid.
do
  local c = L.canvas(S, S)
  local base = L.rgb("1e1d23")
  c:fill(function(x, y)
    local cx, cy = (x % 8) - 3.5, (y % 8) - 3.5
    local ox = (L.hash(math.floor(x / 8), math.floor(y / 8), 61) - 0.5) * 0.4
    local d = math.sqrt(cx * cx + cy * cy) / 4.6 + ox
    local k = (d < 0.85) and (1.1 - d * 0.35) or 0.55
    return L.add(L.shade(base, k), (L.hash(x, y, 62) - 0.5) * 6)
  end)
  c:save("tile_off")
end

-- Crimson runner with a gold trim band along both long edges.
do
  local c = L.canvas(S, S)
  local red = L.rgb("5c121a")
  local trim = L.rgb("8a6a2c")
  c:fill(function(x, y)
    local fiber = (L.hash(x, y, 71) - 0.5) * 14 + ((x % 2 == 0) and 4 or -4)
    local col = L.add(L.shade(red, 0.9 + L.fbm(x, y, S, 72) * 0.2), fiber)
    if y <= 2 or y >= S - 3 then col = L.add(L.shade(trim, 0.85 + L.hash(x, y, 73) * 0.3), 0) end
    if y == 3 or y == S - 4 then col = L.shade(red, 0.5) end
    -- a faded diamond pattern down the middle
    local dx, dy = math.abs((x % 16) - 8), math.abs(y - 16)
    if dx + dy == 6 then col = L.mix(col, trim, 0.35) end
    return col
  end)
  c:save("carpet")
end

-- Rough rock for columns and the undersides of floating slabs.
do
  local c = L.canvas(S, S)
  local base = L.rgb("2b2931")
  c:fill(function(x, y)
    local n = L.fbm(x, y, S, 81)
    local col = L.add(L.shade(base, 0.7 + n * 0.6), (L.hash(x, y, 82) - 0.5) * 12)
    if L.hash(x, y, 83) > 0.94 then col = L.shade(col, 1.35) end
    return col
  end)
  for v = 0, 3 do c:vein(0, math.floor(L.hash(v, 9, 84) * S), S, 0.6, 85 + v, 1) end
  c:save("rock")
end

-- The abyss: faint violet mist curling in the dark far below.
do
  local c = L.canvas(64, 64)
  local deep = L.rgb("07050b")
  local mist = L.rgb("251633")
  c:fill(function(x, y)
    local n = L.vnoise(x, y, 16, 64, 91) * 0.6 + L.vnoise(x, y, 8, 64, 92) * 0.3 + L.vnoise(x, y, 4, 64, 93) * 0.1
    return L.mix(deep, mist, L.clamp((n - 0.35) * 1.8, 0, 1))
  end)
  c:save("abyss")
end

-- Gold leaf for promotion squares: warm with bright flecks.
do
  local c = L.canvas(S, S)
  local gold = L.rgb("a8822f")
  local hi = L.rgb("f0d27a")
  c:fill(function(x, y)
    local n = L.fbm(x, y, S, 101)
    local col = L.shade(gold, 0.8 + n * 0.4)
    if L.hash(x, y, 102) > 0.93 then col = L.mix(col, hi, 0.7) end
    if x == 0 or y == 0 or x == S - 1 or y == S - 1 then col = L.shade(gold, 0.5) end
    if x == 2 or y == 2 or x == S - 3 or y == S - 3 then col = L.mix(gold, hi, 0.5) end
    return col
  end)
  c:save("gold")
end

print("board textures ok")
