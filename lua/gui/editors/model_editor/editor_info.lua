-- SPDX-FileCopyrightText: (c) 2022 Silverlan <opensource@pragma-engine.com>
-- SPDX-License-Identifier: MIT

util.register_class("gui.WIModelEditorInfo", gui.Base, gui.WIModelEditorPanel)

-- identifier, locale key, default
local DISPLAY_OPTIONS = {
	{ "show_meshes", "mde_show_meshes", true },
	{ "show_hitboxes", "mde_show_hitboxes", false },
	{ "show_skeleton", "mde_show_skeleton", false },
	{ "show_physics", "mde_show_physics", false },
	{ "show_wireframe", "mde_show_wireframe", false },
	{ "show_vertices", "mde_show_vertices", false },
	-- { "show_normals", "mde_show_normals", false },
	-- { "show_tangents", "mde_show_tangents", false },
	-- { "show_bitangents", "mde_show_bitangents", false },
	{ "show_render_box", "mde_show_render_box", false },
	{ "show_collision_box", "mde_show_collision_box", false },
	{ "show_ground", "mde_show_ground", false },
	{ "play_sounds", "mde_play_sounds", false },
	{ "enable_lighting", "mde_enable_lighting", true },
	{ "show_movement", "mde_show_movement", false },
	{ "animated", "mde_animated", true },
}

local function fmt_int(n)
	local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (s:gsub("^,", ""))
end
local function fmt_vec(v) return string.format("%.2f  %.2f  %.2f", v.x, v.y, v.z) end

local STATS = {
	{ "mde_info_model_name", function(mdl) return mdl:GetName() end },
	{ "mass", function(mdl) return tostring(mdl:GetMass()) end },
	{ "mde_info_vertex_count", function(mdl) return fmt_int(mdl:GetVertexCount()) end },
	{ "mde_info_triangle_count", function(mdl) return fmt_int(mdl:GetTriangleCount()) end },
	{ "mde_info_bone_count", function(mdl) return fmt_int(mdl:GetBoneCount()) end },
	{ "mde_info_hitbox_count", function(mdl) return fmt_int(mdl:GetHitboxCount()) end },
	{ "mde_info_animation_count", function(mdl) return fmt_int(mdl:GetAnimationCount()) end },
	{ "mde_info_attachment_count", function(mdl) return fmt_int(mdl:GetAttachmentCount()) end },
	{ "mde_info_blend_controller_count", function(mdl) return fmt_int(mdl:GetBlendControllerCount()) end },
	{ "mde_info_material_count", function(mdl) return fmt_int(mdl:GetMaterialCount()) end },
	{ "mde_info_texture_group_count", function(mdl) return fmt_int(mdl:GetTextureGroupCount()) end },
	{ "mde_info_mesh_group_count", function(mdl) return fmt_int(mdl:GetMeshGroupCount()) end },
	{ "mde_info_mesh_count", function(mdl) return fmt_int(mdl:GetMeshCount()) end },
	{ "mde_info_base_mesh_count", function(mdl) return fmt_int(#mdl:GetBaseMeshGroupIds()) end },
	{ "mde_info_collision_mesh_count", function(mdl) return fmt_int(mdl:GetCollisionMeshCount()) end },
	{ "mde_info_render_bounds", function(mdl) local a, b = mdl:GetRenderBounds(); return fmt_vec(a) .. "  /  " .. fmt_vec(b) end },
	{ "mde_info_collision_bounds", function(mdl) local a, b = mdl:GetCollisionBounds(); return fmt_vec(a) .. "  /  " .. fmt_vec(b) end },
}

function gui.WIModelEditorInfo:__init()
	gui.Base.__init(self)
	gui.WIModelEditorPanel.__init(self)
end
function gui.WIModelEditorInfo:OnInitialize()
	gui.Base.OnInitialize(self)
	self:AddStyleClass("model-editor")

	local tabs = gui.create("tabbed_panel", self)
	tabs:SetAlignment(gui.ALIGNMENT_FILL)
	tabs:AddStyleClass("tabbed-panel--secondary")
	self:InitializeStats(tabs:AddTab(locale.get_text("mde_stats")))
	self:InitializeDisplay(tabs:AddTab(locale.get_text("mde_display")))
	self:InitializeTools(tabs:AddTab(locale.get_text("mde_tools")))
end
function gui.WIModelEditorInfo:InitializeStats(pTab)
	local list = gui.create("WITable", pTab)
	list:SetAlignment(gui.ALIGNMENT_FILL)
	list:SetScrollable(true)
	list:AddStyleClass("model-editor__stats")
	list:SetColumnWidth(0, 200)
	self.m_tStatRows = {}
	for i, stat in ipairs(STATS) do
		local row = list:AddRow()
		local label = row:SetValue(0, locale.get_text(stat[1]))
		label:AddStyleClass("model-editor__stat-label")
		row:SetValue(1, "")
		row:GetCell(1):AddStyleClass("table-cell--right")
		self.m_tStatRows[i] = row
	end
end

function gui.WIModelEditorInfo:InitializeDisplay(pTab)
	local scroll, content = self:CreateScrollContent(pTab)
	local controls = self:CreateControls(content):AddStyleClass("model-editor__form--toggles")
	for _, opt in ipairs(DISPLAY_OPTIONS) do
		local id, key, default = opt[1], opt[2], opt[3]
		self:AddToggle(controls, locale.get_text(key), id, default, function(el, checked)
			local pEditor = self:GetEditor()
			if util.is_valid(pEditor) then
				pEditor:ScheduleEntityForRendering()
			end
			self:CallCallbacks("OnOptionChanged", id, el, checked)
		end)
	end
end

function gui.WIModelEditorInfo:InitializeTools(pTab)
	local content = gui.create_vbox(pTab):AddStyleClass("model-editor__content")
	local controls = self:CreateControls(content)

	self.m_dmLods = self:AddDropDown(controls, locale.get_text("mde_lod_level"), "lod", function(dm, idx)
		local pEditor = self:GetEditor()
		if util.is_valid(pEditor) == false then
			return
		end
		pEditor:ScheduleEntityForRendering()
		pEditor:SetLOD(tonumber(dm:GetOptionValue(idx)))
	end)

	local teRotate = self:AddNumeric(controls, locale.get_text("mde_rotate"), "rotate", nil, nil, nil)
	teRotate:SetText("0 0 0")

	local row = gui.create_hbox(content):AddStyleClass("model-editor__button-row")
	local btRotate = gui.create("pfm_button", row)
	btRotate:SetText(locale.get_text("mde_rotate"))
	btRotate:AddCallback("OnPressed", function()
		local mdl = self:GetEditor():GetModel()
		if mdl == nil then
			return
		end
		local rot = string.split(teRotate:GetText(), " ")
		local ang = EulerAngles(tonumber(rot[1]) or 0.0, tonumber(rot[2]) or 0.0, tonumber(rot[3]) or 0.0)
		mdl:Rotate(ang:ToQuaternion())
	end)
	local btSave = gui.create("pfm_button", row)
	btSave:SetText(locale.get_text("save"))
	btSave:AddCallback("OnPressed", function() self:SaveModel() end)
end
function gui.WIModelEditorInfo:SaveModel()
	local mdl = self:GetEditor():GetModel()
	if mdl == nil then
		return
	end
	local mdlName = mdl:GetName()
	if #mdlName == 0 then
		console.print_warning("Unable to save model: Model has no name!")
		return
	end
	if mdl:Save(mdlName) == true then
		console.print("Successfully saved model as '" .. mdlName .. "'!")
	else
		console.print_warning("Unable to save model as '" .. mdlName .. "'!")
	end
end
function gui.WIModelEditorInfo:SetModel(mdl)
	local valid = util.is_valid(mdl)
	for i, stat in ipairs(STATS) do
		local row = self.m_tStatRows[i]
		if util.is_valid(row) then
			row:SetValue(1, valid and stat[2](mdl) or "")
			row:GetCell(1):ScheduleUpdate()
		end
	end
	if valid and util.is_valid(self.m_dmLods) then
		self.m_dmLods:ClearOptions()
		for i = 1, mdl:GetLODCount() do
			self.m_dmLods:AddOption(tostring(mdl:GetLOD(i - 1)))
		end
	end
end
gui.register("model_editor_info", gui.WIModelEditorInfo)
