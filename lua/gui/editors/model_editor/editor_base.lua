-- SPDX-FileCopyrightText: (c) 2022 Silverlan <opensource@pragma-engine.com>
-- SPDX-License-Identifier: MIT

util.register_class("gui.WIModelEditorPanel")

function gui.WIModelEditorPanel:__init()
	self.m_bShowItems = false
	self.m_bSelected = false
end
function gui.WIModelEditorPanel:CreateTable(parent, columns, class)
	local t = gui.create("WITable", parent):AddStyleClass(class or "model-editor__list")
	t:SetScrollable(true)
	t:SetSelectableMode(gui.Table.SELECTABLE_MODE_SINGLE)
	local header = t:AddHeaderRow()
	for i, col in ipairs(columns) do
		header:SetValue(i - 1, locale.get_text(col.text))
		if col.width then
			t:SetColumnWidth(i - 1, col.width)
		end
		if col.right then
			header:GetCell(i - 1):AddStyleClass("table-cell--right")
		end
	end
	return t
end
function gui.WIModelEditorPanel:AddTableRow(t, columns, values)
	local row = t:AddRow()
	for i, col in ipairs(columns) do
		row:SetValue(i - 1, values[i] or "")
		if col.right then
			row:GetCell(i - 1):AddStyleClass("table-cell--right")
		end
	end
	return row
end
function gui.WIModelEditorPanel:SetRowValue(row, idx, text)
	row:SetValue(idx, text)
	row:GetCell(idx):ScheduleUpdate()
end
function gui.WIModelEditorPanel:CreateScrollContent(parent)
	local scroll = gui.create("WIScrollContainer", parent)
	scroll:SetAlignment(gui.ALIGNMENT_FILL)
	local content = gui.create_vbox(scroll):AddStyleClass("model-editor__scroll-content")
	local function syncWidth()
		if util.is_valid(scroll) and util.is_valid(content) then
			content:SetWidth(scroll:GetWidth())
		end
	end
	scroll:AddCallback("OnSizeChanged", syncWidth)
	syncWidth()
	return scroll, content
end
function gui.WIModelEditorPanel:AddText(controls, label, id)
	return controls:AddTextEntry(label, id, "")
end
function gui.WIModelEditorPanel:AddVector(controls, label, id, udmType, fOnChange)
	local wrapper = controls:AddPropertyControl(udmType, id, label, {})
	wrapper:SetOnChangeValueHandler(function(val, isFinal)
		if isFinal then
			fOnChange(val)
		end
	end)
	return wrapper
end
function gui.WIModelEditorPanel:CreateControls(parent)
	return gui.create("pfm_controls_menu", parent):AddStyleClass("model-editor__form")
end
function gui.WIModelEditorPanel:AddToggle(controls, label, id, default, fOnChange)
	return controls:AddToggleControl(label, id, default, fOnChange)
end
function gui.WIModelEditorPanel:AddDropDown(controls, label, id, fOnChange)
	return controls:AddDropDownMenu(label, id, {}, 0, fOnChange)
end
function gui.WIModelEditorPanel:AddNumeric(controls, label, id, min, max, fOnChange)
	local ctrl, wrapper = controls:AddTextEntry(label, id, "", fOnChange, true)
	ctrl:SetRange(min, max)
	return ctrl
end
function gui.WIModelEditorPanel:AddSliderRow(controls, label, id, min, max, default, fOnChange)
	return controls:AddSliderControl(label, id, default, min, max, fOnChange)
end
function gui.WIModelEditorPanel:SetShowItems(b)
	self.m_bShowItems = b
end
function gui.WIModelEditorPanel:GetShowItems()
	return self.m_bShowItems
end
function gui.WIModelEditorPanel:SetSelected(b)
	self.m_bSelected = b
end
function gui.WIModelEditorPanel:IsSelected()
	return self.m_bSelected
end
function gui.WIModelEditorPanel:SetEntity(ent)
	self.m_entity = ent
end
function gui.WIModelEditorPanel:GetEntity()
	return self.m_entity
end
function gui.WIModelEditorPanel:SetEditor(pEditor)
	self.m_pEditor = pEditor
end
function gui.WIModelEditorPanel:GetEditor()
	return self.m_pEditor
end
function gui.WIModelEditorPanel:SetModel(mdl) end
function gui.WIModelEditorPanel:Render(drawCmd, cam) end
function gui.WIModelEditorPanel:PrepareRendering(pModelView) end
