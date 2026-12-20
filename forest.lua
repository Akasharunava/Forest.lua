local forest = {}
local wide = -0.5
local resolution = 4
local middle = 54
local horizon = 280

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

function drawParallax(img, layer, x, y, scale, scaley, originx, originy, skewx, skewy)
    local speed = getSpeed(layer)
    x = x - (camera.x - x) * speed
    love.graphics.draw(img, x, y, 0, scale, scaley, originx, originy, skewx, skewy)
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
    local speed = getSpeed(layer - i)
    local xPos = x - (camera.x - x) * speed
    local yPos = y * scale(layer - i)
    love.graphics.draw(img, quad, xPos, yi - yPos, 0, scalex, scut, w / 2, 0) 
    yi = yi - resolution
   
    
  end
end

function d3d(img, layer, x, y, z, s)
  local yi = horizon + layer * resolution
  for i = 1, z do
    local yPos = y * scale(layer + i - 1)
    local scaleu = s * scale(layer + i - 1)
    drawParallax(img, layer + i - 1, x, yi - yPos, scaleu, scaleu, img:getWidth()/2, img:getHeight())
    yi = yi + resolution
  end
end

function zdraw(img, layer, x, y, z, s, direction) --tell in the video that ai will just mess up polishing stuff, but great for prototypes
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
    local scaleY = s * calc --ARHH I FINALLY FIXED IT, AI DIDNT HELP ME WITH THIS SHIT
    local yPos = y * calc

    love.graphics.draw(
      img,
      slices[i],
      baseX + (i - 1) * sliceWidth * scaleu,
      bottomY - yPos,
      0,
      scaleu,
      scaleY,
      w,
      h
    )

    

    bottomY = bottomY - resolution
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
    drawParallax(
      back, layer - z, 
      x, backY, 
      w / backW * scaleX * scale(layer - z), 
      h / backH * scaleY * scale(layer - z), 
      backW/2, 
      backH, 
      0, 0
    )
  end

  function drawLeft()
    if left then
      local leftH = left:getHeight()
      zdraw(
        left, layer, 
        x - w / 2 * scaleX, y, z, 
        h / leftH * scaleY
      )
    end
  end

  function drawRight()
    if right then
      local rightH = right:getHeight()
      zdraw(
        right, layer, 
        x + w / 2 * scaleX, y, z, 
        h / rightH * scaleY
      )
    end
  end

  if math.abs(lx - camera.x) > math.abs(rx - camera.x) then
    drawLeft()
    drawRight()
  else
    drawRight()
    drawLeft()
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
    drawParallax(
      front, layer, 
      x, frontY, 
      w / frontW * scaleX * scale(layer), 
      h / frontH * scaleY * scale(layer), 
      frontW/2, 
      frontH, 
      0, 0
    )
  end

end

local runOnce = false
local slices = {}
function groundParalax(img, s, mirrorx, mirrory)  --FIX HERE
  s = s or 1
  local yPos = horizon
  local w = img:getWidth()
  local h = img:getHeight()
  local winWidth = love.graphics.getWidth()
  local winHeight = love.graphics.getHeight()
  local num = math.max(1, math.floor(h * s / resolution))
  local edge = resolution / s
  
  if not runOnce then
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
    runOnce = true
  end

  for i = 0, winHeight / resolution - 1 do
    local period = (num - 1) * 2
    local index = (mirrory and period > 0) and (num - 1 - math.abs((i % period) - (num - 1))) or (i % num) --ping-pong (triangle wave) formula
    local o = mirrory and (i % period) - (num - 1) or 0
    local oy = 0
    local scaley = s
    if mirrory and o and o > 0 then
      scaley = -s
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

local groundCache = {}
local designH = 600   -- set this to your window height in conf.lua, where "bottom = scale s" should be

function groundP(img, s, mirrorx, mirrory, fit)
  s = s or 1
  local w, h = img:getWidth(), img:getHeight()
  local sw, sh = love.graphics.getDimensions()

  if fit then s = s * (sh / designH) end     -- optional: ground follows window size (objects won't)

  img:setWrap("repeat", mirrory and "mirroredrepeat" or "repeat")

  -- fixed reference: independent of the current window size
  local refLayer = math.ceil((designH - horizon) / resolution)
  local refScale = scale(refLayer)
  if refScale <= 0 then return end

  local bottomWorld = camera.y + sh / 2
  local N = math.max(1, math.ceil((bottomWorld - horizon) / resolution) + 1)

  local quads = groundCache[img]
  if not quads then
    quads = {}
    groundCache[img] = quads
  end

  local top, rows = {}, {}
  local acc = h
  for k = refLayer, 0, -1 do
    rows[k] = resolution / (s * scale(k) / refScale)
    acc = acc - rows[k]
    top[k] = acc
  end
  acc = h
  for k = refLayer + 1, N - 1 do
    rows[k] = resolution / (s * scale(k) / refScale)
    top[k] = acc
    acc = acc + rows[k]
  end

  local left  = camera.x - sw / 2
  local right = camera.x + sw / 2

  for k = 0, N - 1 do
    local sx = s * scale(k) / refScale
    local tileW = w * sx

    if tileW >= 1 then
      local xi = -camera.x * getSpeed(k)
      local y = horizon + k * resolution
      quads[k] = quads[k] or love.graphics.newQuad(0, 0, w, h, w, h)
      quads[k]:setViewport(0, top[k], w, rows[k], w, h)

      local nStart = math.floor((left  - xi) / tileW + 0.5)
      local nEnd   = math.floor((right - xi) / tileW + 0.5)
      for n = nStart, nEnd do
        local flip = (mirrorx and n % 2 ~= 0) and -sx or sx
        love.graphics.draw(img, quads[k], xi + n * tileW, y, 0, flip, sx, w / 2, 0)
      end
    end
  end
end
function forest.draw()
  print("Forest Draw")
end

return forest