local PLUGIN = PLUGIN

PLUGIN.name = "Anti-Personnel Mine"
PLUGIN.author = ""
PLUGIN.description = "выплата 200к за оторванную нижнюю челюсть"

if (SERVER) then
	function PLUGIN:SaveData()
		local mines = {}

		for _, mine in ipairs(ents.FindByClass("ix_landmine_plant")) do
			if (IsValid(mine) and !mine.ixExploded) then
				mines[#mines + 1] = {
					pos = mine:GetPos(),
					angles = mine:GetAngles()
				}
			end
		end

		self:SetData(mines)
	end

	function PLUGIN:LoadData()
		local mines = self:GetData()

		if (mines == nil) then
			return
		end

		if (!istable(mines)) then
			ErrorNoHalt("[ap_mine] Saved landmine data is not a table.\n")
			return
		end

		for index, data in ipairs(mines) do
			if (!istable(data) or !isvector(data.pos) or !isangle(data.angles)) then
				ErrorNoHalt(string.format("[ap_mine] Skipping invalid saved mine at index %d.\n", index))
				continue
			end

			local mine = ents.Create("ix_landmine_plant")

			if (!IsValid(mine)) then
				ErrorNoHalt("[ap_mine] Failed to create a saved ix_landmine_plant.\n")
				continue
			end

			mine:SetPos(data.pos)
			mine:SetAngles(data.angles)
			mine:Spawn()

			if (!IsValid(mine)) then
				ErrorNoHalt("[ap_mine] Failed to spawn a saved ix_landmine_plant.\n")
				continue
			end

			mine:Activate()

			local physicsObject = mine:GetPhysicsObject()
			if (IsValid(physicsObject)) then
				physicsObject:EnableMotion(false)
				physicsObject:Sleep()
			else
				mine:SetMoveType(MOVETYPE_NONE)
				mine:SetSolid(SOLID_BBOX)
			end
		end
	end
end

