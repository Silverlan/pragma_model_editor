-- SPDX-FileCopyrightText: (c) 2022 Silverlan <opensource@pragma-engine.com>
-- SPDX-License-Identifier: MIT

include("/shaders/mde/mde_skeleton_depth.lua")

util.register_class("gui.WIModelEditorHitboxes", gui.Base, gui.WIModelEditorPanel)

local COLUMNS = {
	{ text = "id", width = 48 },
	{ text = "bone" },
	{ text = "hitgroup" },
}
local hitGroupInfo
local function get_hitgroup_info(hitGroup)
	hitGroupInfo = hitGroupInfo or {
		[game.HITGROUP_HEAD] = { "head", Color.Red },
		[game.HITGROUP_CHEST] = { "chest", Color.Lime },
		[game.HITGROUP_STOMACH] = { "stomach", Color.Blue },
		[game.HITGROUP_LEFT_ARM] = { "left_arm", Color.Yellow },
		[game.HITGROUP_RIGHT_ARM] = { "right_arm", Color.Cyan },
		[game.HITGROUP_LEFT_LEG] = { "left_leg", Color.Magenta },
		[game.HITGROUP_RIGHT_LEG] = { "right_leg", Color.OrangeRed },
		[game.HITGROUP_GEAR] = { "gear", Color.SpringGreen },
	}
	local info = hitGroupInfo[hitGroup]
	if info ~= nil then
		return locale.get_text(info[1]), info[2]
	end
	return locale.get_text("unknown") .. " (" .. hitGroup .. ")", Color.White
end

function gui.WIModelEditorHitboxes:__init()
	gui.Base.__init(self)
	gui.WIModelEditorPanel.__init(self)
end
function gui.WIModelEditorHitboxes:OnInitialize()
	gui.Base.OnInitialize(self)
	self:AddStyleClass("model-editor")
	self.m_tHitboxOffset = { {}, {} }
	self.m_shader = shader.get("mde_skeleton_depth")
	self.m_shaderFlat = nil -- shader.get("mde_flat")

	local pHitboxes = self:CreateTable(self, COLUMNS)
	pHitboxes:SetAlignment(gui.ALIGNMENT_FILL)
	self.m_pHitboxes = pHitboxes
end
function gui.WIModelEditorHitboxes:SetModel(mdl)
	local ent = self:GetEntity()
	local pEditor = self:GetEditor()
	local pHitboxes = self.m_pHitboxes
	if util.is_valid(pHitboxes) == false then
		return
	end
	pHitboxes:Clear()
	if
		util.is_valid(mdl) == false
		or self.m_shader == nil
		or util.is_valid(ent) == false
		or util.is_valid(pEditor) == false
	then
		return
	end
	local mdlComponent = ent:GetComponent(ents.COMPONENT_MODEL)
	local mdl = (mdlComponent ~= nil) and mdlComponent:GetModel() or nil
	if util.is_valid(mdl) == false then
		return
	end
	local skeleton = mdl:GetSkeleton()
	local refPose = mdl:GetReferencePose()
	local dsVerts = util.DataStream()
	local dsIndices = util.DataStream()

	local dsFlatVerts = util.DataStream()
	local dsFlatIndices = util.DataStream()
	local boxMesh = Model.Mesh.Sub.create_box(game.Model.BoxCreateInfo(Vector(-1, -1, -1), Vector(1, 1, 1))) -- TODO: Don't create buffers!
	local boxVerts = boxMesh:GetVertices()
	local boxTriangles = boxMesh:GetIndices()

	local hitboxBones = mdl:GetHitboxBones()
	local boxOutlineVerts = pEditor:GetBoxVertices()
	self.m_vertCountOutline = #boxOutlineVerts
	self.m_vertCount = #boxTriangles
	self.m_tHitboxOffset = { {}, {} }
	for hitboxId, boneId in ipairs(hitboxBones) do
		local min, max = mdl:GetHitboxBounds(boneId)
		local hitGroup = mdl:GetHitboxGroup(boneId)
		local center = (min + max) / 2.0
		local bounds = (max - min) / 2.0

		local hitGroupName, hitColor = get_hitgroup_info(hitGroup)
		local bone = skeleton:GetBone(boneId)
		local pRow = pHitboxes:AddRow()
		local swatch = gui.create("WIRect")
		swatch:SetSize(10, 10)
		swatch:SetColor(hitColor)
		pRow:InsertElement(2, swatch) -- insert before label
		pRow:SetValue(0, tostring(hitboxId - 1))
		pRow:SetValue(1, bone:GetName())
		pRow:SetValue(2, hitGroupName)
		pRow:SetTooltip("min: " .. tostring(min) .. "\nmax: " .. tostring(max))
		pRow:AddCallback("OnSelected", function(pRow)
			if self:IsValid() == false then
				return
			end
			self:GetEditor():ScheduleEntityForRendering()
			local selectedHitbox = tonumber(pRow:GetValue(0))
			self.m_selectedHitbox = selectedHitbox
		end)

		local col = hitColor:ToVector4()
		self.m_tHitboxOffset[1][hitboxId - 1] = dsFlatIndices:Tell() / util.SIZEOF_INT
		self.m_tHitboxOffset[2][hitboxId - 1] = dsIndices:Tell() / util.SIZEOF_INT
		local pos, rot = refPose:GetBoneTransform(boneId)
		rot = rot:GetInverse()
		for _, v in ipairs(boxOutlineVerts) do
			v = Vector(v.x * bounds.x, v.y * bounds.y, v.z * bounds.z) + center
			v = v * rot
			dsVerts:WriteVector(pos + v)
			dsVerts:WriteVector4(col)

			dsIndices:WriteUInt32(boneId)
		end
		col.w = 0.5
		for _, vId in ipairs(boxTriangles) do
			local v = boxVerts[vId + 1]
			v = Vector(v.x * bounds.x, v.y * bounds.y, v.z * bounds.z) + center
			v = v * rot
			dsFlatVerts:WriteVector(pos + v)
			dsFlatVerts:WriteVector4(col)

			dsFlatIndices:WriteUInt32(boneId)
		end
	end

	local bufCreateInfo = prosper.BufferCreateInfo()
	bufCreateInfo.size = dsVerts:GetSize()
	bufCreateInfo.usageFlags = prosper.BUFFER_USAGE_VERTEX_BUFFER_BIT
	bufCreateInfo.memoryFeatures = prosper.MEMORY_FEATURE_GPU_BULK_BIT
	bufCreateInfo.debugName = "mdlviewer_hitbox_verts"

	local bufVerts = prosper.create_buffer(bufCreateInfo, dsVerts)
	if bufVerts == nil then
		return
	end
	bufVerts:SetDebugName("mdlviewer_hitbox_verts")
	bufCreateInfo.size = dsIndices:GetSize()
	bufCreateInfo.debugName = "mdlviewer_hitbox_indices"
	local bufBoneIndices = prosper.create_buffer(bufCreateInfo, dsIndices)
	if bufBoneIndices == nil then
		return
	end
	bufBoneIndices:SetDebugName("mdlviewer_hitbox_indices")

	self.m_bufHitboxVerts = bufVerts
	self.m_bufHitboxBoneIndices = bufBoneIndices

	bufCreateInfo.size = dsFlatVerts:GetSize()
	bufCreateInfo.debugName = "mdlviewer_hitbox_flat_verts"
	local bufFlatVerts = prosper.create_buffer(bufCreateInfo, dsFlatVerts)
	if bufFlatVerts == nil then
		return
	end
	bufFlatVerts:SetDebugName("mdlviewer_hitbox_flat_verts")
	bufCreateInfo.size = dsFlatIndices:GetSize()
	bufCreateInfo.debugName = "mdlviewer_hitbox_flat_indices"
	local bufFlatBoneIndices = prosper.create_buffer(bufCreateInfo, dsFlatIndices)
	if bufFlatBoneIndices == nil then
		return
	end
	bufFlatBoneIndices:SetDebugName("mdlviewer_hitbox_flat_indices")

	self.m_bufFlatVerts = bufFlatVerts
	self.m_bufFlatBoneIndices = bufFlatBoneIndices
end

function gui.WIModelEditorHitboxes:Render(drawCmd, cam)
	local ent = self:GetEntity()
	if self:GetShowItems() == false or self.m_shader == nil or util.is_valid(ent) == false then
		return
	end
	local offset
	local offsetOutline
	local vertCount
	local vertCountOutline
	if
		self:IsSelected() == true
		and self.m_selectedHitbox ~= nil
		and self.m_tHitboxOffset[1][self.m_selectedHitbox] ~= nil
	then
		offset = self.m_tHitboxOffset[1][self.m_selectedHitbox]
		offsetOutline = self.m_tHitboxOffset[2][self.m_selectedHitbox]
		vertCount = self.m_vertCount
		vertCountOutline = self.m_vertCountOutline
	end
	if util.is_valid(self.m_bufHitboxVerts) == true then
		self.m_shader:Draw(
			drawCmd,
			ent,
			self.m_bufHitboxVerts,
			self.m_bufHitboxBoneIndices,
			cam:GetProjectionMatrix() * cam:GetViewMatrix(),
			vertCountOutline,
			offsetOutline
		)
	end
	if util.is_valid(self.m_bufFlatVerts) == true and self.m_shaderFlat ~= nil then
		self.m_shaderFlat:Draw(
			drawCmd,
			ent,
			self.m_bufFlatVerts,
			self.m_bufFlatBoneIndices,
			cam:GetProjectionMatrix() * cam:GetViewMatrix(),
			vertCount,
			offset
		)
	end
end
gui.register("model_editor_hitboxes", gui.WIModelEditorHitboxes)
