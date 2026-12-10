ix.npcBasicTemplates = ix.npcBasicTemplates or {}
local activeLineEditor

net.Receive("ixNPCBasicSpeech", function()
	local name = net.ReadString()
	local line = net.ReadString()
	local environment = net.ReadBool()

	if (environment) then
		if (ix.chat.classes and ix.chat.classes.it) then
			ix.chat.Send(LocalPlayer(), "it", line)
		else
			chat.AddText(Color(90, 170, 190, 255), "*** " .. line)
		end
	else
		local message = L2("icFormat", name, line) or string.format("%s говорит \"%s\"", name, line)
		chat.AddText(ix.config.Get("chatColor"), message)
	end
end)

local function sortedTemplateNames(templates)
	local names = {}

	for name in pairs(templates or {}) do
		names[#names + 1] = name
	end

	table.sort(names)
	return names
end

local function openLinesBrowser(templates)
	local frame = vgui.Create("DFrame")
	frame:SetSize(700, 500)
	frame:Center()
	frame:SetTitle("NPC Line Templates")
	frame:MakePopup()

	local list = vgui.Create("DListView", frame)
	list:Dock(LEFT)
	list:SetWide(230)
	list:AddColumn("Template")
	list:AddColumn("Lines")

	local linesList = vgui.Create("DListView", frame)
	linesList:Dock(FILL)
	linesList:DockMargin(8, 0, 0, 0)
	linesList:AddColumn("#"):SetFixedWidth(45)
	linesList:AddColumn("Line")

	for _, name in ipairs(sortedTemplateNames(templates)) do
		local lines = templates[name]
		list:AddLine(name, istable(lines) and #lines or 0)
	end

	list.OnRowSelected = function(_, _, row)
		local name = row:GetColumnText(1)
		linesList:Clear()

		for index, line in ipairs(templates[name] or {}) do
			linesList:AddLine(index, line)
		end
	end
end

local function openLinesEditor(templates)
	local frame = vgui.Create("DFrame")
	frame:SetSize(820, 560)
	frame:Center()
	frame:SetTitle("Редактирование разговоров статистов")
	frame:MakePopup()

	local list = vgui.Create("DListView", frame)
	list:Dock(LEFT)
	list:SetWide(220)
	list:AddColumn("Разговор")

	local editor = vgui.Create("DPanel", frame)
	editor:Dock(FILL)
	editor:DockMargin(8, 0, 0, 0)

	local nameEntry = vgui.Create("DTextEntry", editor)
	nameEntry:Dock(TOP)
	nameEntry:SetTall(28)
	nameEntry:SetPlaceholderText("Введите название разговора")

	local actions = vgui.Create("DPanel", editor)
	actions:Dock(BOTTOM)
	actions:SetTall(32)

	local newButton = vgui.Create("DButton", actions)
	newButton:Dock(LEFT)
	newButton:SetWide(90)
	newButton:SetText("New")

	local saveButton = vgui.Create("DButton", actions)
	saveButton:Dock(LEFT)
	saveButton:SetWide(100)
	saveButton:SetText("Save")

	local deleteButton = vgui.Create("DButton", actions)
	deleteButton:Dock(RIGHT)
	deleteButton:SetWide(100)
	deleteButton:SetText("Delete")

	local lineControls = vgui.Create("DPanel", editor)
	lineControls:Dock(BOTTOM)
	lineControls:SetTall(32)
	lineControls:DockMargin(0, 8, 0, 8)

	local removeLine = vgui.Create("DButton", lineControls)
	removeLine:Dock(RIGHT)
	removeLine:SetWide(95)
	removeLine:SetText("Убрать фразу")

	local updateLine = vgui.Create("DButton", lineControls)
	updateLine:Dock(RIGHT)
	updateLine:SetWide(90)
	updateLine:SetText("Обновить фразу")

	local addLine = vgui.Create("DButton", lineControls)
	addLine:Dock(RIGHT)
	addLine:SetWide(80)
	addLine:SetText("Добавить фразу")

	local lineEntry = vgui.Create("DTextEntry", lineControls)
	lineEntry:Dock(FILL)
	lineEntry:SetPlaceholderText("Напишите здесь фразу")

	local linesList = vgui.Create("DListView", editor)
	linesList:Dock(FILL)
	linesList:AddColumn("#"):SetFixedWidth(45)
	linesList:AddColumn("Фраза")

	local currentName
	local draftLines = {}

	local function populateLines()
		linesList:Clear()

		for index, line in ipairs(draftLines) do
			linesList:AddLine(index, line)
		end
	end

	local function populateList()
		list:Clear()
		for _, name in ipairs(sortedTemplateNames(templates)) do
			list:AddLine(name)
		end
	end

	activeLineEditor = {
		frame = frame,
		refresh = function(updatedTemplates)
			templates = updatedTemplates
			populateList()

			if (currentName and templates[currentName]) then
				draftLines = table.Copy(templates[currentName])
				nameEntry:SetText(currentName)
				populateLines()
			elseif (currentName) then
				currentName = nil
				draftLines = {}
				nameEntry:SetText("")
				lineEntry:SetText("")
				populateLines()
			end
		end
	}

	frame.OnClose = function()
		if (activeLineEditor and activeLineEditor.frame == frame) then
			activeLineEditor = nil
		end
	end

	list.OnRowSelected = function(_, _, row)
		currentName = row:GetColumnText(1)
		draftLines = table.Copy(templates[currentName] or {})
		nameEntry:SetText(currentName)
		lineEntry:SetText("")
		populateLines()
	end

	linesList.OnRowSelected = function(_, _, row)
		lineEntry:SetText(row:GetColumnText(2))
	end

	newButton.DoClick = function()
		currentName = nil
		draftLines = {}
		nameEntry:SetText("")
		lineEntry:SetText("")
		populateLines()
	end

	addLine.DoClick = function()
		local line = string.Trim(lineEntry:GetValue() or "")
		if (line == "") then
			LocalPlayer():Notify("Сначала напишите фразу.")
			return
		end

		draftLines[#draftLines + 1] = line
		lineEntry:SetText("")
		populateLines()
	end

	updateLine.DoClick = function()
		local selected = linesList:GetSelectedLine()
		local line = string.Trim(lineEntry:GetValue() or "")
		if (!selected or line == "") then
			LocalPlayer():Notify("Выберите фразу и ее замену.")
			return
		end

		draftLines[selected] = line
		lineEntry:SetText("")
		populateLines()
	end

	removeLine.DoClick = function()
		local selected = linesList:GetSelectedLine()
		if (!selected) then
			LocalPlayer():Notify("Выберите фразу для удаления.")
			return
		end

		table.remove(draftLines, selected)
		lineEntry:SetText("")
		populateLines()
	end

	saveButton.DoClick = function()
		local name = string.Trim(nameEntry:GetValue() or "")
		if (name == "" or #draftLines == 0) then
			LocalPlayer():Notify("Введите название разговора и как минимум одну фразу.")
			return
		end

		currentName = string.lower(name)
		net.Start("ixNPCBasicSaveTemplate")
			net.WriteString(name)
			net.WriteTable(draftLines)
		net.SendToServer()
	end

	deleteButton.DoClick = function()
		local name = string.lower(string.Trim(nameEntry:GetValue() or ""))
		if (name == "") then
			return
		end

		net.Start("ixNPCBasicDeleteTemplate")
			net.WriteString(name)
		net.SendToServer()
		currentName = nil
		draftLines = {}
		nameEntry:SetText("")
		lineEntry:SetText("")
		populateLines()
	end

	populateList()
end

net.Receive("ixNPCBasicShowLines", function()
	local templates = net.ReadTable() or {}
	ix.npcBasicTemplates = templates
	openLinesBrowser(templates)
end)

net.Receive("ixNPCBasicEditLines", function()
	local templates = net.ReadTable() or {}
	ix.npcBasicTemplates = templates
	openLinesEditor(templates)
end)

net.Receive("ixNPCBasicTemplatesUpdated", function()
	ix.npcBasicTemplates = net.ReadTable() or {}

	if (activeLineEditor and IsValid(activeLineEditor.frame)) then
		activeLineEditor.refresh(ix.npcBasicTemplates)
	end
end)

local function openEntityEditor(entity)
	if (!IsValid(entity)) then
		return
	end

	local frame = vgui.Create("DFrame")
	frame:SetSize(460, 450)
	frame:Center()
	frame:SetTitle("Изменить настройки статиста")
	frame:MakePopup()

	local form = vgui.Create("DPanel", frame)
	form:Dock(FILL)
	form:DockPadding(10, 10, 10, 8)

	local nameEntry = vgui.Create("DTextEntry", form)
	nameEntry:Dock(TOP)
	nameEntry:SetTall(26)
	nameEntry:SetPlaceholderText("Имя")
	nameEntry:SetText(entity:GetDisplayName())

	local modelRow = vgui.Create("DPanel", form)
	modelRow:Dock(TOP)
	modelRow:DockMargin(0, 6, 0, 0)
	modelRow:SetTall(26)

	local modelEntry = vgui.Create("DTextEntry", modelRow)
	modelEntry:Dock(FILL)
	modelEntry:SetText(entity:GetModel())

	local templateEntry = vgui.Create("DTextEntry", form)
	templateEntry:Dock(TOP)
	templateEntry:DockMargin(0, 6, 0, 0)
	templateEntry:SetTall(26)
	templateEntry:SetPlaceholderText("Название разговора")
	templateEntry:SetText(entity:GetTemplate())

	local factionLabel = vgui.Create("DLabel", form)
	factionLabel:Dock(TOP)
	factionLabel:SetTall(18)
	factionLabel:SetText("Отношение")

	local factionBox = vgui.Create("DComboBox", form)
	factionBox:Dock(TOP)
	factionBox:SetTall(26)

	local factionNames = {
		hostile = "Hostile",
		neutral = "Neutral",
		friendly = "Friendly"
	}
	local selectedFaction = factionNames[string.lower(tostring(entity:GetFaction() or ""))] or "Neutral"

	factionBox:AddChoice("Hostile", "Hostile")
	factionBox:AddChoice("Neutral", "Neutral")
	factionBox:AddChoice("Friendly", "Friendly")
	factionBox:SetValue(selectedFaction)
	factionBox.OnSelect = function(_, _, _, data)
		selectedFaction = data
	end

	local angles = entity:GetAngles()
	local pitchSlider = vgui.Create("DNumSlider", form)
	pitchSlider:Dock(TOP)
	pitchSlider:DockMargin(0, 6, 0, 0)
	pitchSlider:SetTall(36)
	pitchSlider:SetText("Наклон модели (Pitch)")
	pitchSlider:SetMinMax(-180, 180)
	pitchSlider:SetDecimals(1)
	pitchSlider:SetValue((angles.p + 180) % 360 - 180)

	local yawSlider = vgui.Create("DNumSlider", form)
	yawSlider:Dock(TOP)
	yawSlider:DockMargin(0, 6, 0, 0)
	yawSlider:SetTall(36)
	yawSlider:SetText("Направление модели (Yaw)")
	yawSlider:SetMinMax(-180, 180)
	yawSlider:SetDecimals(1)
	yawSlider:SetValue((angles.y + 180) % 360 - 180)

	local rollSlider = vgui.Create("DNumSlider", form)
	rollSlider:Dock(TOP)
	rollSlider:DockMargin(0, 6, 0, 0)
	rollSlider:SetTall(36)
	rollSlider:SetText("Наклон модели вбок (Roll)")
	rollSlider:SetMinMax(-180, 180)
	rollSlider:SetDecimals(1)
	rollSlider:SetValue((angles.r + 180) % 360 - 180)

	local environmentCheck = vgui.Create("DCheckBoxLabel", form)
	environmentCheck:Dock(TOP)
	environmentCheck:SetText("Фразы от третьего лица")
	environmentCheck:SetChecked(entity:GetEnvironment())

	local visibleNameCheck = vgui.Create("DCheckBoxLabel", form)
	visibleNameCheck:Dock(TOP)
	visibleNameCheck:SetText("Видимое имя")
	visibleNameCheck:SetChecked(entity:GetNetVar("npcBasicVisibleName", false))

	local invisibleCheck = vgui.Create("DCheckBoxLabel", form)
	invisibleCheck:Dock(TOP)
	invisibleCheck:SetText("Невидимый")
	invisibleCheck:SetChecked(entity:GetNetVar("npcBasicInvisible", false))

	local save = vgui.Create("DButton", form)
	save:Dock(BOTTOM)
	save:SetTall(30)
	save:SetText("Сохранить статиста")
	save.DoClick = function()
		net.Start("ixNPCBasicApplyEdit")
			net.WriteEntity(entity)
			net.WriteString(nameEntry:GetValue() or "")
			net.WriteString(modelEntry:GetValue() or "")
			net.WriteString(templateEntry:GetValue() or "")
			net.WriteString(selectedFaction)
			net.WriteBool(environmentCheck:GetChecked())
			net.WriteBool(visibleNameCheck:GetChecked())
			net.WriteBool(invisibleCheck:GetChecked())
			net.WriteFloat(pitchSlider:GetValue())
			net.WriteFloat(yawSlider:GetValue())
			net.WriteFloat(rollSlider:GetValue())
		net.SendToServer()

		frame:Close()
	end
end

function PLUGIN:ShouldPopulateEntityInfo(entity)
	if (IsValid(entity) and entity:GetClass() == "ix_npc_basic" and !entity:GetNetVar("npcBasicVisibleName", false)) then
		return false
	end
end

function PLUGIN:PopulateEntityInfo(entity, tooltip)
	if (entity:GetClass() != "ix_npc_basic" or !entity:GetNetVar("npcBasicVisibleName", false)) then
		return
	end

	local name = tooltip:AddRow("name")
	name:SetImportant()
	name:SetText(entity:GetDisplayName())
	name:SizeToContents()
end

net.Receive("ixNPCBasicOpenEdit", function()
	local entity = net.ReadEntity()
	openEntityEditor(entity)
end)

properties.Add("npc_basic_edit", {
	MenuLabel = "Изменить настройки статиста",
	Order = 400,
	MenuIcon = "icon16/user_edit.png",

	Filter = function(_, entity, client)
		return IsValid(entity)
			and entity:GetClass() == "ix_npc_basic"
			and IsValid(client)
			and client:IsAdmin()
	end,

	Action = function(_, entity)
		net.Start("ixNPCBasicRequestEdit")
			net.WriteEntity(entity)
		net.SendToServer()
	end
})

local function openSequenceMenu(entity)
	if (!IsValid(entity)) then
		return
	end

	local frame = vgui.Create("DFrame")
	frame:SetSize(520, 560)
	frame:Center()
	frame:SetTitle("Анимации статиста")
	frame:MakePopup()

	local search = vgui.Create("DTextEntry", frame)
	search:Dock(TOP)
	search:SetTall(26)
	search:SetPlaceholderText("Поиск анимаций...")

	local list = vgui.Create("DListView", frame)
	list:Dock(FILL)
	list:AddColumn("ID"):SetFixedWidth(55)
	list:AddColumn("Название анимации")

	local apply = vgui.Create("DButton", frame)
	apply:Dock(BOTTOM)
	apply:SetTall(32)
	apply:SetText("Применить анимацию")

	local sequences = {}
	for index = 0, entity:GetSequenceCount() - 1 do
		local name = entity:GetSequenceName(index)
		if (isstring(name) and name != "" and name != "Unknown") then
			sequences[#sequences + 1] = {
				id = index,
				name = name
			}
		end
	end

	local function populate(filter)
		filter = string.lower(filter or "")
		list:Clear()

		for _, sequence in ipairs(sequences) do
			if (filter == "" or string.find(string.lower(sequence.name), filter, 1, true)) then
				list:AddLine(sequence.id, sequence.name)
			end
		end
	end

	populate()

	search.OnChange = function()
		populate(search:GetValue())
	end

	apply.DoClick = function()
		local selected = list:GetSelectedLine()
		local row = selected and list:GetLine(selected)
		local sequence = row and row:GetColumnText(2)
		if (!sequence or sequence == "") then
			LocalPlayer():Notify("Сначала выберете анимацию.")
			return
		end

		net.Start("ixNPCBasicSetSequence")
			net.WriteEntity(entity)
			net.WriteString(sequence)
		net.SendToServer()
		frame:Close()
	end
end

properties.Add("npc_basic_sequences", {
	MenuLabel = "Анимации статиста",
	Order = 401,
	MenuIcon = "icon16/film.png",

	Filter = function(_, entity, client)
		return IsValid(entity)
			and entity:GetClass() == "ix_npc_basic"
			and IsValid(client)
			and client:IsAdmin()
	end,

	Action = function(_, entity)
		openSequenceMenu(entity)
	end
})
