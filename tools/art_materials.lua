-- Ready Chess Go: surface textures for pieces, props and the Hand (32 x 32).
--   ivory   your piece: old yellowed ivory with turned-wood rings
--   ebony   the black pieces: dark lacquer with a cold sheen down one side
--   iron    candelabras and lamp posts, flecked with rust
--   skin    the Hand: pale, mottled, creased
--   wax     candles, with drips
--   white   flat white, for glowing unlit things tinted by their material
local L = dofile(app.params["root"] .. "/tools/art_lib.lua")
local S = 32

-- Lathe-turned pieces map U around the piece and V down it, so horizontal
-- bands read as turning rings and vertical streaks as grain.
do
  local c = L.canvas(S, S)
  local base = L.rgb("cfc4aa")
  c:fill(function(x, y)
    local grain = L.vnoise(x * 4, y, 4, S * 4, 1) * 0.6 + L.vnoise(x, y, 8, S, 2) * 0.4
    local ring = ((y % 8) == 0) and 0.86 or 1.0
    local col = L.shade(base, (0.84 + grain * 0.22) * ring)
    return L.add(col, (L.hash(x, y, 3) - 0.5) * 6)
  end)
  c:save("ivory")
end

do
  local c = L.canvas(S, S)
  local base = L.rgb("1c1a21")
  c:fill(function(x, y)
    local sheen = math.max(0, 1 - math.abs(x - 9) / 5) * 0.55
    local grain = L.vnoise(x * 4, y, 4, S * 4, 11) * 0.35
    local ring = ((y % 8) == 0) and 0.7 or 1.0
    local col = L.shade(base, (0.85 + grain + sheen) * ring)
    if L.hash(x, y, 12) > 0.96 then col = L.add(col, 14) end
    return col
  end)
  c:save("ebony")
end

do
  local c = L.canvas(S, S)
  local base = L.rgb("2d2d34")
  local rust = L.rgb("51301f")
  c:fill(function(x, y)
    local col = L.shade(base, 0.8 + L.fbm(x, y, S, 21) * 0.4)
    local r = L.vnoise(x, y, 4, S, 22)
    if r > 0.62 then col = L.mix(col, rust, (r - 0.62) * 2.5) end
    return L.add(col, (L.hash(x, y, 23) - 0.5) * 8)
  end)
  c:save("iron")
end

do
  local c = L.canvas(S, S)
  local base = L.rgb("9c9288")
  local vein = L.rgb("6b5f68")
  c:fill(function(x, y)
    local col = L.shade(base, 0.86 + L.fbm(x, y, S, 31) * 0.24)
    local v = L.vnoise(x, y, 8, S, 32)
    if math.abs(v - 0.5) < 0.03 then col = L.mix(col, vein, 0.5) end
    return L.add(col, (L.hash(x, y, 33) - 0.5) * 7)
  end)
  -- knuckle creases
  for _, yy in ipairs({ 8, 9, 20 }) do
    for x = 4, S - 5 do
      if L.hash(x, yy, 34) > 0.35 then c:tint(x, yy, 0.78) end
    end
  end
  c:save("skin")
end

do
  local c = L.canvas(S, S)
  local base = L.rgb("aa9f86")
  c:fill(function(x, y)
    return L.add(L.shade(base, 0.88 + L.vnoise(x, y, 8, S, 41) * 0.2), (L.hash(x, y, 42) - 0.5) * 5)
  end)
  for d = 0, 4 do
    local x = math.floor(L.hash(d, 0, 43) * S)
    local len = 4 + math.floor(L.hash(d, 1, 43) * 10)
    for y = 0, len do c:tint(x, y, 1.08); c:tint(x + 1, y, 0.92) end
  end
  c:save("wax")
end

do
  local c = L.canvas(4, 4)
  c:fill(function() return L.rgb("ffffff") end)
  c:save("white")
end

-- Lava rock for the Infernal set: charcoal split by orange cracks
-- (psx_piece makes the orange glow and flow).
do
  local c = L.canvas(S, S)
  local coal = L.rgb("1d1715")
  local hot = L.rgb("ff6a1a")
  c:fill(function(x, y)
    return L.add(L.shade(coal, 0.8 + L.fbm(x, y, S, 51) * 0.5), (L.hash(x, y, 52) - 0.5) * 8)
  end)
  for v = 0, 4 do
    local x, y = 0, math.floor(L.hash(v, 1, 53) * S)
    for i = 1, S + 6 do
      c:wpx(x, y, L.mix(hot, L.rgb("ffc040"), L.hash(i, v, 54) * 0.5))
      local r = L.hash(i, v, 55)
      x = x + 1
      if r < 0.4 then y = y - 1 elseif r > 0.6 then y = y + 1 end
    end
  end
  c:save("lava")
end

print("material textures ok")
