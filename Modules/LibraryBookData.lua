local _, EraUI = ...
-- Library Books data (Modules/LibraryBooks.lua reads it). Facts only, put in
-- EraUI's own shape: each book's name, the zone and map (classic map numbers,
-- the ones /way #1429 takes), where it lies (0 to 100), the book's item and
-- the quest that hands it in. Checked 27 Dec 2026 against three public lists:
--   T  warcrafttavern.com/forever/guides/library-books (38 books, item and quest numbers)
--   W  warcraft.wiki.gg/wiki/Library_book (places, with Forever's own where they moved)
--   G  wow.gg/guides/wow-forever-library-books (map numbers and item numbers)
-- Where they disagree (T's spots are often rounded):
--   Crimes Against Anatomy: T 6.7, 28.5; W and G 16.7 / 16.6 (the crypt in the west). 16.7 kept.
--   Stonewrought Design, Magma or Lava?: both inside Blackrock Mountain. T gives
--     Burning Steppes 31, 30 for both, G 29.0, 28.9 and 29.6, 28.2. G kept.
--   Scourge: Undead Menace or Misunderstood?: G 31.3, 21.0 is the old spot; T and
--     W's Forever spot is 26.5 / 26.6, 14.5 / 14.9. T kept.
--   Demons and You: T 55, 28; W and G 55.1, 26.2. Geomancy: T 31, 37; W and G
--     34.4, 40.1. Everyday Etiquette: T 20, 61; W 20.8, 62.0. W/G kept for each.
--   The Liminal and the Arcane (Feralas): on W and G (item 220347), not on T's
--     Forever list, and no source gives its quest. Kept with no quest, so it
--     can't show as Done: only In bags or Still needed. Check it in game.
--   A Ludite's Guide to Caring for Your Demonic Pet (W, G): not in Forever. Left out.
--   Rumi of Gnomeregan: two spawns (Loch Modan and Westfall), one book (T, W).
-- faction: only that side's librarian takes it. W's Garion Wendell page lists
-- the three Alliance ones; the three Horde ones are the starter books missing
-- from it (Silverpine, Tirisfal, Orgrimmar).
local D = {}
EraUI.LibraryBookData = D

-- Hand-ins, and the milestone quests with how many books each needs (T, G).
D.librarians = {
    Alliance = {name = "Garion Wendell", zone = "Stormwind City", map = 1453, x = 49.0, y = 86.4},
    Horde = {name = "Owen Thadd", zone = "Undercity", map = 1458, x = 74.0, y = 32.4},
}
D.milestones = {{books = 10, quest = 78150}, {books = 20, quest = 79536}, {books = 25, quest = 82208}, {books = 35, quest = 84394}}

D.books = {
    -- Eastern Kingdoms
    {name = "Archmage Theocritus' Research Journal", zone = "Elwynn Forest", map = 1429, x = 65.4, y = 70.1, item = 203755, quest = 79092, faction = "Alliance"},
    {name = "Archmage Antonidas: The Unabridged Autobiography", zone = "Ironforge", map = 1455, x = 75.7, y = 10.5, item = 203754, quest = 79091, faction = "Alliance"},
    {name = "Rumi of Gnomeregan: The Collected Works", zone = "Loch Modan", map = 1432, x = 35.6, y = 48.9, item = 208860, quest = 79093, faction = "Alliance",
        also = {zone = "Westfall", map = 1436, x = 52.7, y = 53.8}},
    {name = "The Apothecary's Metaphysical Primer", zone = "Tirisfal Glades", map = 1420, x = 59.5, y = 52.3, item = 208185, quest = 79095, faction = "Horde"},
    {name = "Ataeric: On Arcane Curiosities", zone = "Silverpine Forest", map = 1421, x = 43.4, y = 41.2, item = 210177, quest = 79096, faction = "Horde"},
    {name = "The Dalaran Digest, Vol. 23", zone = "Silverpine Forest", map = 1421, x = 63.5, y = 63.1, item = 209844, quest = 78127},
    {name = "Runes of the Sorcerer-Kings", zone = "Loch Modan", map = 1432, x = 77.5, y = 14.1, item = 209850, quest = 78148},
    {name = "Bewitchments and Glamours", zone = "Westfall", map = 1436, x = 45.4, y = 70.5, item = 209845, quest = 78142},
    {name = "Crimes Against Anatomy", zone = "Duskwood", map = 1431, x = 16.7, y = 28.5, item = 209849, quest = 78147},
    {name = "Goaz Scrolls", zone = "Wetlands", map = 1437, x = 33.6, y = 47.9, item = 209848, quest = 78146},
    {name = "Defensive Magics 101", zone = "Alterac Mountains", map = 1416, x = 48.5, y = 57.6, item = 215815, quest = 79948},
    {name = "A Web of Lies: Debunking Myths and Legends", zone = "Arathi Highlands", map = 1417, x = 73.6, y = 65.2, item = 215816, quest = 79949},
    {name = "Basilisks: Should Petrification be Feared?", zone = "Stranglethorn Vale", map = 1434, x = 41.4, y = 50.9, item = 213165, quest = 79535},
    {name = "Mummies: A Guide to the Unsavory Undead", zone = "Badlands", map = 1418, x = 56.7, y = 39.9, item = 215820, quest = 79951},
    {name = "Sanguine Sorcery", zone = "Swamp of Sorrows", map = 1435, x = 70.0, y = 51.0, item = 220345, quest = 81947},
    {name = "Venomous Journeys", zone = "The Hinterlands", map = 1425, x = 36.0, y = 72.8, item = 220350, quest = 81954},
    {name = "A Mind of Metal", zone = "Searing Gorge", map = 1427, x = 37.8, y = 49.3, item = 220352, quest = 81955},
    {name = "Conjurer's Codex", zone = "Blasted Lands", map = 1419, x = 55.3, y = 32.2, item = 220353, quest = 81956},
    {name = "Stonewrought Design", zone = "Burning Steppes", map = 1428, x = 29.0, y = 28.9, item = 220349, quest = 81953},
    {name = "Magma or Lava?", zone = "Burning Steppes", map = 1428, x = 29.6, y = 28.2, item = 228133, quest = 84396},
    {name = "Necromancy 101", zone = "Western Plaguelands", map = 1422, x = 69.4, y = 72.8, item = 228141, quest = 84402},
    {name = "Undead Potatoes", zone = "Western Plaguelands", map = 1422, x = 38.3, y = 54.6, item = 228132, quest = 84395},
    {name = "A Study of the Light", zone = "Eastern Plaguelands", map = 1423, x = 71.8, y = 48.2, item = 228135, quest = 84398},
    {name = "Scourge: Undead Menace or Misunderstood?", zone = "Eastern Plaguelands", map = 1423, x = 26.5, y = 14.5, item = 228140, quest = 84401},
    {name = "The Knight and the Lady", zone = "Eastern Plaguelands", map = 1423, x = 47.3, y = 42.3, item = 228138, quest = 84400},
    -- Kalimdor
    {name = "The Lessons of Ta'zo", zone = "Orgrimmar", map = 1454, x = 38.7, y = 78.4, item = 207972, quest = 79094, faction = "Horde"},
    {name = "Nar'thalas Almanac, Vol. 74", zone = "Darkshore", map = 1439, x = 59.6, y = 22.2, item = 209843, quest = 78124},
    {name = "Arcanic Systems Manual", zone = "The Barrens", map = 1413, x = 56.3, y = 8.8, item = 209847, quest = 78145},
    {name = "Baxtan: On Destructive Magics", zone = "The Barrens", map = 1413, x = 62.7, y = 36.3, item = 208800, quest = 79097},
    {name = "Secrets of the Dreamers", zone = "The Barrens", map = 1413, x = 46.0, y = 36.5, item = 209846, quest = 78143},
    {name = "Fury of the Land", zone = "Stonetalon Mountains", map = 1442, x = 74.4, y = 85.7, item = 209851, quest = 78149},
    {name = "Demons and You", zone = "Desolace", map = 1443, x = 55.1, y = 26.2, item = 215817, quest = 79950},
    {name = "RwlRwlRwlRwl!", zone = "Dustwallow Marsh", map = 1445, x = 57.2, y = 20.8, item = 215822, quest = 79952},
    {name = "Geomancy: The Stone-Cold Truth", zone = "Thousand Needles", map = 1441, x = 34.4, y = 40.1, item = 215683, quest = 79947},
    {name = "The Liminal and the Arcane", zone = "Feralas", map = 1444, x = 50.6, y = 15.7, item = 220347},
    {name = "Legends of the Tidesages", zone = "Tanaris", map = 1446, x = 72.7, y = 47.8, item = 220346, quest = 81949},
    {name = "Everyday Etiquette", zone = "Azshara", map = 1447, x = 20.8, y = 62.0, item = 220348, quest = 81952},
    {name = "Northern Kalimdor - A Comprehensive Guide", zone = "Felwood", map = 1448, x = 65.2, y = 3.2, item = 228134, quest = 84397},
    {name = "Ka-Boom!", zone = "Winterspring", map = 1452, x = 60.7, y = 37.7, item = 228136, quest = 84399},
}
