-- SPDX-FileCopyrightText: (c) 2022 Silverlan <opensource@pragma-engine.com>
-- SPDX-License-Identifier: MIT

util.register_class("gui.WIModelEditorBlendControllers", gui.Base, gui.WIModelEditorPanel)

local COLUMNS = {
	{ text = "name" },
	{ text = "min", width = 60, right = true },
	{ text = "max", width = 60, right = true },
	{ text = "loop", width = 60 },
	{ text = "current_value", width = 90, right = true },
}

function gui.WIModelEditorBlendControllers:__init()
	gui.Base.__init(self)
	gui.WIModelEditorPanel.__init(self)
end
function gui.WIModelEditorBlendControllers:OnInitialize()
	gui.Base.OnInitialize(self)
	self:AddStyleClass("model-editor")
	self.m_activeBlendController = ""

	local scroll, content = self:CreateScrollContent(self)
	self.m_pBlendControllers = self:CreateTable(content, COLUMNS, "model-editor__table")

	-- Slider for the selected controller
	local controls = self:CreateControls(content)
	self.m_pSlider = self:AddSliderRow(controls, locale.get_text("current_value"), "value", 0, 1, 0, function(pSlider, value)
		if self:IsValid() == false or #self.m_activeBlendController == 0 then
			return
		end
		self:CallCallbacks("OnBlendControllerChanged", self.m_activeBlendController, value)
		local pRow = self.m_pBlendControllers:GetFirstSelectedRow()
		if util.is_valid(pRow) then
			self:SetRowValue(pRow, 4, string.format("%.2f", value))
		end
	end)
	self.m_controls = controls

	local row = gui.create_hbox(content):AddStyleClass("model-editor__button-row")
	local btReset = gui.create("pfm_button", row)
	btReset:SetText(locale.get_text("reset"))
	btReset:AddCallback("OnPressed", function() self:Reset() end)

	self:ShowControls(false)
end
function gui.WIModelEditorBlendControllers:ShowControls(b)
	if util.is_valid(self.m_controls) then
		self.m_controls:SetVisible(b)
	end
end
function gui.WIModelEditorBlendControllers:Reset()
	if util.is_valid(self.m_pSlider) == true then
		self.m_pSlider:SetValue(0)
	end
	if util.is_valid(self.m_model) == true then
		for _, blendController in ipairs(self.m_model:GetBlendControllers()) do
			self:CallCallbacks("OnBlendControllerChanged", blendController.name, 0.0)
		end
	end
	if util.is_valid(self.m_pBlendControllers) == false then
		return
	end
	for _, pRow in ipairs(self.m_pBlendControllers:GetRows()) do
		self:SetRowValue(pRow, 4, "0.00")
	end
end
function gui.WIModelEditorBlendControllers:SetActiveBlendController(bc)
	if bc == self.m_activeBlendController then
		return
	end
	self.m_activeBlendController = bc
	if util.is_valid(self.m_pSlider) == false then
		return
	end
	if util.is_valid(self.m_model) == true and util.is_valid(self.m_pBlendControllers) == true then
		local blendController = self.m_model:GetBlendController(bc)
		if blendController ~= nil then
			local pRow = self.m_pBlendControllers:GetFirstSelectedRow()
			if util.is_valid(pRow) == true then
				self:ShowControls(true)
				self.m_pSlider:SetRange(blendController.min, blendController.max)
				self.m_pSlider:SetValue(tonumber(pRow:GetValue(4)))
				return
			end
		end
	end
	self:ShowControls(false)
end
function gui.WIModelEditorBlendControllers:SetModel(mdl)
	self.m_model = mdl
	local pBlendControllers = self.m_pBlendControllers
	if util.is_valid(pBlendControllers) == false then
		return
	end
	pBlendControllers:Clear()
	self.m_activeBlendController = ""
	self:ShowControls(false)

	if util.is_valid(mdl) == false then
		return
	end
	local blendControllers = mdl:GetBlendControllers()
	for _, blendController in ipairs(blendControllers) do
		local pRow = self:AddTableRow(pBlendControllers, COLUMNS, {
			blendController.name,
			tostring(blendController.min),
			tostring(blendController.max),
			(blendController.loop == true) and locale.get_text("yes") or locale.get_text("no"),
			"0.00",
		})
		pRow:AddCallback("OnSelected", function(pRow)
			if self:IsValid() == false then
				return
			end
			local pCell = pRow:GetCell(0)
			if util.is_valid(pCell) == false then
				return
			end
			local pText = pCell:GetFirstChild("WIText")
			if util.is_valid(pText) == false then
				return
			end
			self:SetActiveBlendController(pText:GetText())
		end)
	end
end
gui.register("model_editor_blend_controllers", gui.WIModelEditorBlendControllers)
