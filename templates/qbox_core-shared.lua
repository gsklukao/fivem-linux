return {
    serverName = 'Server',
    defaultSpawn = vec4(-540.58, -212.02, 37.65, 208.88),
    notifyPosition = 'top-right', -- 'top' | 'top-right' | 'top-left' | 'bottom' | 'bottom-right' | 'bottom-left'
    ---@type { name: string, amount: integer, metadata: fun(source: number): table }[]
    -- F4c: o metadata do documento vem do servidor (qbx_idcard le
    -- charinfo do player e devolve o table). Sem qbx_idcard rodando isso
    -- estoura assert na criacao do personagem - por isso o ensure dele
    -- vem antes do primeiro login.
    starterItems = {
        { name = 'phone', amount = 1 },
        {
            name = 'id_card',
            amount = 1,
            metadata = function(source)
                return exports.qbx_idcard:GetMetaLicense(source, 'id_card')
            end,
        },

    }
}
