describe("input module", function()
    local Input
    local ffi, C
    setup(function()
        require("commonrequire")
        ffi = require("ffi")
        C = ffi.C
        require("ffi/linux_input_h")
        Input = require("device").input
    end)

    describe("handleTouchEvPhoenix", function()
--[[
-- a touch looks something like this (from H2Ov1)
Event: time 1510346968.993890, type 3 (EV_ABS), code 57 (ABS_MT_TRACKING_ID), value 1
Event: time 1510346968.994362, type 3 (EV_ABS), code 48 (ABS_MT_TOUCH_MAJOR), value 1
Event: time 1510346968.994384, type 3 (EV_ABS), code 50 (ABS_MT_WIDTH_MAJOR), value 1
Event: time 1510346968.994399, type 3 (EV_ABS), code 53 (ABS_MT_POSITION_X), value 1012
Event: time 1510346968.994409, type 3 (EV_ABS), code 54 (ABS_MT_POSITION_Y), value 914
Event: time 1510346968.994420, ++++++++++++++ SYN_MT_REPORT ++++++++++++
Event: time 1510346968.994429, -------------- SYN_REPORT ------------
Event: time 1510346969.057898, type 3 (EV_ABS), code 57 (ABS_MT_TRACKING_ID), value 1
Event: time 1510346969.058251, type 3 (EV_ABS), code 48 (ABS_MT_TOUCH_MAJOR), value 1
Event: time 1510346969.058417, type 3 (EV_ABS), code 50 (ABS_MT_WIDTH_MAJOR), value 1
Event: time 1510346969.058436, type 3 (EV_ABS), code 53 (ABS_MT_POSITION_X), value 1012
Event: time 1510346969.058446, type 3 (EV_ABS), code 54 (ABS_MT_POSITION_Y), value 915
Event: time 1510346969.058456, ++++++++++++++ SYN_MT_REPORT ++++++++++++
Event: time 1510346969.058464, -------------- SYN_REPORT ------------
Event: time 1510346969.066903, type 3 (EV_ABS), code 57 (ABS_MT_TRACKING_ID), value 1
Event: time 1510346969.067102, type 3 (EV_ABS), code 48 (ABS_MT_TOUCH_MAJOR), value 1
Event: time 1510346969.067260, type 3 (EV_ABS), code 50 (ABS_MT_WIDTH_MAJOR), value 1
Event: time 1510346969.067415, type 3 (EV_ABS), code 53 (ABS_MT_POSITION_X), value 1010
Event: time 1510346969.067433, type 3 (EV_ABS), code 54 (ABS_MT_POSITION_Y), value 918
Event: time 1510346969.067443, ++++++++++++++ SYN_MT_REPORT ++++++++++++
Event: time 1510346969.067451, -------------- SYN_REPORT ------------
Event: time 1510346969.076230, type 3 (EV_ABS), code 57 (ABS_MT_TRACKING_ID), value 1
Event: time 1510346969.076549, type 3 (EV_ABS), code 48 (ABS_MT_TOUCH_MAJOR), value 0
Event: time 1510346969.076714, type 3 (EV_ABS), code 50 (ABS_MT_WIDTH_MAJOR), value 0
Event: time 1510346969.076869, type 3 (EV_ABS), code 53 (ABS_MT_POSITION_X), value 1010
Event: time 1510346969.076887, type 3 (EV_ABS), code 54 (ABS_MT_POSITION_Y), value 918
Event: time 1510346969.076898, ++++++++++++++ SYN_MT_REPORT ++++++++++++
Event: time 1510346969.076908, -------------- SYN_REPORT ------------
]]
        it("should set cur_slot correctly", function()
            local ev
            ev = {
                type = C.EV_ABS,
                code = C.ABS_MT_TRACKING_ID,
                value = 1,
            }
            Input:handleTouchEvPhoenix(ev)
            assert.is_equal(1, Input.cur_slot)
            ev = {
                type = C.EV_ABS,
                code = C.ABS_MT_TOUCH_MAJOR,
                value = 1,
            }
            Input:handleTouchEvPhoenix(ev)
            assert.is_equal(1, Input.cur_slot)
            ev = {
                type = C.EV_ABS,
                code = C.ABS_MT_WIDTH_MAJOR,
                value = 1,
            }
            Input:handleTouchEvPhoenix(ev)
            assert.is_equal(1, Input.cur_slot)
            ev = {
                type = C.EV_ABS,
                code = C.ABS_MT_POSITION_X,
                value = 1012,
            }
            Input:handleTouchEvPhoenix(ev)
            assert.is_equal(1, Input.cur_slot)
            ev = {
                type = C.EV_ABS,
                code = C.ABS_MT_POSITION_Y,
                value = 914,
            }
            Input:handleTouchEvPhoenix(ev)
            assert.is_equal(1, Input.cur_slot)

            -- EV_SYN
            -- depends on gesture_detector
            --[[
            ev = {
                type = C.EV_SYN,
                code = C.SYN_REPORT,
                value = 0,
            }
            Input:handleTouchEvPhoenix(ev)
            assert.is_equal(1, Input.cur_slot)
            ]]

            -- this value=2 stuff doesn't happen IRL, just testing logic
            ev = {
                type = C.EV_ABS,
                code = C.ABS_MT_TRACKING_ID,
                value = 2,
            }
            Input:handleTouchEvPhoenix(ev)
            assert.is_equal(2, Input.cur_slot)
            ev = {
                type = C.EV_ABS,
                code = C.ABS_MT_TOUCH_MAJOR,
                value = 2,
            }
            Input:handleTouchEvPhoenix(ev)
            assert.is_equal(2, Input.cur_slot)
            ev = {
                type = C.EV_ABS,
                code = C.ABS_MT_WIDTH_MAJOR,
                value = 2,
            }
            Input:handleTouchEvPhoenix(ev)
            assert.is_equal(2, Input.cur_slot)
            ev = {
                type = C.EV_ABS,
                code = C.ABS_MT_POSITION_X,
                value = 1012,
            }
            Input:handleTouchEvPhoenix(ev)
            assert.is_equal(2, Input.cur_slot)
            ev = {
                type = C.EV_ABS,
                code = C.ABS_MT_POSITION_Y,
                value = 914,
            }
            Input:handleTouchEvPhoenix(ev)
            assert.is_equal(2, Input.cur_slot)
        end)
    end)

    describe("G7S physical page key repeat suppression", function()
        local old_enabled
        local old_state

        setup(function()
            old_enabled = Input.disable_g7s_page_key_repeat
            old_state = Input.g7s_page_key_down
            Input.disable_g7s_page_key_repeat = true
            Input.g7s_page_key_down = {}
        end)

        teardown(function()
            Input.disable_g7s_page_key_repeat = old_enabled
            Input.g7s_page_key_down = old_state
        end)

        it("allows one press, suppresses duplicate DOWN and repeat, then allows the next press after UP", function()
            local ev = { code = 24, value = 1 }
            assert.is_false(Input:shouldIgnoreG7SPageKeyEvent(ev, "LPgBack"))

            -- Some Android paths may report a held-key repeat as another DOWN.
            assert.is_true(Input:shouldIgnoreG7SPageKeyEvent(ev, "LPgBack"))
            assert.is_true(Input:shouldIgnoreG7SPageKeyEvent({ code = 24, value = 2 }, "LPgBack"))

            assert.is_false(Input:shouldIgnoreG7SPageKeyEvent({ code = 24, value = 0 }, "LPgBack"))
            assert.is_false(Input:shouldIgnoreG7SPageKeyEvent(ev, "LPgBack"))
            assert.is_false(Input:shouldIgnoreG7SPageKeyEvent({ code = 24, value = 0 }, "LPgBack"))
        end)

        it("tracks forward and backward keys independently", function()
            Input.g7s_page_key_down = {}
            assert.is_false(Input:shouldIgnoreG7SPageKeyEvent({ code = 24, value = 1 }, "LPgBack"))
            assert.is_false(Input:shouldIgnoreG7SPageKeyEvent({ code = 25, value = 1 }, "LPgFwd"))
            assert.is_true(Input:shouldIgnoreG7SPageKeyEvent({ code = 24, value = 1 }, "LPgBack"))
            assert.is_true(Input:shouldIgnoreG7SPageKeyEvent({ code = 25, value = 1 }, "LPgFwd"))

            Input:shouldIgnoreG7SPageKeyEvent({ code = 24, value = 0 }, "LPgBack")
            Input:shouldIgnoreG7SPageKeyEvent({ code = 25, value = 0 }, "LPgFwd")
        end)

        it("does not suppress other keys or when the G7S guard is disabled", function()
            Input.g7s_page_key_down = {}
            assert.is_false(Input:shouldIgnoreG7SPageKeyEvent({ code = 115, value = 2 }, "LPgBack"))
            Input.disable_g7s_page_key_repeat = false
            assert.is_false(Input:shouldIgnoreG7SPageKeyEvent({ code = 24, value = 2 }, "LPgBack"))
            Input.disable_g7s_page_key_repeat = true
        end)
    end)

end)
