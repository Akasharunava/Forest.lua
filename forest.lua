local forest = {}
wide = -0.5
resolution = 4
middle = 54
horizon = 280
drawList = {}
camLayer = 54
offset = 0

function queue(...)
  table.insert(drawList, { n = select("#", ...), id = #drawList + 1, ... })
end

local function dist(d)
  local layer, x, cx = d[3], d[4], d[13]
  local xPos = cx and x or x - (camera.x - x) * getSpeed(layer)
  return math.abs(camera.x - xPos)
end

function love.keypressed(key)
    if key == "up" then
        wide = wide + 0.1
    elseif key == "down" then
        wide = wide - 0.1
    end

end

function getSpeed(layer)
    return wide - layer * (wide / (middle))
end

function scale(layer)
    return 1 + getSpeed(layer)
end

function parallax(img, quad, layer, x, y, r, scalex, scaley, originx, originy, skewx, skewy, cx)
  local yi = horizon + layer * resolution
  local yPos = y * scale(layer)
  local xPos = cx and x or x - (camera.x - x) * getSpeed(layer)

  if quad then
    love.graphics.draw(img, quad, xPos, yi - yPos, r, scalex, scaley, originx, originy, skewx, skewy)
  else
    love.graphics.draw(img, xPos, yi - yPos, r, scalex, scaley, originx, originy, skewx, skewy)
  end
end

function plane(img, layer, x, y, z, s)
  local yi = horizon + layer * resolution
  local w = img:getWidth()
  local h = img:getHeight()
  local baseY = yi - (y * (1 + wide * (1 - layer / middle)))
  local secondY = yi - resolution -(y * (1 + wide * (1 - (layer - 1) / middle)))
  local thick = baseY - secondY
  local sliceH = h / z -- source image sliced into z pieces
  
  local scut = thick / sliceH -- scale the slice to fit the thickness of the plane
  
  for i = 0, z - 1 do
    local quad = love.graphics.newQuad(
      0,
      h - (i + 1) * sliceH,
      w,
      sliceH,
      w, h
    )

    local scalex = s * scale(layer - i) -- update scale for next sliced
    queue(img, quad, layer - i, x, y, 0, scalex, scut, w / 2, 0) 
  end
end

function d3d(img, layer, x, y, z, s)
  local startLayer = layer - z + 1
  for i = 0, z - 1 do
    local curLayer = startLayer + i
    local scaleu = s * scale(curLayer)
    queue(img, nil, curLayer, x, y, 0, scaleu, scaleu, img:getWidth() / 2, img:getHeight())
  end
end

function zdraw(img, layer, x, y, z, s, direction, trim) --tell in the video that ai will just mess up polishing stuff, but great for prototypes
  local distance = camera.x - x
  local depthConst = middle / math.abs(wide)
  local scaleu

  if direction == nil then
    scaleu = math.max(
    -180,
    distance / ((img:getWidth() * depthConst) / z)
  )
  elseif direction == true then
    scaleu = math.max(
    0,
    distance / ((img:getWidth() * depthConst) / z)
  )
  elseif direction == false then
    scaleu = math.min(
    0,
    distance / ((img:getWidth() * depthConst) / z)
  )
  end

  local w = img:getWidth()
  local h = img:getHeight()
  local sliceWidth = w / z

  
  local bottomY = horizon + layer * resolution

  local slices = {}

  for i = 0, z - 1 do
    slices[i + 1] = love.graphics.newQuad(
      i * sliceWidth,
      0,
      sliceWidth,
      h,
      w,
      h
    )
  end

  local baseX = x - (camera.x - x) * getSpeed(layer - z)

  for i = 1, z do
    local calc = scale(layer - i + 1)
    local scaleY = s * calc - (trim or 0) / h --ARHH I FINALLY FIXED IT, AI DIDNT HELP ME WITH THIS SHIT

    queue(
      img,
      slices[i],
      layer - i + 1,
      baseX + (i - 1) * sliceWidth * scaleu,
      y,
      0,
      scaleu,
      scaleY,
      w,
      h, nil, nil, 
      true
    )
  end
end

function draw(front, back, right, left, top, bottom, layer, x, y, z, scaleX, scaleY, pxX, pxY)
  local frontY = horizon + layer * resolution - y * (1 + wide * (1 - (layer) / middle))
  local backY = (horizon + (layer - z) * resolution) - y * (1 + wide * (1 - (layer - z) / middle))
  local w
  local h
  local face = front or back

  scaleX = scaleX or 1
  scaleY = scaleY or scaleX

  if pxX then
    w = pxX
  elseif face then
    w = face:getWidth()
  else
    w = 0
  end

  if pxY then
    h = pxY
  elseif pxX then
    h = pxX
  elseif face then
    h = face:getHeight()
  else
    h = 0
  end

  local trim = math.max(0, resolution + (y + h * scaleY) * wide / middle)
  local lx = x - w / 2 * scaleX
  local rx = x + w / 2 * scaleX

  if bottom then
    local bottomW = bottom:getWidth()
    plane(
      bottom, layer - 1,
      x, y, z,
      w / bottomW * scaleX
    )
  end

  if back then
    local backW = back:getWidth()
    local backH = back:getHeight()
    queue(
      back, nil, layer - z, 
      x, y, 0,
      w / backW * scaleX * scale(layer - z), 
      h / backH * scaleY * scale(layer - z), 
      backW/2, 
      backH, 
      0, 0
    )
  end

  local function drawLeft(t)
    if left then
      local leftH = left:getHeight()
      zdraw(
        left, layer, 
        x - w / 2 * scaleX, y, z, 
        h / leftH * scaleY, nil, t
      )
    end
  end

  local function drawRight(t)
    if right then
      local rightH = right:getHeight()
      zdraw(
        right, layer, 
        x + w / 2 * scaleX, y, z, 
        h / rightH * scaleY, nil, t
      )
    end
  end

  if front then
    if math.abs(lx - camera.x) > math.abs(rx - camera.x) then
      drawRight()
    else
      drawLeft()
    end
  else
    if math.abs(lx - camera.x) > math.abs(rx - camera.x) then
      drawLeft(trim)
      drawRight()
    else
      drawRight(trim)
      drawLeft()
    end
  end

  if top then
    local topW = top:getWidth()
    plane(
      top, layer,
      x, y + h * scaleY, z + 1,
      w / topW * scaleX
    )
  end

  if front then
    local frontW = front:getWidth()
    local frontH = front:getHeight()
    queue(
      front, nil, layer, 
      x, y, 0,
      w / frontW * scaleX * scale(layer), 
      h / frontH * scaleY * scale(layer), 
      frontW/2, 
      frontH, 
      0, 0
    )
  end

end

local slices = {}
function groundParallax(img, s, mirrorx, mirrory)
  s = s or 1
  local yPos = horizon
  local w = img:getWidth()
  local h = img:getHeight()
  local winWidth = love.graphics.getWidth()
  local winHeight = love.graphics.getHeight()
  local edge = 4 / s
  local num = math.max(1, math.floor(h /edge))

  for i = 0, num - 1 do
    local quad = love.graphics.newQuad(
      0,
      i * edge,
      w,
      edge,
      w, h
    )
    slices[i] = quad
  end
  
  local bottom = camera.y + winHeight / 2   -- bottom edge of what you see

  for i = 0, math.ceil((bottom - horizon) / resolution) do
    local period = (num - 1) * 2
    local index = (mirrory and period > 0) and (num - 1 - math.abs((i % period) - (num - 1))) or (i % num) --ping-pong (triangle wave) formula
    local o = mirrory and (i % period) - (num - 1) or 0
    local oy = 0
    local scaley = s * resolution / 4
    if mirrory and o and o > 0 then
      scaley = -scaley
      oy = edge
    end
    local scalex = s * scale(0 + i)
    local speed = getSpeed(0 + i)
    -- infinite tiling
    local tileW = w * scalex
    local xPos  = 0 - (camera.x - 0) * speed        -- center of copy n = 0
    local left  = camera.x - winWidth / 2
    local right = camera.x + winWidth / 2 
    local nStart = math.floor((left  - xPos) / tileW + 0.5)
    local nEnd   = math.floor((right - xPos) / tileW + 0.5)
    local currentScaleX = scalex
    if tileW >= 1 then
      for n = nStart, nEnd do
        local currentScaleX = (mirrorx and n % 2 ~= 0) and -scalex or scalex
        love.graphics.draw(img, slices[index], xPos + n * tileW, yPos, 0, currentScaleX, scaley, w / 2, oy)
      end
    end
    yPos = yPos + resolution
  end
end

function flush()
 table.sort(drawList, function(a, b)
    if a[3] ~= b[3] then
      return a[3] < b[3]          -- layer: low to high
    end
    local da, db = dist(a), dist(b)
    if da ~= db then
      return da > db              -- bigger first
    end
    return a.id < b.id            -- tie: keep queue order
  end)

  for i, d in ipairs(drawList) do
    parallax(unpack(d, 1, d.n))
  end
end

return forest