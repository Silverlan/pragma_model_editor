-- SPDX-FileCopyrightText: (c) 2022 Silverlan <opensource@pragma-engine.com>
-- SPDX-License-Identifier: MIT

util.register_class("gui.WIModelEditorAttachments", gui.Base, gui.WIModelEditorPanel)
local MARGIN_OFFSET = 20

function gui.WIModelEditorAttachments:__init()
	gui.Base.__init(self)
	gui.WIModelEditorPanel.__init(self)
end
function gui.WIModelEditorAttachments:OnInitialize()
	gui.Base.OnInitialize(self)
	self:AddStyleClass("model-editor")
	self.m_offset = Vector()
	self.m_angles = EulerAngles()

	local scroll, content = self:CreateScrollContent(self)

	local list = gui.create("WITable", content):AddStyleClass("model-editor__table")
	list:SetScrollable(true)
	list:SetSelectableMode(gui.Table.SELECTABLE_MODE_SINGLE)
	list:SetColumnWidth(0, 48)
	local header = list:AddHeaderRow()
	header:SetValue(0, locale.get_text("id"))
	header:SetValue(1, locale.get_text("name"))
	header:SetValue(2, locale.get_text("bone"))
	self.m_pAttachments = list

	local controls = self:CreateControls(content)
	self.m_ctrlName = self:AddText(controls, locale.get_text("name"), "name")
	self.m_ctrlBone = self:AddDropDown(controls, locale.get_text("bone"), "bone", function() end)
	self.m_ctrlOffset = self:AddVector(controls, locale.get_text("offset"), "offset", udm.TYPE_VECTOR3, function(val)
		if not self.m_bSyncing then self.m_offset = val end
	end)
	self.m_ctrlAngles = self:AddVector(controls, locale.get_text("angles"), "angles", udm.TYPE_EULER_ANGLES, function(val)
		if not self.m_bSyncing then self.m_angles = val end
	end)

	local row = gui.create_hbox(content):AddStyleClass("model-editor__button-row")
	local btAdd = gui.create("pfm_button", row)
	btAdd:SetText(locale.get_text("mde_add_attachment"))
	btAdd:AddCallback("OnPressed", function() self:AddAttachment() end)
	local btEdit = gui.create("pfm_button", row)
	btEdit:SetText(locale.get_text("mde_edit_attachment"))
	btEdit:AddCallback("OnPressed", function() self:ApplyAttachment() end)
	local btRemove = gui.create("pfm_button", row)
	btRemove:SetText(locale.get_text("mde_remove_attachment"))
	btRemove:AddCallback("OnPressed", function() self:RemoveAttachment() end)
end
function gui.WIModelEditorAttachments:Render(drawCmd, cam)
	local pEditor = self:GetEditor()
	if self.m_attachment == nil or util.is_valid(pEditor) == false then
		return
	end
	local ent = pEditor:GetEntity()
	local mdlC = util.is_valid(ent) and ent:GetComponent(ents.COMPONENT_MODEL) or nil
	if mdlC == nil then
		return
	end
	local pos, rot = mdlC:GetAttachmentTransform(self.m_attachment)
	local m = Mat4(1.0)
	m:Translate(pos)
	m = m * rot:ToMatrix()
	m:Scale(Vector(10.0, 10.0, 10.0))
	pEditor:DrawAxis(m)
end
function gui.WIModelEditorAttachments:GetCurrentModel()
	local pEditor = self:GetEditor()
	local mdl = util.is_valid(pEditor) and pEditor:GetModel() or nil
	return util.is_valid(mdl) and mdl or nil
end
function gui.WIModelEditorAttachments:AddAttachment()
	local mdl = self:GetCurrentModel()
	if mdl == nil then
		return
	end
	mdl:AddAttachment(self.m_ctrlName:GetText(), self.m_ctrlBone:GetText(), self.m_offset, self.m_angles)
	self:SetModel(mdl)
end
function gui.WIModelEditorAttachments:ApplyAttachment()
	local mdl = self:GetCurrentModel()
	local pRow = self.m_pAttachments:GetFirstSelectedRow()
	if mdl == nil or pRow == nil then
		return
	end
	local attId = tonumber(pRow:GetValue(0))
	mdl:SetAttachmentData(attId, {
		name = self.m_ctrlName:GetText(),
		bone = self.m_ctrlBone:GetText(),
		offset = self.m_offset,
		angles = self.m_angles,
	})
	self:SetModel(mdl)
	local pNewRow = self.m_pAttachments:GetRow(attId)
	if pNewRow ~= nil then
		pNewRow:Select()
	end
end
function gui.WIModelEditorAttachments:RemoveAttachment()
	local mdl = self:GetCurrentModel()
	local pRow = self.m_pAttachments:GetFirstSelectedRow()
	if mdl == nil or pRow == nil then
		return
	end
	mdl:RemoveAttachment(tonumber(pRow:GetValue(0)))
	self:SetModel(mdl)
end
function gui.WIModelEditorAttachments:SetForm(name, bone, offset, angles)
	self.m_bSyncing = true
	self.m_offset, self.m_angles = offset, angles
	self.m_ctrlName:SetText(name)
	self.m_ctrlBone:SelectOption(bone)
	self.m_ctrlOffset:SetValue(offset)
	self.m_ctrlAngles:SetValue(angles)
	self.m_bSyncing = false
end
function gui.WIModelEditorAttachments:SetModel(mdl)
	self.m_attachment = nil
	local list = self.m_pAttachments
	if util.is_valid(list) == false then
		return
	end
	list:Clear()
	local dd = self.m_ctrlBone
	if util.is_valid(dd) then
		dd:ClearOptions()
	end
	if util.is_valid(mdl) == false then
		return
	end

	local skeleton = mdl:GetSkeleton()
	if util.is_valid(dd) then
		for i = 0, mdl:GetBoneCount() - 1 do
			local bone = skeleton:GetBone(i)
			if bone ~= nil then
				dd:AddOption(bone:GetName())
				dd:SetOptionValue(dd:GetOptionCount() - 1, bone:GetName())
			end
		end
	end

	for attId, att in ipairs(mdl:GetAttachments()) do
		local pRow = list:AddRow()
		local bone = skeleton:GetBone(att.bone)
		local boneName = (bone ~= nil) and bone:GetName() or tostring(att.bone)
		pRow:SetValue(0, tostring(attId - 1))
		pRow:SetValue(1, att.name)
		pRow:SetValue(2, boneName)
		pRow:AddCallback("OnSelected", function()
			if self:IsValid() == false then
				return
			end
			self:GetEditor():ScheduleEntityForRendering()
			self.m_attachment = attId - 1
			self:SetForm(att.name, boneName, att.offset, att.angles)
		end)
	end
end
gui.register("model_editor_attachments", gui.WIModelEditorAttachments)
