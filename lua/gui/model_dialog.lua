-- SPDX-FileCopyrightText: (c) 2022 Silverlan <opensource@pragma-engine.com>
-- SPDX-License-Identifier: MIT

include("/gui/wifileexplorer.lua")
include("/gui/editors/model_editor/wimodelviewer.lua")
include("/gui/dialog.lua")
include("/gui/pfm/catalogs/model_catalog.lua")

local ModelDialog = util.register_class("gui.ModelDialog", gui.Base)
function ModelDialog:OnInitialize()
	gui.Base.OnInitialize(self)
	self:AddStyleClass("model-dialog")

	local content = gui.create_vbox(self):AddStyleClass("model-dialog__content-area")

	local titleBar = gui.create_hbox(content):AddStyleClass("dialog__title-bar")
	local title = gui.create("WIText", titleBar)
	title:SetText(gui.Loc("mde_select_model"))

	local body = gui.create_hbox(content):AddStyleClass("model-dialog__body")

	local mdlCatalog = gui.create("pfm_model_catalog", body)
	local explorer = mdlCatalog:GetExplorer()
	explorer:AddCallback("OnIconAdded", function(explorer, icon)
		if icon:IsDirectory() == false then
			icon:AddCallback("OnSelectionChanged", function(icon, selected)
				if icon:IsNativeAsset() == false then
					icon:Reload(true)
				end
				local mdlPath = util.Path(icon:GetAsset())
				mdlPath:PopFront()
				self:SetModel(mdlPath:GetString())
				return util.EVENT_REPLY_HANDLED
			end)
			icon:AddCallback("OnDoubleClick", function(icon)
				self:CallCallbacks("OnFileSelected", self:GetModelName())
				self:Close(gui.DIALOG_RESULT_OK)
			end)
		end
	end)
	self.m_pFileList = mdlCatalog

	local resizer = gui.create("resizer", body)
	self.m_mdlViewer = gui.create("model_viewer", body)

	local footer = gui.create_hbox(content):AddStyleClass("dialog__footer")
	local btOpen = gui.create("WIButton", footer):AddStyleClass("dialog__button")
	btOpen:SetText(locale.get_text("open"))
	btOpen:AddCallback("OnPressed", function()
		self:CallCallbacks("OnFileSelected", self:GetModelName())
		self:Close(gui.DIALOG_RESULT_OK)
	end)
	local btCancel = gui.create("WIButton", footer):AddStyleClass("dialog__button")
	btCancel:SetText(locale.get_text("cancel"))
	btCancel:AddCallback("OnPressed", function()
		if self.m_fResultHandler ~= nil then
			self.m_fResultHandler(gui.DIALOG_RESULT_CANCELLED)
		end
		self:Close(gui.DIALOG_RESULT_CANCELLED)
	end)

	resizer:SetFraction(0.45)
	self:SetSize(1210, 781)
end
function ModelDialog:ImportModel(fileName)
	local f = file.open(fileName, bit.bor(file.OPEN_MODE_READ, file.OPEN_MODE_BINARY))
	if f == nil then
		return
	end
	local ext = file.get_file_extension(fileName)
	local mdl
	-- TODO: Streamline this and allow custom importers
	local mdlName = file.get_file_name(file.remove_file_extension(fileName))
	if ext == "pmx" then
		local r = engine.load_library("mmd/pr_mmd")
		if r ~= true then
			console.print_warning("Unable to load MikuMikuDance module: " .. r)
			return
		end
		mdl = game.create_model(mdlName)
		local success = import.import_pmx(f, mdl)
		f:Close()
		if success == false then
			return
		end

		-- Attempt to import textures as well
		local texturePath = file.get_file_path(fileName) -- TODO: Use whichever directories are selected as texture path?
		asset.import_material_textures(mdl, { texturePath })
	else
		local subMeshes, textures = import.import_model_asset(f)
		f:Close()
		if subMeshes == nil then
			return
		end

		print("Number of meshes found: ", #subMeshes)
		print("Number of textures used by model: ", #textures)
		print("Generating model...")
		mdl = game.create_model(mdlName)
		local meshGroup = mdl:GetMeshGroup(0)

		local mesh = game.Model.Mesh.Create()
		for _, subMesh in ipairs(subMeshes) do
			mesh:AddSubMesh(subMesh)
			print(
				"Added mesh with "
					.. subMesh:GetVertexCount()
					.. " vertices and "
					.. subMesh:GetTriangleCount()
					.. " triangles."
			)
		end
		meshGroup:AddMesh(mesh)

		local matPath = "models/" .. mdlName .. "/"
		print("Adding material path " .. matPath)
		for _, tex in ipairs(textures) do
			local texPath = matPath .. tex
			local mat = asset.generate_material(texPath, {
				albedoMap = texPath,
			})
			print("Adding albedo map " .. texPath)
			mdl:AddMaterial(0, mat)
		end

		local texturePath = file.get_file_path(fileName) -- TODO: Use whichever directories are selected as texture path?
		print("Importing with texture path " .. texturePath)
		asset.import_material_textures(mdl, { texturePath })

		-- Assign white material to any meshes that don't have a valid material
		local numMats = mdl:GetMaterialCount()
		print("Mat Count: ", numMats)
		local matWhiteIdx
		for _, subMesh in ipairs(subMeshes) do
			local matIdx = subMesh:GetSkinTextureIndex()
			print("Mesh mat idx: ", matIdx)
			if matIdx >= numMats then
				if matWhiteIdx == nil then
					local matWhite = game.load_material("white")
					matWhiteIdx = mdl:AddMaterial(0, matWhite)
					numMats = mdl:GetMaterialCount()
				end
				print("Assigning white material...", matWhiteIdx)
				subMesh:SetSkinTextureIndex(matWhiteIdx)
			end
		end
	end
	mdl:Update(game.Model.FUPDATE_ALL)
	self:SetModel(mdl)
end
function ModelDialog:Close(result)
	gui.close_dialog()
	if self.m_fResultHandler == nil then
		return
	end
	if result == gui.DIALOG_RESULT_OK then
		local mdlName = self:GetModelName()
		if mdlName == nil then
			self.m_fResultHandler(gui.DIALOG_RESULT_NO_SELECTION)
		else
			self.m_fResultHandler(gui.DIALOG_RESULT_OK, mdlName)
		end
		return
	end
	self.m_fResultHandler(result)
end
function ModelDialog:SetResultHandler(fResultHandler)
	self.m_fResultHandler = fResultHandler
end
function ModelDialog:GetModelName()
	return self.m_modelName
end
function ModelDialog:SetModel(modelName)
	if type(modelName) == "string" then
		self.m_modelName = modelName
		self.m_mdlViewer:SetModel(modelName)
		return
	end
	self.m_modelName = "import"
	self.m_mdlViewer:SetModel(modelName)
end
gui.register("model_dialog", ModelDialog)

gui.open_model_dialog = function(resultHandler, parent)
	local dialog, frame, el = gui.create_dialog(function()
		local el = gui.create("model_dialog")
		el:SetResultHandler(resultHandler)
		return el
	end, parent, nil, nil, Vector2i(1210, 781))
	frame:GetDragArea():SetHeight(24) -- See ".dialog__title-bar" style class; TODO: Handle this another way
	return dialog, frame, el
end
