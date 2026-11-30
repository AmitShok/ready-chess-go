-- Ready Chess Go: icons and overlays.
--   icon_<piece>     18 x 18 piece silhouettes for the title's piece picker
--   icon_lock        18 x 18 padlock for pieces not yet earned
--   marker           16 x 16 hollow square drawn on every legal move
--   marker_cursor    16 x 16 corner brackets on the move you are aiming at
--   blob             32 x 32 soft round shadow under every piece
--   hand_shadow      32 x 32 the Hand's shadow, which grows while you dawdle
--   game_icon        64 x 64 window / boot icon
local L = dofile(app.params["root"] .. "/tools/art_lib.lua")

local MASKS = {
  pawn = {
    "................",
    "................",
    ".......##.......",
    "......####......",
    "......####......",
    ".......##.......",
    "......####......",
    ".......##.......",
    ".......##.......",
    "......####......",
    ".....######.....",
    ".....######.....",
    "....########....",
    "...##########...",
    "...##########...",
    "................",
  },
  knight = {
    "................",
    "......##........",
    ".....####.......",
    "....######......",
    "...########.....",
    "..#####.####....",
    "..####..#####...",
    "...##...#####...",
    ".......######...",
    "......######....",
    ".....######.....",
    ".....######.....",
    "....########....",
    "...##########...",
    "...##########...",
    "................",
  },
  bishop = {
    "................",
    ".......##.......",
    "......####......",
    ".....###.##.....",
    ".....##.###.....",
    ".....######.....",
    "......####......",
    ".......##.......",
    "......####......",
    "......####......",
    ".....######.....",
    ".....######.....",
    "....########....",
    "...##########...",
    "...##########...",
    "................",
  },
  rook = {
    "................",
    "....##.##.##....",
    "....########....",
    "....########....",
    ".....######.....",
    "......####......",
    "......####......",
    "......####......",
    "......####......",
    "......####......",
    ".....######.....",
    ".....######.....",
    "....########....",
    "...##########...",
    "...##########...",
    "................",
  },
  queen = {
    "................",
    "..#....##....#..",
    "..##..####..##..",
    "..############..",
    "...##########...",
    "....########....",
    ".....######.....",
    "......####......",
    "......####......",
    ".....######.....",
    ".....######.....",
    "....########....",
    "...##########...",
    "..############..",
    "..############..",
    "................",
  },
  king = {
    ".......##.......",
    "......####......",
    ".......##.......",
    "....##.##.##....",
    "...##########...",
    "...##########...",
    "....########....",
    ".....######.....",
    "......####......",
    "......####......",
    ".....######.....",
    "....########....",
    "...##########...",
    "..############..",
    "..############..",
    "................",
  },
}

local LOCK = {
  "................",
  "................",
  "......####......",
  ".....##..##.....",
  ".....#....#.....",
  ".....#....#.....",
  "....########....",
  "....########....",
  "....###..###....",
  "....###..###....",
  "....####.###....",
  "....########....",
  "....########....",
  "................",
  "................",
  "................",
}

local ivory_hi = L.rgb("e6dcc3")
local ivory_lo = L.rgb("9c9078")
local outline = L.rgb("120f13")

local function icon(name, rows, hi, lo)
  local c = L.canvas(18, 18)
  c:mask(rows, 1, 1, 1, function(x, y)
    local col = L.mix(hi, lo, (y - 1) / 15)
    if (x + y) % 7 == 0 then col = L.shade(col, 0.93) end
    return col
  end)
  c:outline(outline)
  c:save(name)
end

for name, rows in pairs(MASKS) do icon("icon_" .. name, rows, ivory_hi, ivory_lo) end
icon("icon_lock", LOCK, L.rgb("6d6573"), L.rgb("3a3540"))

-- Move markers: white so the game can tint them per state.
do
  local c = L.canvas(16, 16)
  local w = L.rgb("ffffff")
  for i = 1, 14 do
    c:px(i, 1, w); c:px(i, 14, w); c:px(1, i, w); c:px(14, i, w)
  end
  for _, p in ipairs({ { 3, 3 }, { 12, 3 }, { 3, 12 }, { 12, 12 } }) do c:px(p[1], p[2], L.rgb("ffffff", 150)) end
  c:save("marker")
end

do
  local c = L.canvas(16, 16)
  local w = L.rgb("ffffff")
  for i = 0, 4 do
    for _, t in ipairs({ { 0, 0, 1, 1 }, { 15, 0, -1, 1 }, { 0, 15, 1, -1 }, { 15, 15, -1, -1 } }) do
      c:px(t[1] + i * t[3], t[2], w); c:px(t[1], t[2] + i * t[4], w)
      c:px(t[1] + i * t[3], t[2] + t[4], w); c:px(t[1] + t[3], t[2] + i * t[4], w)
    end
  end
  c:rect(7, 7, 2, 2, L.rgb("ffffff", 200))
  c:save("marker_cursor")
end

-- Soft dithered shadows (PSX games faked shadows with blobs like this).
local function blob(name, radius, strength, seed)
  local c = L.canvas(32, 32)
  c:fill(function(x, y)
    local dx, dy = x + 0.5 - 16, y + 0.5 - 16
    local d = math.sqrt(dx * dx + dy * dy) / radius
    local a = L.clamp(1 - d, 0, 1)
    a = a * a * strength
    -- 2x2 ordered dither keeps the edge crunchy instead of smooth
    local bayer = ({ 0, 2, 3, 1 })[(x % 2) + (y % 2) * 2 + 1] / 4
    a = math.floor(a * 4 + bayer) / 4
    return { r = 0, g = 0, b = 0, a = a * 255 }
  end)
  c:save(name)
end
blob("blob", 15, 0.95, 1)
do
  -- The Hand's shadow: a palm and four spread fingers.
  local c = L.canvas(32, 32)
  c:fill(function(x, y)
    local a = 0
    local dx, dy = (x - 16) / 8, (y - 19) / 7
    if dx * dx + dy * dy < 1 then a = 0.9 end
    for f = 0, 3 do
      local fx = 9 + f * 4.6
      if math.abs(x - fx) < 1.8 and y >= 2 + math.abs(f - 1.5) * 2 and y < 16 then a = 0.9 end
    end
    if x >= 3 and x <= 8 and y >= 14 and y <= 20 and (x - 3) * 0.8 + (y - 14) > 2 then a = 0.9 end
    local bayer = ({ 0, 2, 3, 1 })[(x % 2) + (y % 2) * 2 + 1] / 4
    if a > 0 and bayer > 0.6 then a = 0.6 end
    return { r = 0, g = 0, b = 0, a = a * 255 }
  end)
  c:save("hand_shadow")
end

-- Game icon: an ivory knight on a cracked board under a red moon.
do
  local c = L.canvas(64, 64)
  local bone = L.rgb("6f6756")
  local ebony = L.rgb("1d1b22")
  local sky = L.rgb("0c0b12")
  local moon = L.rgb("8e2a22")
  c:fill(function(x, y)
    if y >= 44 then
      local sq = (math.floor(x / 8) + math.floor((y - 44) / 8)) % 2
      local col = (sq == 0) and bone or ebony
      return L.shade(col, 0.75 + (y - 44) / 80)
    end
    local dx, dy = x - 44, y - 16
    local d = math.sqrt(dx * dx + dy * dy)
    if d < 11 then return L.shade(moon, 0.85 + (11 - d) / 40) end
    return L.mix(sky, L.rgb("1a1420"), (44 - y) / 80)
  end)
  c:mask(MASKS.knight, 0, -4, 3, function(x, y)
    return L.mix(ivory_hi, ivory_lo, (y + 4) / 48)
  end)
  c:outline(outline)
  c:save("game_icon")
end


-- Coins and power-ups -----------------------------------------------------------------

local gold_hi = L.rgb("f6d77a")
local gold = L.rgb("c8962f")
local gold_lo = L.rgb("7a5418")

-- A round gold coin with a crown stamped on it (12 x 12; 18 x 18 for the Lucky Coin).
local function coin(name, size, mark)
  local c = L.canvas(size, size)
  local r = size / 2 - 0.6
  c:fill(function(x, y)
    local dx, dy = x + 0.5 - size / 2, y + 0.5 - size / 2
    local d = math.sqrt(dx * dx + dy * dy)
    if d > r then return { r = 0, g = 0, b = 0, a = 0 } end
    if d > r - 1.1 then return gold_lo end
    local t = (dy - dx) / size + 0.5
    return L.mix(gold_hi, gold, L.clamp(t, 0, 1))
  end)
  if mark then
    local o = math.floor((size - #mark[1]) / 2)
    c:mask(mark, o, o, 1, function() return gold_lo end)
  end
  c:outline(outline)
  c:save(name)
end
coin("icon_coin", 12, { "#.#.#", "#####", "#####" })
coin("icon_lucky", 18, { "..#....#..", ".###..###.", "#########.", ".#######..", "..##.###..", "...#..#..." })

do
  local c = L.canvas(12, 12)
  local red, hi, lo = L.rgb("e0303c"), L.rgb("ff9aa0"), L.rgb("70101a")
  c:mask({ "....##....", "...####...", "..######..", ".########.", "##########", ".########.", "..######..", "...####...", "....##...." }, 1, 1, 1, function(x, y)
    if y < 5 and x < 6 then return hi end
    if y > 6 then return lo end
    return red
  end)
  c:outline(outline)
  c:save("icon_gem")
end

-- Second Chance: an ankh, the old symbol of life.
icon("icon_life", {
  "................",
  "......####......",
  ".....##..##.....",
  ".....##..##.....",
  "......####......",
  "...##########...",
  "...##########...",
  ".......##.......",
  ".......##.......",
  ".......##.......",
  ".......##.......",
  ".......##.......",
  "......####......",
  "................",
  "................",
  "................",
}, L.rgb("9ef0c0"), L.rgb("2f8a5a"))

-- Hourglass: slows the Hand.
icon("icon_hourglass", {
  "................",
  "..############..",
  "...##########...",
  "....########....",
  ".....######.....",
  "......####......",
  ".......##.......",
  ".......##.......",
  "......####......",
  ".....######.....",
  "....########....",
  "...##########...",
  "..############..",
  "................",
  "................",
  "................",
}, L.rgb("e8d6a8"), gold)

print("ui art ok")
