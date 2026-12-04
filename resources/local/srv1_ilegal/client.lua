-- srv1_ilegal - cliente (so desenha e pede; quem decide e o servidor)
--
-- /ilegal e registrado no SERVIDOR (server.lua). Aqui so recebemos o estado
-- revelado/escondido, desenhamos o cone invertido + texto 3D e, quando o
-- jogador esta em cima do ponto, mostramos [E] e pedimos para abrir a loja.

local ativo = false
local promptAberto = false

local function esconderPrompt()
    if promptAberto then
        lib.hideTextUI()
        promptAberto = false
    end
end

local function drawText3D(x, y, z, text)
    SetDrawOrigin(x, y, z, 0)
    SetTextScale(0.0, Config.MercadoNegro.textScale or 0.42)
    SetTextFont(4)
    SetTextProportional(true)
    SetTextColour(255, 60, 60, 255)
    SetTextOutline()
    SetTextCentre(true)
    SetTextEntry('STRING')
    AddTextComponentString(text)
    DrawText(0.0, 0.0)
    ClearDrawOrigin()
end

RegisterNetEvent('srv1_ilegal:cliente:revelar', function(estado)
    ativo = estado and true or false
    if not ativo then esconderPrompt() end

    lib.notify({
        title = Config.MercadoNegro.label,
        description = ativo
            and 'Ponto revelado. Va ate o local e aperte E.'
            or 'Ponto escondido.',
        type = ativo and 'success' or 'inform',
    })
end)

CreateThread(function()
    while true do
        local ped = cache.ped
        if not ped or ped == 0 or not ativo then
            esconderPrompt()
            Wait(500)
        else
            local p = Config.MercadoNegro
            local coords = GetEntityCoords(ped)
            local dist = #(coords - p.coords)

            if dist < p.markerDistance then
                DrawMarker(
                    p.marker.type,
                    p.coords.x, p.coords.y, p.coords.z + p.markerZOffset,
                    0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                    p.marker.scale.x, p.marker.scale.y, p.marker.scale.z,
                    p.marker.color[1], p.marker.color[2], p.marker.color[3], p.marker.color[4],
                    false, false, 2, true, nil, nil, false
                )

                if dist < p.textDistance then
                    drawText3D(p.coords.x, p.coords.y, p.coords.z + p.textHeight, p.label)
                end

                if dist < p.interagirDistance then
                    -- Com o inventario aberto o [E] nao deve reaparecer por
                    -- cima da loja (o jogador continua dentro dos 3 m).
                    if LocalPlayer.state.invOpen then
                        esconderPrompt()
                    else
                        if not promptAberto then
                            lib.showTextUI('[E] Abrir ' .. p.label, {
                                icon = 'fas fa-skull',
                                position = 'left-center',
                            })
                            promptAberto = true
                        end

                        if IsControlJustReleased(0, 38) then
                            esconderPrompt()
                            TriggerServerEvent('srv1_ilegal:server:abrir')
                        end
                    end
                else
                    esconderPrompt()
                end

                Wait(0)
            else
                esconderPrompt()
                Wait(300)
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end
    esconderPrompt()
end)
