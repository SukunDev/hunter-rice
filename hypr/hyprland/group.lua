local vars = require("variables")
local c    = vars.colors

-- window groups: brass frame, crimson when locked, a bar of soft pills with the chosen tab in crimson
-- (the shell repaints these from the live palette: Theme.apply)
hl.config({
    group = {
        col = {
            border_active          = { colors = { "rgb(" .. c.glow .. ")", "rgb(" .. c.brass .. ")" }, angle = 90 },
            border_inactive        = "rgba(" .. c.brassD .. "CC)",
            border_locked_active   = { colors = { "rgb(" .. c.crimson .. ")", "rgb(" .. c.brassD .. ")" }, angle = 90 },
            border_locked_inactive = "rgba(" .. c.brassD .. "CC)",
        },
        groupbar = {
            font_family               = "Zen Maru Gothic",
            font_size                 = 11,
            gradients                 = true,
            gradient_round_only_edges = false,
            gradient_rounding         = 7,
            rounding                  = 7,
            height                    = 20,
            indicator_height          = 0,
            gaps_in                   = 4,
            gaps_out                  = 4,
            text_padding              = 12,
            text_color                = "rgb(" .. c.fg .. ")",
            col                       = {
                active          = "rgba(" .. c.crimson .. "E6)",
                inactive        = "rgba(" .. c.tile .. "E0)",
                locked_active   = "rgba(" .. c.brass .. "E6)",
                locked_inactive = "rgba(" .. c.tile .. "E0)",
            },
        },
    },
})
