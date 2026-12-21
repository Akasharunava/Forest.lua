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
    if key == "w" then
        resolution = resolution + 0.5
    elseif key == "s" then
        resolution = resolution - 0.5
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
  local startLayer = layer - z + 1
  local yi = horizon + startLayer * resolution
  for i = 0, z - 1 do
    local curLayer = startLayer + i
    local yPos = y * scale(curLayer)
    local scaleu = s * scale(curLayer)
    drawParallax(img, curLayer, x, yi - yPos, scaleu, scaleu, img:getWidth() / 2, img:getHeight())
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
    runOnce = false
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

local currentScene = {}

local function distToCameraX(obj)
    local minX = obj.minX or obj.x
    local maxX = obj.maxX or obj.x
    if camera.x < minX then
        return minX - camera.x
    elseif camera.x > maxX then
        return camera.x - maxX
    end
    return 0
end

local function shouldDrawBefore(a, b)
    local aFront, aBack = a.maxL, a.minL -- layer, layer - z
    local bFront, bBack = b.maxL, b.minL -- layer, layer - z

    -- 1. Depth [layer - z, layer]: if 'a' is completely behind 'b', draw 'a' first
    if aFront <= bBack then
        return true
    end
    if bFront <= aBack then
        return false
    end

    -- Check if 'a' and 'b' share the same horizontal [minX, maxX] space
    local aMinX, aMaxX = a.minX or a.x, a.maxX or a.x
    local bMinX, bMaxX = b.minX or b.x, b.maxX or b.x
    local xOverlaps = (aMaxX > bMinX) and (bMaxX > aMinX)

    -- 2. If they are stacked in the same X column, bigger y draws on top
    if xOverlaps and a.y ~= b.y then
        return a.y < b.y
    end

    -- 3. Otherwise (side-by-side in X, or same y), closer edge to camera.x draws on top
    local distA = distToCameraX(a)
    local distB = distToCameraX(b)
    if distA ~= distB then
        return distA > distB
    end

    -- 4. Tie-breakers
    if a.y ~= b.y then
        return a.y < b.y
    end
    return aFront < bFront
end


function forest.setScene(scene)
    currentScene = scene
end

function forest.render(scene)
    -- Replaces table.sort(scene, sortScene) safely
    for i = 2, #scene do
        local item = scene[i]
        local j = i - 1
        while j >= 1 and shouldDrawBefore(item, scene[j]) do
            scene[j + 1] = scene[j]
            j = j - 1
        end
        scene[j + 1] = item
    end

    for i = 1, #scene do
        local item = scene[i]
        item.fn(unpack(item.args, 1, item.n))
    end
end

function forest.Scenedraw()
    forest.render(currentScene)
end

return forest
