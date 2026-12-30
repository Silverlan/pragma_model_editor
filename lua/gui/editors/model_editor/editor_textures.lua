-- SPDX-FileCopyrightText: (c) 2022 Silverlan <opensource@pragma-engine.com>
-- SPDX-License-Identifier: MIT

util.register_class("gui.WIModelEditorTextures", gui.Base, gui.WIModelEditorPanel)

local TEXTURE_COLUMNS = { { text = "id", width = 48 }, { text = "texture" }, { text = "material" } }
local PATH_COLUMNS = { { text = "id", width = 48 }, { text = "path" } }

function gui.WIModelEditorTextures:__init()
	gui.Base.__init(self)
	gui.WIModelEditorPanel.__init(self)
end
function gui.WIModelEditorTextures:OnInitialize()
	gui.Base.OnInitialize(self)
	self:AddStyleClass("model-editor")
	self.m_selectedTexture = ""
	self.m_shader = shader.get("mde_flat_animated")

	local tabs = gui.create("tabbed_panel", self)
	tabs:SetAlignment(gui.ALIGNMENT_FILL)
	tabs:AddStyleClass("tabbed-panel--secondary")

	-- Textures
	local texContent = gui.create_vbox(tabs:AddTab(locale.get_text("textures"))):AddStyleClass("model-editor__content")
	local pTextures = self:CreateTable(texContent, TEXTURE_COLUMNS)
	pTextures:SetMouseInputEnabled(true)
	pTextures:AddCallback("OnMouseEvent", function(el, button, action, mods)
		if self:IsValid() and button == input.MOUSE_BUTTON_RIGHT and action == input.STATE_PRESS then
			local menu = gui.open_context_menu()
			menu:AddItem(locale.get_text("mde_add_texture"), function() self:AddTexture() end)
			menu:AddItem(locale.get_text("mde_remove_selected"), function() self:RemoveSelectedTexture() end)
			menu:Update()
		end
	end)
	self.m_pTextures = pTextures

	local row = gui.create_hbox(texContent):AddStyleClass("model-editor__button-row")
	local btAdd = gui.create("pfm_button", row)
	btAdd:SetText(locale.get_text("mde_add_texture"))
	btAdd:AddCallback("OnPressed", function() self:AddTexture() end)
	local btRemove = gui.create("pfm_button", row)
	btRemove:SetText(locale.get_text("remove"))
	btRemove:AddCallback("OnPressed", function() self:RemoveSelectedTexture() end)
	local btRefresh = gui.create("pfm_button", row)
	btRefresh:SetText(locale.get_text("refresh"))
	btRefresh:AddCallback("OnPressed", function()
		if util.is_valid(self.m_model) then
			self.m_model:LoadMaterials()
			self:SetModel(self.m_model)
		end
	end)

	-- Material paths
	local pathContent = gui.create_vbox(tabs:AddTab(locale.get_text("mde_material_paths"))):AddStyleClass("model-editor__content")
	self.m_pTexturePaths = self:CreateTable(pathContent, PATH_COLUMNS)
	local pathRow = gui.create_hbox(pathContent):AddStyleClass("model-editor__button-row")
	local btRemovePath = gui.create("pfm_button", pathRow)
	btRemovePath:SetText(locale.get_text("remove"))
	btRemovePath:AddCallback("OnPressed", function() self:RemoveSelectedPath() end)
end
local hullColor = Color.LawnGreen:Copy()
hullColor.a = 128
hullColor = hullColor:ToVector4()

local dsColor = util.DataStream()
dsColor:WriteVector4(hullColor)

function gui.WIModelEditorTextures:AddTexture()
	local pDialog = gui.create_file_open_dialog(function(pDialog, fName)
		if self:IsValid() == false or util.is_valid(self.m_model) == false then
			return
		end
		fName = fName:sub(11) -- Path without "materials/"
		self.m_model:AddTexturePath(file.get_file_path(fName))
		self.m_model:AddMaterial(0, file.get_file_name(fName))
		self.m_model:LoadMaterials()
		self:SetModel(self.m_model)
	end)
	pDialog:SetRootPath("materials/")
	pDialog:SetExtensions({ "wmi", "vmt" })
	pDialog:Update()
end
function gui.WIModelEditorTextures:RemoveSelectedTexture()
	local pRow = self.m_pTextures:GetFirstSelectedRow()
	if util.is_valid(pRow) == false or util.is_valid(self.m_model) == false then
		return
	end
	self.m_model:RemoveTexture(tonumber(pRow:GetValue(0)) - 1)
	self:SetModel(self.m_model)
end
function gui.WIModelEditorTextures:RemoveSelectedPath()
	local pRow = self.m_pTexturePaths:GetFirstSelectedRow()
	if util.is_valid(pRow) == false or util.is_valid(self.m_model) == false then
		return
	end
	self.m_model:RemoveTexturePath(tonumber(pRow:GetValue(0)) - 1)
	self:SetModel(self.m_model)
end

function gui.WIModelEditorTextures:PrepareRendering(pModelView)
	if self:GetShowItems() == false then
		return
	end
	pModelView:ScheduleEntityForRendering(self.m_shader, nil, function(ent, mdl, mesh, subMesh, mat)
		return mat:GetName() == self.m_selectedTexture
	end)
end
function gui.WIModelEditorTextures:Render(drawCmd, cam)
	local pEditor = self:GetEditor()
	if self:GetShowItems() == false or self.m_shader == nil or util.is_valid(pEditor) == false then
		return
	end
	local pModelView = pEditor:GetModelView()
	if util.is_valid(pModelView) == false then
		return
	end

	local shaderTex = self.m_shader
	pModelView:RenderEntity(
		shaderTex,
		function(ent, mdl, meshGroupId, meshGroup, mesh, subMesh, mat)
			return (mat:GetName() == self.m_selectedTexture) and true or false
		end,
		drawCmd,
		function(shaderTex, drawCmd)
			return shaderTex:RecordPushConstants(dsColor, shader.TexturedLit3D.PUSH_CONSTANTS_USER_DATA_OFFSET)
		end
	)
end
function gui.WIModelEditorTextures:SetModel(mdl)
	self.m_model = mdl
	if util.is_valid(mdl) == false then
		return
	end
	local pPaths = self.m_pTexturePaths
	if util.is_valid(pPaths) == true then
		pPaths:Clear()
		for idx, path in ipairs(mdl:GetMaterialPaths()) do
			self:AddTableRow(pPaths, PATH_COLUMNS, { tostring(idx), path })
		end
	end

	local pTextures = self.m_pTextures
	if util.is_valid(pTextures) == true then
		pTextures:Clear()
		local mats = mdl:GetMaterials()
		for idx, tex in ipairs(mdl:GetMaterialNames()) do
			local mat = mats[idx]
			local matName = util.is_valid(mat) and mat:GetName() or locale.get_text("not_found")
			local pRow = self:AddTableRow(pTextures, TEXTURE_COLUMNS, { tostring(idx), tex, matName })
			pRow:AddCallback("OnSelected", function(pRow)
				if self:IsValid() == false then
					return
				end
				self:GetEditor():ScheduleEntityForRendering()
				self.m_selectedTexture = pRow:GetValue(2)
			end)
		end
	end
	local pEditor = self:GetEditor()
	if util.is_valid(pEditor) == true then
		pEditor:UpdateModel()
	end
end
gui.register("model_editor_textures", gui.WIModelEditorTextures)
