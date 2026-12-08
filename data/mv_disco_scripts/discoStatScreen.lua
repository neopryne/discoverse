local vter = mods.multiverse.vter
local lwl = mods.lightweight_lua
local lwui = mods.lightweight_user_interface
local dvsd = mods.discoVerseStaticDefinitions
local mde = mods.multiverseDiscoEngine

local MAIN_LAYER = "MOUSE_CONTROL_PRE"
local DISCO_TRAIT_RATIO = (368/512)
local imageHeight = 135
local imageWidth = imageHeight * DISCO_TRAIT_RATIO
local textHeight = 20

local mTraitBoxes = {}
local mGuiMode = 0 -- 1=stats, 2= crew, 0= normal
local COLOR_WHITE = Graphics.GL_Color(1, 1, 1, 1)

--TODO librarify the cursor code for making text boxes flip position near the edges of the screen, and add that here.
---------------------------------------UI------------------------------------------------
---Open issues: no sound
local function NOOP() end

local function statScreenToggle()
    if mGuiMode == 0 then
        mGuiMode = 1
    else
        mGuiMode = 0
    end
end

local function statScreenSwitch()
    if mGuiMode == 1 then
        mGuiMode = 2
    elseif mGuiMode == 2 then
        mGuiMode = 1
    end
end

lwl.safe_script.on_internal_event("disco stat window exit", Defines.InternalEvents.ON_KEY_DOWN, function(Key)
    --esc makes this 0
    if Key == 27 then
        if mGuiMode ~= 0 then
            mGuiMode = 0
            return Defines.Chain.PREEMPT
        end
    elseif Key == 9 then
        statScreenSwitch()
    end
end)

--todo this should probably be its own class.
local function inGame()
    local commandGui = Hyperspace.Global.GetInstance():GetCApp().gui
    return Hyperspace.ships(0) and (Hyperspace.ships(0).iCustomizeMode == 0) and not commandGui.menu_pause
end

local function statScreenVisibility()
    return inGame and mGuiMode == 1
end

local function crewScreenVisibility()
    return inGame and mGuiMode == 2
end

local function eitherScreenVisibility()
    return statScreenVisibility() or crewScreenVisibility()
end

local shipIcon = ""
local mDefaultShipIcon = Hyperspace.Resources:CreateImagePrimitiveString("map/map_icon_ship.png", 0, 0, 0, Graphics.GL_Color(1, 1, 1, 1), 1, false)
--local mDefaultShipIcon = Hyperspace.Resources:CreateImagePrimitiveString("d6_6.png", 0, 0, 0, Graphics.GL_Color(1, 1, 1, 1), 1, false)
local function traitBoxRender(textBox)
    if textBox.statSource then
        textBox.setText("       "..(math.floor(textBox.statSource.stat*100)/100)) --two decimal places
        if lwui.mHoveredObject == textBox then
            textBox.textColor = textBox.skillCategory.color
        else
            textBox.textColor = COLOR_WHITE
        end

        local baseId = textBox.statSource.species
        local fallbackId = textBox.statSource.race
        local animHolder = lwl.getCrewPortraitAnim(baseId, fallbackId)
        textBox.crewAnim = animHolder and animHolder.anim or nil
        local mask = textBox.maskFunction()
        Graphics.CSurface.GL_PushMatrix()
        
        if textBox.crewAnim then
            textBox.crewAnim.position = Hyperspace.Pointf(mask.getPos().x - 3, mask.getPos().y - 10)
            textBox.crewAnim:SetCurrentFrame(0)
            --Graphics.CSurface.GL_DrawRect(mask.getPos().x, mask.getPos().y, mask.width, mask.height, Graphics.GL_Color(.42, .61, .61, .6))
            textBox.crewAnim:OnRender(1, Graphics.GL_Color(1, 1, 1, 1), false)
        else --TODO render miniship icon
            Graphics.CSurface.GL_PushMatrix()
            Graphics.CSurface.GL_Translate(mask.getPos().x - 24, mask.getPos().y - 24, 0)
            Graphics.CSurface.GL_RenderPrimitive(mDefaultShipIcon)
            Graphics.CSurface.GL_PopMatrix()
        end
        Graphics.CSurface.GL_PopMatrix()
    else
        lwui.solidRectRenderFunction(Graphics.GL_Color(.8, .2, .2, .3))(textBox)
    end
end



--The render function of the containers is off.  Idk what's up with it.
local backgroundFilter = lwui.buildObject(0, 0, 1280, 720, eitherScreenVisibility, lwui.solidRectRenderFunction(Graphics.GL_Color(0, 0, .0, .5)))
local backgroundFilter2 = lwui.buildObject(0, 0, 1280, 720, eitherScreenVisibility, lwui.solidRectRenderFunction(Graphics.GL_Color(.303, .284, .055, .9)))
local backgroundFilter3 = lwui.buildObject(0, 0, 1280, 720, eitherScreenVisibility, lwui.solidRectRenderFunction(Graphics.GL_Color(.23, .097, .39, .55)))
lwui.addTopLevelObject(backgroundFilter, MAIN_LAYER)
lwui.addTopLevelObject(backgroundFilter2, MAIN_LAYER)
lwui.addTopLevelObject(backgroundFilter3, MAIN_LAYER)
local statRowsContainer = lwui.buildVerticalContainer(183, 9, 900, 1, statScreenVisibility, lwui.solidRectRenderFunction(Graphics.GL_Color(.024, .131, .292, .6)), {}, false, true, 0)
for _,category in ipairs(dvsd.TRAIT_CATEGORIES) do
    --The height of this row needs to be exactly right.
    local currentRow = lwui.buildHorizontalContainer(0, 0, 1, imageHeight + (textHeight * 2), statScreenVisibility, NOOP, {}, true, false, 15)
    local rowTitleText = lwui.buildFixedTextBox(0, 0, imageWidth, imageWidth,
        statScreenVisibility, NOOP, 30)
    rowTitleText.setText(category.name)
    rowTitleText.textColor = category.color
    currentRow.addObject(rowTitleText)
    for _,trait in pairs(dvsd.TRAIT_DEFINITIONS) do
        if trait.category == category then
            local traitContainer = lwui.buildVerticalContainer(0, 0, imageWidth, 1, statScreenVisibility, NOOP, {}, true, false, 0)
            traitContainer.addObject(lwui.buildObject(0, 0, imageWidth, imageHeight,
                statScreenVisibility, lwui.spriteRenderFunction("attributes/"..trait.definition.internalName..".png")))
            local traitNameBox = lwui.buildFixedTextBox(0, 0, imageWidth, textHeight,
                statScreenVisibility, NOOP, 30)
            traitNameBox.setText(trait.definition.name)
            traitNameBox.textColor = category.color
            local traitValueBox = lwui.buildFixedTextBox(0, 0, imageWidth, textHeight,
                statScreenVisibility, traitBoxRender, 30)
            traitValueBox.focusable = true
            traitValueBox.skillCategory = category
            --traitValue.textColor = category.color
            mTraitBoxes[trait.definition.internalName] = traitValueBox
            traitContainer.addObject(traitNameBox)
            traitContainer.addObject(traitValueBox)
            currentRow.addObject(traitContainer)
        end
    end
    statRowsContainer.addObject(currentRow)
end
lwui.addTopLevelObject(statRowsContainer, MAIN_LAYER)

lwl.safe_script.on_internal_event("disco stat box update", Defines.InternalEvents.ON_TICK, function()
    if not Hyperspace.ships(0) then return end

    if mGuiMode ~= 0 then
        --todo do this once per screen open.
        --Update boxes with the current values
        for key,box in pairs(mTraitBoxes) do
            local statSource = mde.getHighestStatSource(key)
            box.statSource = statSource
        end
    end
end)

local mRenderTooltip = false
local function tooltipVisibilityFunction()
    return mRenderTooltip
end

local mTooltipWindow = lwui.buildDynamicHeightTextBox(927, 25, 120, 90, tooltipVisibilityFunction, lwui.solidRectRenderFunction(Graphics.GL_Color(.1, .1, .1, .9)), 11)
mTooltipWindow.setText("oh yeah baby this rendered some text and it's really big yo dode")
lwui.addTopLevelObject(mTooltipWindow, "MOUSE_CONTROL_PRE")

local cursorOffsetX = 16
local cursorOffsetY = 14

lwl.safe_script.on_internal_event("disco_stat_hover_logic", Defines.InternalEvents.ON_TICK, function()
-- script.on_internal_event(Defines.InternalEvents.ON_TICK, function()
    if lwui.mHoveredObject then
        local statSource = lwui.mHoveredObject.statSource
        if statSource then
            mRenderTooltip = true
            local mousePos = Hyperspace.Mouse.position
            mTooltipWindow.x = mousePos.x + cursorOffsetX
            mTooltipWindow.y = mousePos.y + cursorOffsetY
            local crewId = statSource.crewId
            if crewId then
                mTooltipWindow.setText("From: "..lwl.getCrewById(statSource.crewId):GetLongName())
            else
                mTooltipWindow.setText("From: Your ship")
            end
        end
    else
        mRenderTooltip = false
    end
    end)
-----------Crew Screen--------------
--Actually I decided I didn't want this
--[[
local statScreen = lwui.buildObject(0, 0, 300, 400,
    statScreenVisibility, lwui.solidRectRenderFunction(Graphics.GL_Color(1, 1, 1, 1)))
lwui.addTopLevelObject(statScreen, "MOUSE_CONTROL_PRE")]]

local switchScreenButton = lwui.buildButton(1218, 585, 30, 30, --disco icon?
    eitherScreenVisibility, lwui.solidRectRenderFunction(Graphics.GL_Color(1, 0, 0, 1)), statScreenSwitch, NOOP)

local statScreenButtonIcons = {"d6_6.png", "d6_1.png"}
local function statScreenButtonIndex()
    if mGuiMode == 0 then
        return 1
    else
        return 2
    end
end
local statScreenButton = lwui.buildButton(1218, 625, 30, 30, --disco icon?  
    inGame, lwui.dynamicSpriteRenderFunction(statScreenButtonIcons, statScreenButtonIndex), statScreenToggle, NOOP)
--lwui.addTopLevelObject(switchScreenButton, MAIN_LAYER)
lwui.addTopLevelObject(statScreenButton, MAIN_LAYER)

--move higher to avoid conflict with ARS+ challenges soulreaper button.
script.on_internal_event(Defines.InternalEvents.JUMP_ARRIVE, function(shipManager)
    for player_weap in vter(Hyperspace.ships(0):GetWeaponList()) do
        if player_weap.blueprint.name:find("SOULREAPER") ~= nil then
            statScreenButton.y = 575
        end
    end
end)


--TODO add toggle for f22 dash sounds.
--hmm it would be nice to have a self-generating config...