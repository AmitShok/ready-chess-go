-- Ready Chess Go: shared helpers for the pixel-art textures.
-- Every script builds a real .aseprite master in assets/source/ and exports
-- the PNG the game loads from assets/textures/. Drawing is deterministic
-- (fixed-seed hash noise) so re-running a script reproduces the same art.
--   aseprite -b --script-param root=<project> --script tools/<script>.lua

local M = {}

M.root = app.params["root"] or "."

-- Colours are plain {r, g, b, a} tables so they can be mixed before drawing.
function M.rgb(h, a)
  return {
    r = tonumber(h:sub(1, 2), 16),
    g = tonumber(h:sub(3, 4), 16),
    b = tonumber(h:sub(5, 6), 16),
    a = a or 255,
  }
end

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end
M.clamp = clamp

function M.mix(c1, c2, t)
  t = clamp(t, 0, 1)
  return {
    r = c1.r + (c2.r - c1.r) * t,
    g = c1.g + (c2.g - c1.g) * t,
    b = c1.b + (c2.b - c1.b) * t,
    a = (c1.a or 255) + ((c2.a or 255) - (c1.a or 255)) * t,
  }
end

function M.shade(c, k)
  return { r = c.r * k, g = c.g * k, b = c.b * k, a = c.a or 255 }
end

function M.add(c, v)
  return { r = c.r + v, g = c.g + v, b = c.b + v, a = c.a or 255 }
end

-- Integer hash -> [0, 1). Same inputs always give the same value.
function M.hash(x, y, s)
  local h = (math.floor(x) * 374761393 + math.floor(y) * 668265263 + (s or 0) * 1442695041) & 0xffffffff
  h = ((h ~ (h >> 13)) * 1274126177) & 0xffffffff
  h = h ~ (h >> 16)
  return (h & 0xffff) / 65536
end

-- Tileable value noise: `cell` pixels per lattice cell, wraps every `size` pixels.
function M.vnoise(x, y, cell, size, seed)
  local period = math.max(1, math.floor(size / cell))
  local gx, gy = x / cell, y / cell
  local x0, y0 = math.floor(gx), math.floor(gy)
  local fx, fy = gx - x0, gy - y0
  fx = fx * fx * (3 - 2 * fx)
  fy = fy * fy * (3 - 2 * fy)
  local function h(ix, iy) return M.hash(ix % period, iy % period, seed) end
  local a = h(x0, y0) + (h(x0 + 1, y0) - h(x0, y0)) * fx
  local b = h(x0, y0 + 1) + (h(x0 + 1, y0 + 1) - h(x0, y0 + 1)) * fx
  return a + (b - a) * fy
end

-- Two octaves of tileable noise, roughly 0..1.
function M.fbm(x, y, size, seed)
  return M.vnoise(x, y, size / 4, size, seed) * 0.65 + M.vnoise(x, y, size / 8, size, seed + 7) * 0.35
end

local Canvas = {}
Canvas.__index = Canvas

function M.canvas(w, h)
  local spr = Sprite(w, h, ColorMode.RGB)
  return setmetatable({ spr = spr, img = spr.cels[1].image, w = w, h = h }, Canvas)
end

function Canvas:px(x, y, c)
  x = math.floor(x); y = math.floor(y)
  if x < 0 or y < 0 or x >= self.w or y >= self.h then return end
  self.img:drawPixel(x, y, app.pixelColor.rgba(
    math.floor(clamp(c.r, 0, 255) + 0.5),
    math.floor(clamp(c.g, 0, 255) + 0.5),
    math.floor(clamp(c.b, 0, 255) + 0.5),
    math.floor(clamp(c.a or 255, 0, 255) + 0.5)))
end

-- Wrapping pixel, for features that cross the edge of a tiling texture.
function Canvas:wpx(x, y, c)
  self:px(math.floor(x) % self.w, math.floor(y) % self.h, c)
end

function Canvas:get(x, y)
  x = math.floor(x) % self.w; y = math.floor(y) % self.h
  local v = self.img:getPixel(x, y)
  return {
    r = app.pixelColor.rgbaR(v), g = app.pixelColor.rgbaG(v),
    b = app.pixelColor.rgbaB(v), a = app.pixelColor.rgbaA(v),
  }
end

function Canvas:rect(x, y, w, h, c)
  for yy = y, y + h - 1 do
    for xx = x, x + w - 1 do self:px(xx, yy, c) end
  end
end

-- Darken (k < 1) or lighten (k > 1) a pixel that is already drawn.
function Canvas:tint(x, y, k)
  local c = self:get(x, y)
  self:wpx(x, y, M.shade(c, k))
end

-- A wandering crack / vein: a random walk that darkens what it crosses.
function Canvas:vein(x, y, steps, k, seed, dx)
  for i = 1, steps do
    self:tint(x, y, k)
    local r = M.hash(i, x * 7 + y, seed)
    x = x + (dx or 1)
    if r < 0.33 then y = y - 1 elseif r > 0.66 then y = y + 1 end
  end
end

-- Bevel: light top/left edge, dark bottom/right edge (stone and wood tiles).
function Canvas:bevel(hi, lo)
  for i = 0, self.w - 1 do
    self:tint(i, 0, hi); self:tint(0, i, hi)
    self:tint(i, self.h - 1, lo); self:tint(self.w - 1, i, lo)
  end
end

-- Draws an ASCII mask ('#' = fill) at (ox, oy) scaled by `s`, filled by fn(x, y).
function Canvas:mask(rows, ox, oy, s, fn)
  for j, line in ipairs(rows) do
    for i = 1, #line do
      if line:sub(i, i) == "#" then
        for yy = 0, s - 1 do
          for xx = 0, s - 1 do
            local x, y = ox + (i - 1) * s + xx, oy + (j - 1) * s + yy
            self:px(x, y, fn(x, y))
          end
        end
      end
    end
  end
end

-- Outlines every transparent pixel next to an opaque one.
function Canvas:outline(c)
  local marks = {}
  for y = 0, self.h - 1 do
    for x = 0, self.w - 1 do
      if app.pixelColor.rgbaA(self.img:getPixel(x, y)) == 0 then
        for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
          local nx, ny = x + d[1], y + d[2]
          if nx >= 0 and ny >= 0 and nx < self.w and ny < self.h
            and app.pixelColor.rgbaA(self.img:getPixel(nx, ny)) > 0 then
            marks[#marks + 1] = { x, y }
            break
          end
        end
      end
    end
  end
  for _, m in ipairs(marks) do self:px(m[1], m[2], c) end
end

function Canvas:fill(fn)
  for y = 0, self.h - 1 do
    for x = 0, self.w - 1 do self:px(x, y, fn(x, y)) end
  end
end

-- Saves the editable master and exports the runtime PNG.
function Canvas:save(name)
  local sep = package.config:sub(1, 1)
  local src = M.root .. sep .. "assets" .. sep .. "source" .. sep .. name .. ".aseprite"
  local png = M.root .. sep .. "assets" .. sep .. "textures" .. sep .. name .. ".png"
  self.spr:saveAs(src)
  self.spr:saveCopyAs(png)
  self.spr:close()
end

return M
