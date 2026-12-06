local function Quote(str)
    return "\"" .. tostring(str) .. "\""
end

ix.command.Add("Menu", {
    description = "Открыть ULX меню.",
    arguments = {},
    OnRun = function(self, client)
        client:ConCommand("ulx menu")
    end
})

ix.command.Add("Pm", {
    description = "Отправить личное сообщение игроку.",
    arguments = {
        ix.type.character,
        ix.type.string,
    },
    OnRun = function(self, client, who, message)
        client:ConCommand("ulx psay " .. Quote(who:GetPlayer():Nick()) .. " " .. Quote(message))
    end
})

ix.command.Add("Say", {
    description = "Отправить всем сообщение на сервере.",
    arguments = {
        ix.type.string,
    },
    OnRun = function(self, client, message)
        client:ConCommand("ulx tsay " .. Quote(message))
    end
})

ix.command.Add("Csay", {
    description = "Отправить всем сообщение на сервере по центру экрана.",
    arguments = {
        ix.type.string,
    },
    OnRun = function(self, client, message)
        client:ConCommand("ulx csay " .. Quote(message))
    end
})

ix.command.Add("Mute", {
    description = "Заглушить игрока.",
    arguments = {
        ix.type.character,
    },
    OnRun = function(self, client, who)
        client:ConCommand("ulx mute " .. Quote(who:GetPlayer():Nick()))
    end
})

ix.command.Add("Unmute", {
    description = "Снять глушение с игрока.",
    arguments = {
        ix.type.character,
    },
    OnRun = function(self, client, who)
        client:ConCommand("ulx unmute " .. Quote(who:GetPlayer():Nick()))
    end
})

ix.command.Add("Slap", {
    description = "Шлепнуть игрока.",
    arguments = {
        ix.type.character,
        bit.bor(ix.type.number, ix.type.optional)
    },
    OnRun = function(self, client, who, damage)
        client:ConCommand("ulx slap " .. Quote(who:GetPlayer():Nick()) .. " " .. (damage or ""))
    end
})

ix.command.Add("Kick", {
    description = "Кикнуть игрока с сервера.",
    arguments = {
        ix.type.character,
        ix.type.string
    },
    OnRun = function(self, client, who, reason)
        client:ConCommand("ulx kick " .. Quote(who:GetPlayer():Nick()) .. " " .. Quote(reason))
    end
})

ix.command.Add("Ban", {
    description = "Забанить игрока.",
    arguments = {
        ix.type.character,
        ix.type.number,
        ix.type.string
    },
    OnRun = function(self, client, who, minutes, reason)
        client:ConCommand("ulx ban " .. Quote(who:GetPlayer():Nick()) .. " " .. minutes .. " " .. Quote(reason))
    end
})

ix.command.Add("Unban", {
    description = "Разбанить игрока (по STEAMID).",
    arguments = {
        ix.type.string
    },
    OnRun = function(self, client, steamid)
        client:ConCommand("ulx unban " .. Quote(steamid))
    end
})

ix.command.Add("Bring", {
    description = "Телепортировать игрока к себе.",
    arguments = {
        ix.type.character
    },
    OnRun = function(self, client, who)
        client:ConCommand("ulx bring " .. Quote(who:GetPlayer():Nick()))
    end
})

ix.command.Add("Goto", {
    description = "Телепортироваться к игроку.",
    arguments = {
        ix.type.character
    },
    OnRun = function(self, client, who)
        client:ConCommand("ulx goto " .. Quote(who:GetPlayer():Nick()))
    end
})

ix.command.Add("Return", {
    description = "Вернуть игрока на прежнюю позицию.",
    arguments = {
        ix.type.character
    },
    OnRun = function(self, client, who)
        client:ConCommand("ulx return " .. Quote(who:GetPlayer():Nick()))
    end
})

ix.command.Add("Freeze", {
    description = "Заморозить игрока на месте.",
    arguments = {
        ix.type.character
    },
    OnRun = function(self, client, who)
        client:ConCommand("ulx freeze " .. Quote(who:GetPlayer():Nick()))
    end
})

ix.command.Add("Unfreeze", {
    description = "Разморозить игрока.",
    arguments = {
        ix.type.character
    },
    OnRun = function(self, client, who)
        client:ConCommand("ulx unfreeze " .. Quote(who:GetPlayer():Nick()))
    end
})

ix.command.Add("God", {
    description = "Включить бессмертие игроку.",
    arguments = {
        ix.type.character
    },
    OnRun = function(self, client, who)
        client:ConCommand("ulx god " .. Quote(who:GetPlayer():Nick()))
    end
})

ix.command.Add("Ungod", {
    description = "Отключить бессмертие игроку.",
    arguments = {
        ix.type.character
    },
    OnRun = function(self, client, who)
        client:ConCommand("ulx ungod " .. Quote(who:GetPlayer():Nick()))
    end
})

ix.command.Add("Hp", {
    description = "Установить количество HP игроку.",
    arguments = {
        ix.type.character,
        ix.type.number
    },
    OnRun = function(self, client, who, hp)
        client:ConCommand("ulx hp " .. Quote(who:GetPlayer():Nick()) .. " " .. hp)
    end
})

ix.command.Add("Armor", {
    description = "Установить количество брони игроку.",
    arguments = {
        ix.type.character,
        ix.type.number
    },
    OnRun = function(self, client, who, armor)
        client:ConCommand("ulx armor " .. Quote(who:GetPlayer():Nick()) .. " " .. armor)
    end
})

ix.command.Add("Noclip", {
    description = "Включить No-Clip.",
    arguments = {
        ix.type.character
    },
    OnRun = function(self, client, who)
        client:ConCommand("ulx noclip " .. Quote(who:GetPlayer():Nick()))
    end
})

ix.command.Add("Teleport", {
    description = "Телепортировать игрока на точку, куда вы смотрите.",
    arguments = {
        ix.type.character
    },
    OnRun = function(self, client, who)
        client:ConCommand("ulx teleport " .. Quote(who:GetPlayer():Nick()))
    end
})