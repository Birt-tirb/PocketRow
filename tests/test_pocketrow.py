"""Run PocketRow's offline Forever Lua 5.1 interaction checks with Python and Lupa."""

from pathlib import Path

from lupa.lua51 import LuaRuntime


TESTS = Path(__file__).resolve().parent
ADDON = TESTS.parent / "PocketRow"
MOCK = TESTS / "pocketrow_mock.lua"


def new_session(seed=None):
    runtime = LuaRuntime(unpack_returned_tuples=True)
    runtime.execute(MOCK.read_text(encoding="utf-8-sig"), name=MOCK.name)
    if seed is not None:
        runtime.execute(seed)
    namespace = runtime.table()
    manifest = (ADDON / "PocketRow.toc").read_text(encoding="utf-8-sig").splitlines()
    modules = [line.strip() for line in manifest if line.strip().lower().endswith(".lua")]
    assert modules, "The TOC must declare a Lua entry point"
    for module in modules:
        script = ADDON / module.replace("\\", "/")
        loader = runtime.compile(script.read_text(encoding="utf-8-sig"), name=module)
        loader("PocketRow", namespace)
    runtime.execute(
        """
        TestEvent("ADDON_LOADED", "PocketRow")
        TestEvent("PLAYER_LOGIN")
        TestEvent("PLAYER_ENTERING_WORLD", true, false)
        """
    )
    return runtime


def check(label, runtime, lua):
    runtime.execute(lua, name=label)
    print(f"PASS {label}")


def main():
    runtime = new_session()
    check("default first pin and three slots", runtime, """
        assert(PocketRowDB[1] == 6948 and not PocketRowDB[2] and not PocketRowDB[3])
        assert(PocketRowSlot1 and PocketRowSlot2 and PocketRowSlot3 and not PocketRowSlot4)
    """)
    check("row visible with combined backpack and hidden with individual bags", runtime, """
        OpenBackpack()
        assert(not PocketRowSlot1:IsVisible(), "row leaked onto an individual bag")
        CloseBackpack()
        ContainerFrameCombinedBags:Show()
        ContainerFrameCombinedBags:UpdateFrameSize()
        ContainerFrameCombinedBags:UpdateSearchBox()
        assert(PocketRowSlot1:IsVisible())
        ContainerFrameCombinedBags:Hide()
        assert(not PocketRowSlot1:IsVisible())
    """)
    check("default search spans from the grid edge to the sort button", runtime, """
        local bag = ContainerFrameCombinedBags
        bag:SetScale(0.85)
        bag:Show()
        for i = 1, 3 do
            bag:UpdateFrameSize()
            bag:UpdateSearchBox()
            assert(bag:GetHeight() == 507 and TestState.cropHeight == 507)
            local left, gap, height, width = TestSearchGeometry()
            assert(left >= 5 and left <= 15, "search left inset = " .. left)
            assert(gap >= -0.01 and gap <= 12, "gap to sort button = " .. gap)
            assert(math.abs(height - 18) < 0.01 and width > 390)
            assert(BagItemSearchBox:GetNumPoints() == 2)
        end
        bag:SetSize(530, bag:GetHeight())
        bag:UpdateSearchBox()
        local _, _, _, width = TestSearchGeometry()
        assert(width > 470, "search field did not expand with bag")
        bag:SetWidth(450)
    """)
    check("searchscale supports endpoints without moving the horizontal edges", runtime, """
        local bag = ContainerFrameCombinedBags
        local left0, gap0 = TestSearchGeometry()
        local height0 = bag:GetHeight()
        for _, percent in ipairs({75, 125, 150}) do
            TestSearchScale(tostring(percent))
            assert(PocketRowDB.searchScale == percent)
            local left, gap, height = TestSearchGeometry()
            assert(math.abs(left-left0) < 1 and math.abs(gap-gap0) < 1, "horizontal drift at " .. percent)
            assert(math.abs(height-18*percent/100) < 0.6, "search height at " .. percent .. " = " .. height)
            -- 20px native painted height becomes 30px; the stock sort lane already reserves 26px.
            if percent == 150 then assert(bag:GetHeight() >= height0+4, "enlarged search space missing") end
        end
        TestSearchScale("default")
        local _, _, height = TestSearchGeometry()
        assert((PocketRowDB.searchScale or 100) == 100 and math.abs(height-18) < 0.01)
        assert(bag:GetHeight() == height0, "old scaled layout persisted")
    """)
    check("gamepad and individual bags recover their native search field", runtime, """
        local bag = ContainerFrameCombinedBags
        TestSearchScale("150")
        TestState.gamepad = true
        bag:UpdateFrameSize()
        bag:UpdateSearchBox()
        assert(bag:GetHeight() == 450 and not PocketRowSlot1:IsVisible())
        assert(BagItemSearchBox:GetScale() == 1 and BagItemSearchBox:GetHeight() == 18)
        assert(BagItemSearchBox:GetNumPoints() == 2 and not BagItemAutoSortButton:IsShown())
        local _, _, _, x, y = BagItemSearchBox:GetPoint(1)
        assert(x == 62 and y == -37)
        TestState.gamepad = false
        bag:UpdateFrameSize()
        bag:UpdateSearchBox()
        assert(PocketRowSlot1:IsVisible())
        assert(math.abs(select(3, TestSearchGeometry()) - 27) < 0.01)
        bag:Hide()
        OpenBackpack()
        assert(BagItemSearchBox:GetParent() == ContainerFrame1)
        assert(BagItemSearchBox:GetScale() == 1 and BagItemSearchBox:GetHeight() == 18)
        assert(BagItemSearchBox:GetNumPoints() == 1 and BagItemSearchBox:GetWidth() == 96)
        _, _, _, x, y = BagItemSearchBox:GetPoint(1)
        assert(x == 42 and y == -37)
        CloseBackpack()
        bag:Show()
        bag:UpdateFrameSize()
        bag:UpdateSearchBox()
        assert(math.abs(select(3, TestSearchGeometry()) - 27) < 0.01)
        TestSearchScale("default")
    """)
    check("closed-bag changes apply on reopen and invalid inputs keep the last value", runtime, """
        local bag = ContainerFrameCombinedBags
        bag:Hide()
        TestSearchScale("137")
        for _, input in ipairs({"74", "151", "80.5", "abc"}) do
            TestSearchScale(input)
            assert(PocketRowDB.searchScale == 137)
        end
        bag:Show()
        bag:UpdateFrameSize()
        bag:UpdateSearchBox()
        local left, gap, height = TestSearchGeometry()
        assert(math.abs(height - 18*1.37) < 0.01 and gap >= 0 and left >= 5)
        TestSearchScale("default")
    """)
    check("bag drag pins chosen slots and replaces an existing pin", runtime, """
        TestState.counts[118], TestState.counts[117], TestState.counts[159] = 2, 4, 1
        TestDrag(PocketRowSlot2, 118)
        assert(PocketRowDB[2] == 118)
        TestDrag(PocketRowSlot2, 117)
        assert(PocketRowDB[2] == 117)
        TestDrag(PocketRowSlot3, 159)
        assert(PocketRowDB[3] == 159 and PocketRowDB[1] == 6948)
    """)
    check("clicked drop consumes the cursor without using the item", runtime, """
        local before = #TestState.uses
        TestState.cursor = {"item", 118, "|Hitem:118|h[Minor Healing Potion]|h"}
        TestClick(PocketRowSlot3, "LeftButton")
        assert(PocketRowDB[3] == 118 and not TestState.cursor)
        assert(#TestState.uses == before, "drop consumed an item")
    """)
    check("drag-release followed by a click in the same frame never consumes the item", runtime, """
        local before = #TestState.uses
        TestState.cursor = {"item", 118, "|Hitem:118|h[Minor Healing Potion]|h"}
        PocketRowSlot3:Fire("OnReceiveDrag")
        TestClick(PocketRowSlot3, "LeftButton")
        assert(not TestState.cursor and #TestState.uses == before)
    """)
    check("normal left click dispatches one item action", runtime, """
        local before = #TestState.uses
        TestClick(PocketRowSlot2, "LeftButton")
        assert(#TestState.uses == before + 1, "no native use or duplicate use")
        assert(TestState.uses[#TestState.uses] == "item:117")
    """)
    check("non-item cursor ignored on drag", runtime, """
        TestState.cursor = {"spell", 1, "spell", 133}
        PocketRowSlot2:Fire("OnReceiveDrag")
        assert(PocketRowDB[2] == 117)
        TestState.cursor = nil
    """)
    check("bag updates preserve pins when the last copy disappears", runtime, """
        assert(PocketRowSlot2.Count:IsShown() and tonumber(PocketRowSlot2.Count:GetText()) == 4)
        TestState.counts[117] = 0
        TestEvent("BAG_UPDATE_DELAYED")
        assert(PocketRowSlot2.icon.desaturated and PocketRowSlot2.Count:IsShown())
        assert(tonumber(PocketRowSlot2.Count:GetText()) == 0)
        local used = #TestState.uses
        TestClick(PocketRowSlot2, "LeftButton")
        assert(#TestState.uses == used, "out of stock action attempted")
        TestState.cooldowns[118] = {95, 15, true}
        TestEvent("BAG_UPDATE_COOLDOWN")
        local cd = PocketRowSlot3.cooldown.cooldown
        assert(cd and cd[1] == 95 and cd[2] == 15)
        TestState.cooldowns[118] = {0, 0, true}
        TestEvent("BAG_UPDATE_COOLDOWN")
        assert(not PocketRowSlot3.cooldown.cooldown)
        TestState.counts[117] = 1
        TestEvent("BAG_UPDATE_DELAYED")
        assert(not PocketRowSlot2.icon.desaturated and not PocketRowSlot2.Count:IsShown())
        assert(PocketRowDB[2] == 117 and PocketRowDB[3] == 118)
    """)
    check("combat blocks use, removal and replacement", runtime, """
        TestState.combat = true
        TestEvent("PLAYER_REGEN_DISABLED")
        local used = #TestState.uses
        TestClick(PocketRowSlot3, "LeftButton")
        TestClick(PocketRowSlot3, "RightButton")
        TestDrag(PocketRowSlot3, 159)
        assert(PocketRowDB[3] == 118 and #TestState.uses == used)
        TestState.cursor = nil
        TestState.combat = false
        TestEvent("PLAYER_REGEN_ENABLED")
    """)
    check("right click clears just that slot and never uses an item", runtime, """
        local used = #TestState.uses
        TestClick(PocketRowSlot3, "RightButton")
        assert(not PocketRowDB[3] and PocketRowDB[2] == 117 and PocketRowDB[1] == 6948)
        assert(#TestState.uses == used)
        assert(PocketRowSlot3.emptyMark:IsShown())
    """)
    seeded = new_session("PocketRowDB = {[2]=118, [3]=159, searchScale=125}")
    check("reload preserves pins, empty first slot, and per-character search scale", seeded, """
        assert(not PocketRowDB[1] and PocketRowDB[2] == 118 and PocketRowDB[3] == 159)
        assert(PocketRowDB.searchScale == 125)
        ContainerFrameCombinedBags:Show()
        ContainerFrameCombinedBags:UpdateFrameSize()
        ContainerFrameCombinedBags:UpdateSearchBox()
        assert(math.abs(select(3, TestSearchGeometry()) - 22.5) < 0.6)
    """)


if __name__ == "__main__":
    main()
