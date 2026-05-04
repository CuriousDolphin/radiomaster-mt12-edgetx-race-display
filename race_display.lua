-- GT3 Dashboard MT12 (128x64) — EdgeTX, LCD bianco e nero
-- ST/TH: etichette sopra, barre a tutta larghezza.
-- Trim: indice = linea verticale interna (bordo 1px); a zero coincide col centro = barretta intera; gap barra↔%+d.

local startTime = 0
local running = false

local TRIM_VIS_MIN, TRIM_VIS_MAX = -99, 99
local CHAR_W = 5
local TRIM_LABEL_CHARS = 2
local TRIM_VAL_CHARS = 3
local TRIM_VAL_GAP = 4

local HEADER_H = 7
local FOOTER_H = 9

-- Verticale: recupero slack sopra footer (y≈55) per ST/TH label↔barra e switch↔trim
local LINE_H = 5
local ST_TH_LABEL_SKIP = 6
local SWITCH_TRIM_GAP = 3
local STEER_BAR_H = 6
local THROTTLE_BAR_H = 6
local TRIM_BAR_H = 6
local TRIM_ROW_GAP = 2

local FONT = SMLSIZE

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function pickSource(candidates)
    for i = 1, #candidates do
        local name = candidates[i]
        if getFieldInfo(name) ~= nil then
            return name
        end
    end
    return nil
end

local function getTrimValue(i)
    local fmIdx = select(1, getFlightMode())
    local fm = model.getFlightMode(fmIdx)
    if fm and fm.trimsValues then
        local v = fm.trimsValues[i]
        if type(v) == "number" then
            return v
        end
    end
    return 0
end

local function switch3(prefix)
    local u = getSwitchIndex(prefix .. CHAR_UP)
    local m = getSwitchIndex(prefix .. "-")
    local d = getSwitchIndex(prefix .. CHAR_DOWN)
    if u and getSwitchValue(u) then return "+" end
    if d and getSwitchValue(d) then return "-" end
    if m and getSwitchValue(m) then return "0" end
    local key = string.lower(string.sub(prefix, 1, 2))
    local v = getValue(key) or 0
    if v > 300 then return "+"
    elseif v < -300 then return "-"
    else return "0" end
end

local function switch2(prefix)
    local u = getSwitchIndex(prefix .. CHAR_UP)
    local d = getSwitchIndex(prefix .. CHAR_DOWN)
    if u and getSwitchValue(u) then return "1" end
    if d and getSwitchValue(d) then return "2" end
    local key = string.lower(string.sub(prefix, 1, 2))
    local v = getValue(key) or 0
    if v > 300 then return "1"
    elseif v < -300 then return "2"
    else return "-" end
end

local function drawSteerDual(x, y, w, h, steer, max_pct)
    local rect_y = clamp(math.floor(y), 0, 63)
    local rect_h = clamp(math.floor(h), 1, 63)
    local x0 = clamp(x, 0, 127)
    w = clamp(w, 1, 128)
    local x1 = x0 + w - 1

    local cx = x0 + math.floor(w / 2)
    local half = math.floor(w / 2)
    local maxHalf = math.floor(half * clamp(max_pct, 0, 100) / 100)
    maxHalf = clamp(maxHalf, 0, half)

    lcd.drawRectangle(x0, rect_y, w, rect_h)

    local ext = math.floor(math.abs(steer) / 1024 * half)
    ext = clamp(ext, 0, half)
    if steer < 0 and ext > 0 then
        lcd.drawFilledRectangle(cx - ext, rect_y, ext, rect_h)
    elseif steer > 0 and ext > 0 then
        lcd.drawFilledRectangle(cx, rect_y, ext, rect_h)
    end

    if maxHalf > 0 then
        local xl = clamp(cx - maxHalf, x0, x1)
        local xr = clamp(cx + maxHalf, x0, x1)
        local y1 = clamp(rect_y - 1, 0, 63)
        local y2 = clamp(rect_y + rect_h + 1, 0, 63)
        lcd.drawLine(xl, y1, xl, y2, SOLID, 0)
        lcd.drawLine(xr, y1, xr, y2, SOLID, 0)
    end
end

local function drawThrottle(x, y, w, h, value, cap_pct)
    local cap_w = clamp(math.floor(w * cap_pct / 100), 0, w)
    local fill = clamp(math.floor(math.max(0, value) * w / 1024), 0, w)
    local rect_y = clamp(math.floor(y), 0, 63)
    local rect_h = clamp(math.floor(h), 1, 63)
    local x0 = clamp(x, 0, 127)

    lcd.drawRectangle(x0, rect_y, w, rect_h)
    lcd.drawFilledRectangle(x0, rect_y, math.min(fill, cap_w), rect_h)

    if cap_w > 0 and cap_w <= w then
        local cx = clamp(x0 + cap_w, 0, 127)
        local y1 = clamp(rect_y - 1, 0, 63)
        local y2 = clamp(rect_y + rect_h + 1, 0, 63)
        lcd.drawLine(cx, y1, cx, y2, SOLID, 0)
    end
end

--- Mezza colonna trim: riempimento da centro; indice = linea 1px nell'interno (bordo rettangolo 1px). A zero = barra piena al centro.
local function drawTrimRow(x_col, y, label, val, colW)
    local d = clamp(val, TRIM_VIS_MIN, TRIM_VIS_MAX)
    local valStr = string.format("%+d", d)
    local rightX = x_col + colW - 1

    lcd.drawText(x_col, y, label, FONT)
    lcd.drawText(rightX, y, valStr, FONT + RIGHT)

    local bx = x_col + TRIM_LABEL_CHARS * CHAR_W
    local barRight = x_col + colW - 1 - (TRIM_VAL_CHARS * CHAR_W + TRIM_VAL_GAP)
    local bw = barRight - bx + 1
    if bw < 4 then
        return
    end
    if bx + bw - 1 > 127 then
        bw = 128 - bx
    end
    if bw < 4 then
        return
    end

    local bh = TRIM_BAR_H
    lcd.drawRectangle(bx, y, bw, bh)

    local mid = bx + math.floor(bw / 2)
    local half = math.floor(bw / 2)
    local ext = clamp(math.floor(math.abs(d) / 99 * half), 0, half)
    if d < 0 and ext > 0 then
        lcd.drawFilledRectangle(mid - ext, y, ext, bh)
    elseif d > 0 and ext > 0 then
        lcd.drawFilledRectangle(mid, y, ext, bh)
    end

    local xi0 = bx + 1
    local xi1 = bx + bw - 2
    local yi0 = y + 1
    local yi1 = y + bh - 2
    if yi1 >= yi0 and xi1 >= xi0 then
        local cx = mid
        if d < 0 then
            cx = mid - ext
        elseif d > 0 then
            cx = mid + ext
        end
        cx = clamp(cx, xi0, xi1)
        lcd.drawLine(cx, yi0, cx, yi1, SOLID, 0)
    end
end

local function drawHeaderBar()
    if FORCE then
        lcd.drawFilledRectangle(0, 0, 128, HEADER_H, FORCE)
    else
        lcd.drawFilledRectangle(0, 0, 128, HEADER_H)
    end
end

local function drawFooterBar()
    local fy = 64 - FOOTER_H
    if FORCE then
        lcd.drawFilledRectangle(0, fy, 128, FOOTER_H, FORCE)
    else
        lcd.drawFilledRectangle(0, fy, 128, FOOTER_H)
    end
end

local function run(event)
    lcd.clear()

    local info = model.getInfo()
    local modelName = (info and info.name) or "MODEL"
    if #modelName > 10 then
        modelName = string.sub(modelName, 1, 10)
    end

    local steer = getValue("ch1") or 0
    local thr = getValue("ch2") or 0
    local s1 = getValue("s1") or 0
    local s2 = getValue("s2") or 0

    local steer_pct = math.floor(steer * 100 / 1024)
    local thr_disp = math.floor(thr * 100 / 1024)
    local cap = math.floor((s1 + 1024) * 100 / 2048)
    local steer_max = math.floor((s2 + 1024) * 100 / 2048)

    local rssiName = pickSource({
        "RSSI", "1RSS", "2RSS", "RQly", "RFMD", "TRSS",
    })
    local rssi = rssiName and (getValue(rssiName) or 0) or 0
    if type(rssi) == "number" and rssi ~= rssi then rssi = 0 end
    if type(rssi) == "number" then
        rssi = math.floor(rssi + 0.5)
    else
        rssi = 0
    end

    local vbatStr = ""
    if getFieldInfo("tx-voltage") ~= nil then
        vbatStr = string.format(" %.1fV", getValue("tx-voltage") or 0)
    end

    local sf = getValue("sf") or 0
    if sf > 500 and not running then
        startTime = getTime()
        running = true
    elseif sf < 500 and running then
        running = false
    end

    local elapsed = running and (getTime() - startTime) / 100 or 0
    local tmin = math.floor(elapsed / 60)
    local tsec = math.floor(elapsed % 60)
    local timerStr = string.format("%02d:%02d", tmin, tsec)

    local dt = getDateTime()
    local clock = string.format("%02d:%02d", dt.hour, dt.min)

    local y = HEADER_H
    lcd.drawText(0, y, "ST: " .. steer_pct .. "%", FONT)
    lcd.drawText(127, y, "MAX " .. steer_max, FONT + RIGHT)
    y = y + ST_TH_LABEL_SKIP
    drawSteerDual(0, y, 128, STEER_BAR_H, steer, steer_max)
    y = y + STEER_BAR_H

    lcd.drawText(0, y, "TH: " .. thr_disp .. "%", FONT)
    lcd.drawText(127, y, "MAX " .. cap, FONT + RIGHT)
    y = y + ST_TH_LABEL_SKIP
    drawThrottle(0, y, 128, THROTTLE_BAR_H, thr, cap)
    y = y + THROTTLE_BAR_H

    lcd.drawText(0, y,
        "SA" .. switch3("SA") .. " SB" .. switch2("SB") .. " SC" .. switch2("SC"),
        FONT)
    y = y + LINE_H + SWITCH_TRIM_GAP

    local colW = 64
    local trimRowH = TRIM_BAR_H + TRIM_ROW_GAP
    drawTrimRow(0, y, "TS", getTrimValue(1), colW)
    drawTrimRow(64, y, "TT", getTrimValue(2), colW)
    y = y + trimRowH

    drawTrimRow(0, y, "T3", getTrimValue(3), colW)
    drawTrimRow(64, y, "T4", getTrimValue(4), colW)

    local line = timerStr .. " " .. clock
    local x = math.floor((128 - (#line * 5)) / 2)
    if x < 0 then x = 0 end

    drawHeaderBar()
    lcd.drawText(0, 0, modelName, FONT + INVERS)
    lcd.drawText(127, 0, "R" .. tostring(rssi) .. vbatStr, FONT + INVERS + RIGHT)

    drawFooterBar()
    lcd.drawText(x, 64 - FOOTER_H + 1, line, FONT + INVERS)

    return 0
end

return { run=run }
