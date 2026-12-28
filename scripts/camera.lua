local time = 0

function onUpdate(elapsed)
    time = time + elapsed

    camX = math.sin(time * 2) * 15
    camY = math.cos(time * 2) * 8

    camAngle = math.sin(time * 1.5) * 3
end
