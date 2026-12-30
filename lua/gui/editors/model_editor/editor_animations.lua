-- SPDX-FileCopyrightText: (c) 2022 Silverlan <opensource@pragma-engine.com>
-- SPDX-License-Identifier: MIT

local c = util.register_class("gui.WIModelEditorAnimations", gui.Base, gui.WIModelEditorPanel)
local MARGIN_OFFSET = 20

local ANIMATION_COLUMNS = { { text = "name" } }
local EVENT_COLUMNS = {
	{ text = "frame", width = 60, right = true },
	{ text = "type" },
	{ text = "arguments" },
}
local BLEND_COLUMNS = {
	{ text = "animation" },
	{ text = "mde_transition", width = 90, right = true },
}

local flagList
local function get_flags()
	flagList = flagList or {
		{ id = "loop", text = "mde_anim_flag_loop", desc = "mde_anim_flag_loop_desc", flag = Animation.FLAG_LOOP },
		{ id = "no_repeat", text = "mde_anim_flag_no_repeat", desc = "mde_anim_flag_no_repeat_desc", flag = Animation.FLAG_NOREPEAT },
		{ id = "move_x", text = "mde_anim_flag_move_x", desc = "mde_anim_flag_move_x_desc", flag = Animation.FLAG_MOVEX },
		{ id = "move_z", text = "mde_anim_flag_move_z", desc = "mde_anim_flag_move_z_desc", flag = Animation.FLAG_MOVEZ },
		{ id = "autoplay", text = "mde_anim_flag_autoplay", desc = "mde_anim_flag_autoplay_desc", flag = Animation.FLAG_AUTOPLAY },
		{ id = "gesture", text = "mde_anim_flag_gesture", desc = "mde_anim_flag_gesture_desc", flag = Animation.FLAG_GESTURE },
	}
	return flagList
end

function gui.WIModelEditorAnimations:__init()
	gui.Base.__init(self)
	gui.WIModelEditorPanel.__init(self)
end
function gui.WIModelEditorAnimations:InitializeEvents(pTab)
	local scroll, content = self:CreateScrollContent(pTab)
	self.m_pEvents = self:CreateTable(content, EVENT_COLUMNS, "model-editor__table")

	local form = self:CreateControls(content)
	self.m_eventForm = form
	self.m_pEventFrameSlider = self:AddSliderRow(form, locale.get_text("frame"), "event_frame", 0, 100, 0, function(pSlider, value)
		if self:IsValid() == false or util.is_valid(self.m_pFrameSlider) == false then
			return
		end
		self.m_pFrameSlider:SetValue(value)
	end)
	self.m_pType = self:AddDropDown(form, locale.get_text("type"), "event_type", function() end)
	if self.m_pType.SetEditable then
		self.m_pType:SetEditable(true)
	end
	local types = {
		{ "mde_ae_emit_sound", Animation.EVENT_EMITSOUND },
		{ "mde_ae_left_footstep", Animation.EVENT_FOOTSTEP_LEFT },
		{ "mde_ae_right_footstep", Animation.EVENT_FOOTSTEP_RIGHT },
	}
	for i, t in ipairs(types) do
		self.m_pType:AddOption(locale.get_text(t[1]))
		self.m_pType:SetOptionValue(i - 1, tostring(t[2]))
	end
	self.m_pArguments = self:AddText(form, locale.get_text("arguments"), "event_arguments")

	local row = gui.create_hbox(content):AddStyleClass("model-editor__button-row")
	self.m_eventButtons = row
	local btAdd = gui.create("pfm_button", row)
	btAdd:SetText(locale.get_text("mde_add_event"))
	btAdd:AddCallback("OnPressed", function() self:AddEvent() end)
	local btApply = gui.create("pfm_button", row)
	btApply:SetText(locale.get_text("apply_changes"))
	btApply:AddCallback("OnPressed", function() self:ApplyEvent() end)
	local btRemove = gui.create("pfm_button", row)
	btRemove:SetText(locale.get_text("mde_remove_event"))
	btRemove:AddCallback("OnPressed", function() self:RemoveEvent() end)
end
function gui.WIModelEditorAnimations:GetEventArguments()
	return string.split(self.m_pArguments:GetText(), ",")
end
function gui.WIModelEditorAnimations:AddEvent()
	local anim = self:GetSelectedAnimation()
	if anim == nil then
		return
	end
	local evType = tonumber(self.m_pType:GetValue()) or tonumber(self.m_pType:GetText())
	if evType == nil then
		return
	end
	anim:AddEvent(self.m_pEventFrameSlider:GetValue(), evType, self:GetEventArguments())
	self:ReloadEvents()
end
function gui.WIModelEditorAnimations:ApplyEvent()
	local anim = self:GetSelectedAnimation()
	local pRow = self.m_pEvents:GetFirstSelectedRow()
	if anim == nil or util.is_valid(pRow) == false or self.m_selectedEventIdx == nil then
		return
	end
	local evType = tonumber(self.m_pType:GetText()) or tonumber(self.m_pType:GetValue())
	if evType == nil then
		return
	end
	anim:RemoveEvent(tonumber(pRow:GetValue(0)), self.m_selectedEventIdx)
	anim:AddEvent(self.m_pEventFrameSlider:GetValue(), evType, self:GetEventArguments())
	self:ReloadEvents()
end
function gui.WIModelEditorAnimations:RemoveEvent()
	local anim = self:GetSelectedAnimation()
	local pRow = self.m_pEvents:GetFirstSelectedRow()
	if anim == nil or util.is_valid(pRow) == false or self.m_selectedEventIdx == nil then
		return
	end
	anim:RemoveEvent(tonumber(pRow:GetValue(0)), self.m_selectedEventIdx)
	self:ReloadEvents()
end
function gui.WIModelEditorAnimations:InitializeBlendControllers(pTab)
	local scroll, content = self:CreateScrollContent(pTab)
	self.m_pBlendControllers = self:CreateTable(content, BLEND_COLUMNS, "model-editor__table")

	local form = self:CreateControls(content)
	self.m_blendForm = form
	self.m_pBlendController = self:AddText(form, locale.get_text("mde_blend_controller"), "blend_controller")
	if self.m_pBlendController.SetEnabled then
		self.m_pBlendController:SetEnabled(false) -- TODO: Not implemented yet
	end
end
function gui.WIModelEditorAnimations:InitializeAnimation(pTab)
	local scroll, content = self:CreateScrollContent(pTab)

	local filterControls = self:CreateControls(content)
	local filter = self:AddText(filterControls, locale.get_text("mde_filter"), "filter")
	filter:AddCallback("OnTextChanged", function(el) self:FilterAnimations(el:GetText()) end)

	self.m_pAnimations = self:CreateTable(content, ANIMATION_COLUMNS, "model-editor__table")
	self.m_pAnimations:SetName("animations")

	-- Flags
	local flagMenu = self:CreateControls(content):AddStyleClass("model-editor__form--toggles")
	self.m_flagMenu = flagMenu
	self.m_flagControls = {}
	for _, f in ipairs(get_flags()) do
		local ctrl = self:AddToggle(flagMenu, locale.get_text(f.text), f.id, false, function(el, checked)
			if self.m_bSyncing then
				return
			end
			local anim = self:GetSelectedAnimation()
			if anim == nil then
				return
			end
			if checked then
				anim:AddFlags(f.flag)
			else
				anim:RemoveFlags(f.flag)
			end
			if f.id == "autoplay" and checked then
				self.m_flagControls.gesture:SetChecked(true) -- autoplay implies gesture
			end
		end)
		ctrl:SetTooltip(locale.get_text(f.desc))
		self.m_flagControls[f.id] = ctrl
	end

	-- Activity, weight, FPS
	local form = self:CreateControls(content)
	self.m_animForm = form
	self.m_pActivity = self:AddDropDown(form, locale.get_text("mde_activity"), "activity", function(dm, idx)
		if self.m_bSyncing then
			return
		end
		local anim = self:GetSelectedAnimation()
		if anim ~= nil then
			anim:SetActivity(tonumber(dm:GetOptionValue(idx)))
		end
	end)
	local names = {}
	for _, name in pairs(Animation.GetActivityEnums()) do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in ipairs(names) do
		self.m_pActivity:AddOption(name)
		self.m_pActivity:SetOptionValue(self.m_pActivity:GetOptionCount() - 1, tostring(Animation[name]))
	end

	self.m_pActivityWeight = self:AddNumeric(form, locale.get_text("mde_activity_weight"), "activity_weight", -1, 50)
	self.m_pActivityWeight:AddCallback("OnTextEntered", function(el)
		local anim = self:GetSelectedAnimation()
		if anim ~= nil then
			anim:SetActivityWeight(tonumber(el:GetText()))
		end
	end)
	self.m_pFPS = self:AddNumeric(form, locale.get_text("fps"), "fps", 0, 100)
	self.m_pFPS:AddCallback("OnTextEntered", function(el)
		local anim = self:GetSelectedAnimation()
		if anim ~= nil then
			anim:SetFPS(tonumber(el:GetText()))
		end
	end)
end
function gui.WIModelEditorAnimations:FilterAnimations(text)
	text = text:lower()
	for _, data in ipairs(self.m_tAnimRows) do
		if util.is_valid(data.row) then
			data.row:SetVisible(#text == 0 or data.name:lower():find(text, 1, true) ~= nil)
		end
	end
	if util.is_valid(self.m_pAnimations) then
		self.m_pAnimations:ScheduleUpdate()
	end
end
function gui.WIModelEditorAnimations:OnInitialize()
	gui.Base.OnInitialize(self)
	self:AddStyleClass("model-editor")
	self.m_tAnimRows = {}

	local content = gui.create_vbox(self):AddStyleClass("model-editor__content")

	local tabs = gui.create("tabbed_panel", content)
	tabs:AddStyleClass("tabbed-panel--secondary")
	tabs:AddStyleClass("model-editor__list")
	self.m_pTabPanel = tabs
	self:InitializeAnimation(tabs:AddTab(locale.get_text("animation")))
	self:InitializeEvents(tabs:AddTab(locale.get_text("events")))
	self:InitializeBlendControllers(tabs:AddTab(locale.get_text("mde_blend_controllers")))

	local playback = self:CreateControls(content):AddStyleClass("model-editor__playback")
	self.m_playback = playback
	self.m_pFrameSlider = self:AddSliderRow(playback, locale.get_text("frame"), "frame", 0, 0, 0, function(pSlider, value)
		if self:IsValid() == false or self.m_bSyncing then
			return
		end
		local ent = self:GetEntity()
		local animComponent = util.is_valid(ent) and ent:GetComponent(ents.COMPONENT_ANIMATED) or nil
		if animComponent == nil then
			return
		end
		if util.is_valid(self.m_pSpeedSlider) then
			self.m_pSpeedSlider:SetValue(0)
		end
		local anim = self:GetSelectedAnimation()
		local numFrames = (anim ~= nil) and (anim:GetFrameCount() - 1) or 0
		animComponent:SetCycle((numFrames > 0) and (value / numFrames) or 0.0)
	end)
	self.m_pSpeedSlider = self:AddSliderRow(playback, locale.get_text("speed") .. " (%)", "speed", 0, 150, 100, function(pSlider, value)
		local ent = self:GetEntity()
		local animComponent = util.is_valid(ent) and ent:GetComponent(ents.COMPONENT_ANIMATED) or nil
		if animComponent ~= nil then
			animComponent:SetPlaybackRate(value / 100.0)
		end
	end)

	self:SetSelectedAnimation()
	self:EnableThinking()
end
function gui.WIModelEditorAnimations:OnThink()
	if self:IsSelected() == false then
		return
	end
	local ent = self:GetEntity()
	local anim = self:GetSelectedAnimation()
	local animComponent = util.is_valid(ent) and ent:GetComponent(ents.COMPONENT_ANIMATED) or nil
	if util.is_valid(self.m_pFrameSlider) == false or animComponent == nil or anim == nil then
		return
	end
	local frame = math.floor(animComponent:GetCycle() * (anim:GetFrameCount() - 1))
	if frame == self.m_lastFrame then
		return
	end
	self.m_lastFrame = frame
	self.m_bSyncing = true
	self.m_pFrameSlider:SetValue(frame)
	self.m_bSyncing = false
end
function gui.WIModelEditorAnimations:GetSelectedAnimation()
	return self.m_selectedAnimation
end
function gui.WIModelEditorAnimations:SetSelectedAnimation(anim)
	self.m_selectedAnimation = anim
	self.m_lastFrame = nil
	self:ShowControls(anim ~= nil)

	local flagBits = (anim ~= nil) and anim:GetFlags() or 0
	local numFrames = (anim ~= nil) and (anim:GetFrameCount() - 1) or 0
	local fps = (anim ~= nil) and anim:GetFPS() or 0
	local act = (anim ~= nil) and anim:GetActivity() or Animation.ACT_INVALID
	local actWeight = (anim ~= nil) and anim:GetActivityWeight() or -1

	self.m_bSyncing = true
	for _, f in ipairs(get_flags()) do
		local ctrl = self.m_flagControls[f.id]
		if util.is_valid(ctrl) then
			ctrl:SetChecked(bit.band(flagBits, f.flag) ~= 0)
		end
	end
	if util.is_valid(self.m_pFrameSlider) then
		self.m_pFrameSlider:SetRange(0, numFrames)
	end
	if util.is_valid(self.m_pEventFrameSlider) then
		self.m_pEventFrameSlider:SetRange(0, numFrames)
	end
	if util.is_valid(self.m_pFPS) then
		self.m_pFPS:SetText(tostring(fps))
	end
	if util.is_valid(self.m_pActivity) then
		self.m_pActivity:SelectOption(tostring(act))
	end
	if util.is_valid(self.m_pActivityWeight) then
		self.m_pActivityWeight:SetText(tostring(actWeight))
	end
	if util.is_valid(self.m_pBlendController) then
		local text = ""
		local pEditor = self:GetEditor()
		local mdl = util.is_valid(pEditor) and pEditor:GetModel() or nil
		if anim ~= nil and util.is_valid(mdl) then
			local blendController = anim:GetBlendController()
			if blendController ~= nil then
				local bc = mdl:GetBlendController(blendController.controller)
				if bc ~= nil then
					text = bc.name
				end
			end
		end
		self.m_pBlendController:SetText(text)
	end
	self.m_bSyncing = false

	self:ReloadEvents()
	self:ReloadBlendControllers()
end
function gui.WIModelEditorAnimations:ReloadBlendControllers()
	local pBlendControllers = self.m_pBlendControllers
	if util.is_valid(pBlendControllers) == false then
		return
	end
	pBlendControllers:Clear()
	local pEditor = self:GetEditor()
	local mdl = util.is_valid(pEditor) and pEditor:GetModel() or nil
	local anim = self:GetSelectedAnimation()
	local bc = (anim ~= nil) and anim:GetBlendController() or nil
	if util.is_valid(mdl) == false or bc == nil then
		return
	end
	for _, t in ipairs(bc.transitions) do
		self:AddTableRow(pBlendControllers, BLEND_COLUMNS, { mdl:GetAnimationName(t.animation), tostring(t.transition) })
	end
end
function gui.WIModelEditorAnimations:ReloadEvents()
	self.m_selectedEventIdx = nil
	local pEvents = self.m_pEvents
	if util.is_valid(pEvents) == false then
		return
	end
	pEvents:Clear()
	local anim = self:GetSelectedAnimation()
	if anim == nil then
		return
	end
	for frameId, frameEvents in pairs(anim:GetEvents()) do
		for evIdx, ev in ipairs(frameEvents) do
			local args = {}
			for _, arg in ipairs(ev.arguments) do
				table.insert(args, tostring(arg))
			end
			local pRow = self:AddTableRow(pEvents, EVENT_COLUMNS, {
				tostring(frameId),
				Animation.GetEventEnumName(ev.type) or tostring(ev.type),
				table.concat(args, ", "),
			})
			pRow:AddCallback("OnSelected", function(pRow)
				if self:IsValid() == false then
					return
				end
				self.m_selectedEventIdx = evIdx - 1
				
				self.m_pEventFrameSlider:SetValue(tonumber(pRow:GetValue(0)))
				self.m_pType:SetText(pRow:GetValue(1))
				self.m_pArguments:SetText(pRow:GetValue(2))
			end)
		end
	end
end
function gui.WIModelEditorAnimations:AddFlag(name, fc, tooltip)
	if util.is_valid(self.m_pAnimGridPanel) == false then
		return
	end
	local pLb = gui.create("WIText")
	pLb:SetText(name)
	local i = self.m_pAnimGridPanel:GetRowCount()

	local pCbOption = gui.create("WICheckbox")
	pCbOption:AddCallback("OnChange", fc)
	self.m_pAnimGridPanel:AddItem(pCbOption, i, 1)

	if tooltip ~= nil then
		pLb:SetTooltip(tooltip)
	end
	self.m_pAnimGridPanel:AddItem(pLb, i, 0)

	table.insert(self.m_tFlags, { pLb, pCbOption })
	return pCbOption
end
function gui.WIModelEditorAnimations:SetModel(mdl)
	local pAnimations = self.m_pAnimations
	if util.is_valid(pAnimations) == false then
		return
	end
	pAnimations:Clear()
	self.m_tAnimRows = {}
	if util.is_valid(mdl) == false then
		return
	end
	local tAnims = mdl:GetAnimationNames()
	table.sort(tAnims)
	for _, animName in ipairs(tAnims) do
		local pRow = self:AddTableRow(pAnimations, ANIMATION_COLUMNS, { animName })
		pRow:AddCallback("OnSelected", function(pRow)
			if self:IsValid() == false then
				return
			end
			local anim = mdl:GetAnimation(animName)
			if anim == nil then
				return
			end
			self:SetSelectedAnimation(anim)
			self:CallCallbacks("OnAnimationSelected", animName)
		end)
		table.insert(self.m_tAnimRows, { name = animName, row = pRow })
	end
end
function gui.WIModelEditorAnimations:ShowControls(b)
	for _, el in ipairs({ self.m_flagMenu, self.m_animForm, self.m_eventForm, self.m_eventButtons, self.m_blendForm, self.m_playback }) do
		if util.is_valid(el) then
			el:SetVisible(b)
		end
	end
end
function gui.WIModelEditorAnimations:OnSizeChanged(w, h, ...)
	gui.Base.OnSizeChanged(self, w, h, ...)

	if util.is_valid(self.m_pAnimations) == false then
		return
	end

	local x = MARGIN_OFFSET
	local y = self.m_pAnimations:GetHeight() + MARGIN_OFFSET
	for _, p in ipairs({ self.m_pAnimGridPanel, self.m_pEventContainer, self.m_pBlendControllerContainer }) do
		p:ApplyPos(MARGIN_OFFSET, y)
		p:SizeToContents()
		p:ApplyWidth(600)
	end
	if util.is_valid(self.m_pTabPanel) == false then
		return
	end
	self.m_pTabPanel:ApplySize(w, h - 80)
	y = self.m_pTabPanel:GetHeight() + MARGIN_OFFSET
	if util.is_valid(self.m_pFrameSlider) == true then
		local x = MARGIN_OFFSET
		if util.is_valid(self.m_pLabelFrame) == true then
			self.m_pLabelFrame:ApplyPos(x, y)
			x = self.m_pLabelFrame:GetX() + self.m_pLabelFrame:GetWidth() + MARGIN_OFFSET * 0.5
		end
		self.m_pFrameSlider:ApplyPos(x, y)
		y = y + self.m_pFrameSlider:GetHeight()
	end
	if util.is_valid(self.m_pSpeedSlider) == true then
		local x = MARGIN_OFFSET
		if util.is_valid(self.m_pLabelSpeed) == true then
			self.m_pLabelSpeed:ApplyPos(x, y)
			x = self.m_pLabelSpeed:GetX() + self.m_pLabelSpeed:GetWidth() + MARGIN_OFFSET * 0.5
		end
		self.m_pSpeedSlider:ApplyPos(x, y)
		y = y + self.m_pSpeedSlider:GetHeight()
	end
end
gui.register("model_editor_animations", gui.WIModelEditorAnimations)
