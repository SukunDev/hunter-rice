-- RISE · Sunbreak — Hyprland binds for the RISE shell's own panels. Loaded from ~/.config/hypr/user.lua:
--   dofile(os.getenv("HOME") .. "/Documents/theme/mh/hypr/rise.lua")
-- (install.sh adds that line). Under glyph these globals simply do nothing.

-- ============================================================
-- RISE · Sunbreak: Hunting Map (workspace overview) on Super+Tab.
-- Super+Tab wasn't bound; register the launcher interrupt too, or a Super tap would open the launcher after it.
-- Under glyph the global does nothing (glyph has no overview).
-- Super+Tab opens it; Tab again (Shift+Tab back) steps through the zones, Super held or not; Enter / a click goes there.
hl.bind("SUPER + Tab", hl.dsp.global("shell:launcherInterrupt"), { non_consuming = true })
hl.bind("SUPER + Tab", hl.dsp.global("shell:overviewNext"), { repeating = true })
hl.bind("SUPER + SHIFT + Tab", hl.dsp.global("shell:launcherInterrupt"), { non_consuming = true })
hl.bind("SUPER + SHIFT + Tab", hl.dsp.global("shell:overviewPrev"), { repeating = true })
-- (Hyprland sends no Super-release bind once another key was pressed, so letting go of Super can't be the "go")

-- ============================================================
-- RISE · Sunbreak: Alt-Tab window switcher (cards with live thumbnails, most recent first).
-- Replaces glyph's Alt+Tab (cycle within a group). Hold Alt, Tab / Shift+Tab to choose, release Alt to focus.
-- Under glyph these globals do nothing — remove this block to get the old Alt+Tab back.
hl.unbind("ALT + TAB")
hl.unbind("SHIFT + ALT + TAB")
hl.bind("ALT + Tab", hl.dsp.global("shell:switchNext"), { repeating = true })
hl.bind("SHIFT + ALT + Tab", hl.dsp.global("shell:switchPrev"), { repeating = true })
hl.bind("ALT + Alt_L", hl.dsp.global("shell:switchCommit"), { release = true })
hl.bind("SHIFT + ALT + Alt_L", hl.dsp.global("shell:switchCommit"), { release = true })
hl.bind("ALT + Escape", hl.dsp.global("shell:switchCancel"))

-- ============================================================
-- RISE · Sunbreak: Quest Log (to-dos as quests, Hunter Rank) on Super+J. J wasn't bound; interrupt keeps the Super tap clean.
hl.bind("SUPER + J", hl.dsp.global("shell:launcherInterrupt"), { non_consuming = true })
hl.bind("SUPER + J", hl.dsp.global("shell:quests"))
