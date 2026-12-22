-- SPDX-FileCopyrightText: (c) 2022 Silverlan <opensource@pragma-engine.com>
-- SPDX-License-Identifier: MIT

util.register_class("gui.WIModelEditorFlexes", gui.Base, gui.WIModelEditorPanel)

local FLEX_COLUMNS = {
	{ text = "id", width = 48 },
	{ text = "name" },
	{ text = "formula" },
	{ text = "value", width = 70, right = true },
}

function gui.WIModelEditorFlexes:__init()
	gui.Base.__init(self)
	gui.WIModelEditorPanel.__init(self)
end
function gui.WIModelEditorFlexes:OnInitialize()
	gui.Base.OnInitialize(self)
	self:AddStyleClass("model-editor")

	local tabs = gui.create("tabbed_panel", self)
	tabs:SetAlignment(gui.ALIGNMENT_FILL)
	tabs:AddStyleClass("tabbed-panel--secondary")

	local scroll, content = self:CreateScrollContent(tabs:AddTab(locale.get_text("mde_flex_controllers")))
	self.m_controllerContent = content

	local flexContent = gui.create_vbox(tabs:AddTab(locale.get_text("mde_flexes"))):AddStyleClass("model-editor__content")
	self.m_pFlexes = self:CreateTable(flexContent, FLEX_COLUMNS)

	self.m_tFlexRows = {}
end
function gui.WIModelEditorFlexes:AddFlexController(controls, idx, name, min, max)
	local pSlider = self:AddSliderRow(controls, name, name, min, max, 0.0, function(pSlider, value)
		if self.m_bSyncing then return end
		local ent = self:GetEntity()
		if util.is_valid(ent) == false then
			return
		end
		local flexComponent = ent:AddComponent(ents.COMPONENT_FLEX)
		local vertexAnimComponent = ent:AddComponent(ents.COMPONENT_VERTEX_ANIMATED)
		if flexComponent == nil or vertexAnimComponent == nil then
			return
		end
		flexComponent:SetFlexController(name, value)
		self:UpdateFlexValues()
		self:GetEditor():ScheduleEntityForRendering()
	end)
	local ent = self:GetEntity()
	local flexComponent = util.is_valid(ent) and ent:GetComponent(ents.COMPONENT_FLEX) or nil
	if flexComponent ~= nil then
		self.m_bSyncing = true
		pSlider:SetValue(flexComponent:GetFlexController(name) or 0.0)
		self.m_bSyncing = false
	end
end
function gui.WIModelEditorFlexes:UpdateFlexValues()
	local ent = self:GetEntity()
	local flexComponent = util.is_valid(ent) and ent:GetComponent(ents.COMPONENT_FLEX) or nil
	if flexComponent == nil then
		return
	end
	for flexId, pRow in pairs(self.m_tFlexRows) do
		if util.is_valid(pRow) then
			self:SetRowValue(pRow, 3, string.format("%.2f", flexComponent:CalcFlexValue(flexId) or 0.0))
		end
	end
end
function gui.WIModelEditorFlexes:AddFlex(mdl, idx, name)
	local flexId = (mdl ~= nil) and mdl:LookupFlex(name) or -1
	local formula = (mdl ~= nil) and mdl:GetFlexFormula(name) or ""
	local pRow = self:AddTableRow(self.m_pFlexes, FLEX_COLUMNS, { tostring(idx), name, formula, "0.00" })
	pRow:SetTooltip(formula)
	self.m_tFlexRows[flexId] = pRow
end
function gui.WIModelEditorFlexes:SetModel(mdl)
	util.remove(self.m_controllerControls)
	self.m_controllerControls = self:CreateControls(self.m_controllerContent)
	self.m_pFlexes:Clear()
	self.m_tFlexRows = {}

	if mdl == nil then
		return
	end
	for idx, flexController in ipairs(mdl:GetFlexControllers()) do
		self:AddFlexController(self.m_controllerControls, idx - 1, flexController.name, flexController.min, flexController.max)
	end
	for idx, flex in ipairs(mdl:GetFlexes()) do
		self:AddFlex(mdl, idx, flex:GetName())
	end
	self:UpdateFlexValues()
end
gui.register("model_editor_flexes", gui.WIModelEditorFlexes)
