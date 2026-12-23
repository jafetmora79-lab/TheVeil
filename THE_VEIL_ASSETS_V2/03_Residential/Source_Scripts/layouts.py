"""Room-by-room furniture lists for the house plans (entry format: see furnish.py).

Rooms were widened on 2026-12-23. Things to keep when editing: every list is placed in order, so put the big pieces
of a room first and the small ones after them; pieces slide along their wall if they would block a door, a drawer or
a bed. Run validate_residential.py (or furnish.check) afterwards: it rejects a layout where something cannot be used.
"""
L = {}


def room(key, rid, *items):
    L.setdefault(key, []).extend((("RES_" + i[0], rid) + tuple(i[1:])) for i in items)


T = "RES_DiningTable_Round"
TR = "RES_DiningTable_Rect"


def seats(table, kind, *angles):
    return [("DiningChair_" + kind, "seat", table, a) for a in angles]


# ------------------------------------------------------------------ Ranch: a couple and one child, tidy and plain
K = "Ranch"
room(K, "LIV", ("Rug_Oval", "c", (0.5, 4.2), 90), ("Sofa_Plaid", "wall", "L", 4.3), ("CoffeeTable_Wood", "c", (0.15, 4.3), 90),
     ("TVStand", "wall", "R", 3.9), ("TV_CRT_Small", "on", "RES_TVStand", (0.0, -0.05), 0), ("Lamp_Floor", "c", (-1.15, 2.8), 0),
     ("Curtains_Gingham", "mount", "F", 1.9, 0.0), ("Picture_Family", "mount", "L", 4.3), ("WallClock", "mount", "B", 1.0),
     ("Newspaper", "on", "RES_CoffeeTable_Wood", (0.1, 0.0), 20))
room(K, "KIT", ("Counter_Sink", "wall", "B", -0.2), ("Fridge_TopFreezer", "wall", "R", 7.4), ("Counter_Base_1.2", "wall", "R", 8.45),
     ("Stove_Electric", "wall", "R", 9.5), ("WallCabinet_0.8", "mount", "R", 8.45), ("DiningTable_Round", "c", (-0.89, 9.5), 0),
     *seats(T, "Wood", 0, 180), ("DishRack", "on", "RES_Counter_Sink", (0.3, 0.0), 0), ("Kettle", "on", "RES_Stove_Electric", (-0.15, 0.1), 30),
     ("Microwave", "on", "RES_Counter_Base_1.2", (0.0, 0.0), 0), ("WallCalendar", "mount", "L", 8.6), ("TrashCan_Pedal", "wall", "R", 10.3),
     ("Dishes_Set", "on", T, (0.1, 0.1), 0))
room(K, "HALL", ("Picture_Landscape", "mount", "L", 8.0, 1.6))
room(K, "LAU", ("CoatRack_Wall", "mount", "L", 10.7))
room(K, "BED2", ("Bed_Single", "wall", "R", 5.45), ("Nightstand", "wall", "R", 4.6), ("Dresser", "wall", "F", 4.0), ("StorageChest", "wall", "F", 5.4),
     ("Lamp_Table", "on", "RES_Nightstand", (0, 0), 0), ("Poster_Band", "mount", "B", 4.75, 1.7))
room(K, "BATH", ("Bathtub", "wall", "R", 7.25), ("BathSink_Pedestal", "wall", "F", 4.0), ("Toilet", "wall", "B", 4.2),
     ("Mirror_Bathroom", "over", "RES_BathSink"), ("TowelRack", "mount", "B", 5.3))
room(K, "BED1", ("Bed_Double", "wall", "R", 10.85), ("Wardrobe", "wall", "F", 4.35), ("Nightstand", "wall", "R", 9.8),
     ("Lamp_Table", "on", "RES_Nightstand", (0, 0), 0), ("Picture_Landscape", "mount", "L", 10.6, 1.6))
room(K, "GAR", ("Workbench", "wall", "L", 5.4), ("Shelving_Metal", "wall", "B", -3.3), ("WashingMachine", "wall", "R", 6.1), ("Dryer", "wall", "R", 5.38), ("ElectricalPanel", "mount", "L", 2.7), ("Toolbox", "on", "RES_Workbench", (0.4, 0.0), 0))

# ------------------------------------------------------------------ TwoStorey: parents, a teenager, a younger child
K = "TwoStorey"
room(K, "LIV", ("Rug_Rect", "c", (-4.2, 6.1), 90), ("Sofa_Plaid", "wall", "L", 6.1), ("CoffeeTable_Wood", "c", (-4.6, 6.1), 90),
     ("TV_CRT_Console", "wall", "R", 6.75), ("Armchair_Recliner", "c", (-4.7, 4.3), 0), ("Bookshelf_Tall", "wall", "F", -2.5),
     ("SideTable_Drawer", "c", (-5.8, 4.5), 0), ("Lamp_Table", "on", "RES_SideTable_Drawer", (0.0, 0.0), 0), ("Lamp_Floor", "c", (-5.85, 7.75), 0),
     ("Curtains_Plaid", "mount", "F", -3.95, 0.0), ("Painting_Barn", "mount", "L", 4.4, 1.7), ("Picture_Family", "mount", "R", 7.7, 1.6),
     ("WallClock", "mount", "B", -2.3), ("Newspaper", "on", "RES_CoffeeTable_Wood", (0.1, -0.1), 35))
room(K, "DIN", ("DiningTable_Rect", "c", (-4.1, 10.15), 0), *seats(TR, "Wood", 0, 180), ("DiningChair_Wood", "seat", TR, -90),
     ("Dresser", "wall", "L", 9.8), ("Dishes_Set", "on", TR, (0.0, 0.0), 0), ("Curtains_Plaid", "mount", "B", -3.95, 0.0),
     ("Picture_Landscape", "mount", "R", 9.1, 1.6))
room(K, "DEN", ("Desk", "wall", "R", 5.0), ("DeskChair_Office", "seat", "RES_Desk", 0), ("Bookshelf_Tall", "wall", "L", 4.4), ("Bookshelf_Low", "wall", "F", 2.2),
     ("Armchair_Recliner", "c", (2.0, 5.9), 140), ("Lamp_Floor", "c", (1.6, 6.55), 0), ("Radio", "on", "RES_Desk", (0.35, 0.0), 0),
     ("WallCalendar", "mount", "R", 5.9), ("Rug_Oval", "c", (3.5, 4.9), 0))
room(K, "KIT", ("Counter_Sink", "wall", "B", 3.7), ("Counter_Base_0.6", "wall", "B", 4.65), ("Counter_Base_0.6", "wall", "B", 2.75), ("Fridge_Retro", "wall", "R", 7.5),
     ("Counter_Base_1.2", "wall", "R", 8.6), ("Stove_Harvest", "wall", "R", 9.65), ("DiningTable_Round", "c", (3.1, 8.9), 0),
     *seats(T, "Vinyl", 0, 90, -90), ("Microwave", "on", "RES_Counter_Base_1.2", (0.0, 0.0), 0), ("WallCabinet_0.8", "mount", "B", 5.0),
     ("Kettle", "on", "RES_Stove_Harvest", (-0.15, 0.1), 20), ("DishRack", "on", "RES_Counter_Sink", (0.3, 0.0), 0), ("TrashCan_Pedal", "wall", "L", 8.6),
     ("WallClock", "mount", "L", 8.2))
room(K, "FOY", ("CoatRack_Wall", "mount", "L", 3.95), ("ShoeRack", "wall", "L", 7.2), ("Picture_Landscape", "mount", "L", 7.2, 1.6))
room(K, "BED1", ("Bed_Double", "wall", "L", 5.5), ("Nightstand", "wall", "L", 4.4), ("Nightstand", "wall", "L", 6.6), ("Wardrobe", "wall", "B", -2.4),
     ("Dresser_Mirror", "wall", "R", 6.0), ("Lamp_Table", "on", "RES_Nightstand", (0.0, 0.0), 0), ("Curtains_Gingham", "mount", "F", -3.95, 0.0),
     ("Rug_Oval", "c", (-3.2, 5.2), 90))
room(K, "BED2", ("Bed_Single", "wall", "L", 8.5), ("Nightstand", "wall", "L", 9.4), ("Desk", "wall", "B", -4.6), ("DeskChair_Office", "seat", "RES_Desk", 0),
     ("Wardrobe", "wall", "F", -3.0), ("Bookshelf_Low", "wall", "B", -3.0), ("Lamp_Table", "on", "RES_Desk", (0.4, 0.0), 0),
     ("GameConsole", "on", "RES_Desk", (-0.25, 0.0), 0), ("Poster_Band", "mount", "R", 8.8, 1.7), ("AlarmClock", "on", "RES_Nightstand", (0, 0), 0))
room(K, "BED3", ("Bed_Single", "wall", "R", 6.0), ("Nightstand", "wall", "R", 6.85), ("Dresser", "wall", "B", 3.4), ("Bookshelf_Low", "wall", "F", 2.3),
     ("AlarmClock", "on", "RES_Nightstand", (0.0, 0.0), 15), ("StorageBin", "c", (1.6, 7.7), 0), ("Picture_Landscape", "mount", "L", 6.4, 1.6),
     ("Rug_Rect", "c", (3.2, 5.4), 0), ("StorageChest", "wall", "F", 5.2))
room(K, "CLO", ("Shelving_Metal", "wall", "B", 5.2), ("CardboardBox_Closed", "c", (5.75, 9.9), 5))
room(K, "BATH2", ("Bathtub", "wall", "R", 9.2), ("BathSink_Vanity", "wall", "F", 2.0), ("Toilet", "wall", "B", 3.6), ("MedicineCabinet", "over", "RES_BathSink"),
     ("TowelRack", "mount", "L", 9.0), ("LaundryBasket", "wall", "B", 1.7))
room(K, "UHAL", ("Picture_Family", "mount", "L", 7.4, 1.6), ("Bookshelf_Low", "wall", "B", -0.6))

# ------------------------------------------------------------------ Farmhouse: old, big rooms, much stored away
K = "Farmhouse"
room(K, "PAR", ("Rug_Oval", "c", (-4.4, 5.0), 90), ("Sofa_Loveseat_Leather", "wall", "L", 5.2), ("CoffeeTable_Wood", "c", (-5.0, 5.2), 90),
     ("Armchair_Wingback", "c", (-4.6, 3.8), 0), ("TV_CRT_Console", "wall", "B", -3.6), ("Bookshelf_Tall", "wall", "B", -5.3),
     ("Painting_Barn", "mount", "L", 5.5, 1.75), ("Lamp_Floor", "c", (-6.2, 6.55), 0))
room(K, "DIN", ("DiningTable_Rect", "c", (-4.3, 8.5), 90), *seats(TR, "Vinyl", 0, 90, 180, -90), ("Dresser", "wall", "F", -3.4),
     ("Dishes_Set", "on", TR, (0.1, 0.0), 0), ("WallClock", "mount", "F", -5.2))
room(K, "STU", ("Desk", "wall", "R", 3.8), ("DeskChair_Office", "seat", "RES_Desk", 0), ("Bookshelf_Tall", "wall", "L", 4.2), ("Bookshelf_Tall", "wall", "L", 5.2),
     ("Armchair_Wingback", "c", (5.7, 5.8), -140), ("Radio", "on", "RES_Desk", (0.35, 0), 0))
room(K, "KIT", ("Counter_Sink", "wall", "R", 8.2), ("Fridge_TopFreezer", "wall", "B", 4.3), ("Counter_Base_0.6", "wall", "R", 9.2), ("Stove_Harvest", "wall", "F", 5.6),
     ("DiningTable_Round", "c", (3.35, 8.2), 0), *seats(T, "Vinyl", 0, 90, -90), ("DishRack", "on", "RES_Counter_Sink", (0.3, 0), 0),
     ("TrashCan_Pedal", "wall", "B", 5.2), ("Kettle", "on", "RES_Stove_Harvest", (-0.15, 0.1), 20))
room(K, "MUD", ("WashingMachine", "wall", "L", 11.8), ("Dryer", "wall", "L", 11.0), ("CoatRack_Wall", "mount", "R", 12.6), ("LaundryBasket", "wall", "L", 12.6))
room(K, "BATH", ("Bathtub", "wall", "R", 12.0), ("Toilet", "wall", "B", 4.6), ("BathSink_Pedestal", "wall", "F", 4.8), ("Mirror_Bathroom", "over", "RES_BathSink"),
     ("TowelRack", "mount", "F", 5.8))
room(K, "BED1", ("Bed_Double", "wall", "L", 5.3), ("Nightstand", "wall", "L", 4.2), ("Wardrobe", "wall", "B", -3.0), ("Dresser", "wall", "R", 5.6),
     ("Lamp_Table", "on", "RES_Nightstand", (0, 0), 0), ("Rug_Oval", "c", (-3.4, 4.6), 0))
room(K, "BED2", ("Bed_Single", "wall", "L", 7.75), ("Nightstand", "wall", "L", 8.7), ("Dresser", "wall", "F", -3.2), ("StorageChest", "wall", "B", -5.4))
room(K, "BATH2", ("BathSink_Pedestal", "wall", "B", 3.0), ("Toilet", "wall", "R", 4.0), ("Mirror_Bathroom", "over", "RES_BathSink"), ("LaundryBasket", "wall", "B", 4.4))
room(K, "STOR", ("StorageChest", "wall", "R", 6.2), ("Shelving_Metal", "wall", "B", 4.2), ("CardboardBox_Stack", "c", (6.0, 9.4), 10), ("CardboardBox_Closed", "c", (6.1, 8.6), 0))
room(K, "ATTIC", ("CardboardBox_Open", "c", (-2.5, 6.5), 25), ("CardboardBox_Closed", "c", (-3.3, 6.9), -10), ("StorageChest", "c", (4.4, 6.6), 90),
     ("Mattress_Bare", "c", (-0.5, 7.0), 85))

# ------------------------------------------------------------------ Bungalow: an older owner, one guest room
K = "Bungalow"
room(K, "LIV", ("Rug_Oval", "c", (-3.2, 5.1), 90), ("Sofa_Plaid", "wall", "L", 5.1), ("CoffeeTable_Wood", "c", (-3.65, 5.1), 90), ("TVStand", "wall", "B", -1.2),
     ("TV_CRT_Small", "on", "RES_TVStand", (0, -0.05), 0), ("Armchair_Recliner", "c", (-0.9, 4.0), 0), ("Lamp_Floor", "c", (-4.85, 6.55), 0),
     ("Curtains_Gingham", "mount", "F", -0.6, 0.0), ("Picture_Family", "mount", "R", 5.8, 1.6), ("WallClock", "mount", "B", -4.8),
     ("Newspaper", "on", "RES_CoffeeTable_Wood", (0.1, 0), 15))
room(K, "DIN", ("DiningTable_Rect", "c", (-3.7, 9.5), 90), *seats(TR, "Wood", 90, 180), ("Bookshelf_Low", "wall", "L", 7.9),
     ("Dishes_Set", "on", TR, (0.1, 0.0), 0), ("Picture_Landscape", "mount", "R", 7.9, 1.6))
room(K, "KIT", ("Counter_Sink", "wall", "F", -0.9), ("Fridge_Retro", "wall", "R", 7.6), ("Counter_Base_0.6", "wall", "R", 8.35), ("Stove_Electric", "wall", "R", 9.1),
     ("WallCabinet_0.8", "mount", "R", 8.9), ("DishRack", "on", "RES_Counter_Sink", (0.3, 0), 0), ("Kettle", "on", "RES_Stove_Electric", (-0.15, 0.1), 0),
     ("TrashCan_Pedal", "wall", "L", 7.9))
room(K, "BED1", ("Bed_Double", "wall", "R", 5.0), ("Nightstand", "wall", "R", 3.9), ("Dresser", "wall", "F", 1.6), ("Lamp_Table", "on", "RES_Nightstand", (0.1, 0), 0),
     ("AlarmClock", "on", "RES_Nightstand", (-0.12, 0.05), 0))
room(K, "BATH", ("Bathtub", "wall", "R", 7.65), ("Toilet", "wall", "B", 3.4), ("BathSink_Pedestal", "wall", "F", 3.4), ("MedicineCabinet", "over", "RES_BathSink"),
     ("TowelRack", "mount", "B", 4.6))
room(K, "BED2", ("Bed_Single", "wall", "F", 4.4), ("Nightstand", "wall", "F", 3.6), ("Dresser", "wall", "B", 3.4), ("Poster_Band", "mount", "F", 2.9, 1.7))
room(K, "HALL", ("Picture_Family", "mount", "L", 8.4, 1.6))

# ------------------------------------------------------------------ Abandoned: what nobody came back for
K = "Abandoned"
room(K, "LIV", ("CardboardBox_Open", "c", (0.9, 4.0), 30), ("Newspaper", "c", (-0.9, 5.6), 40), ("Armchair_Wingback", "c", (0.6, 7.9), 200))
room(K, "ROOM", ("DiningTable_Rect", "c", (4.3, 5.9), 90), ("DiningChair_Wood", "c", (3.8, 4.4), 70), ("CardboardBox_Stack", "c", (5.4, 7.9), 12),
     ("Dresser", "wall", "R", 4.4))
room(K, "KIT", ("Stove_Electric", "wall", "B", -2.9), ("Counter_Sink", "wall", "B", -1.0), ("Fridge_TopFreezer", "wall", "R", 10.0), ("Counter_Base_1.2", "wall", "B", 3.0))
room(K, "BED1", ("Bed_Single", "wall", "R", 5.0), ("Dresser", "wall", "F", 1.0), ("Wardrobe", "wall", "B", 3.6))
room(K, "BED2", ("Mattress_Bare", "c", (4.6, 8.3), 92), ("CardboardBox_Closed", "c", (3.0, 9.0), 15))
room(K, "BATH", ("Bathtub", "wall", "R", 10.45), ("Toilet", "wall", "F", 3.2), ("BathSink_Pedestal", "wall", "B", 1.0))

# ------------------------------------------------------------------ SplitLevel
K = "SplitLevel"
room(K, "LIV", ("Rug_Rect", "c", (-4.9, 5.0), 90), ("Sofa_Plaid", "wall", "L", 5.0), ("CoffeeTable_Wood", "c", (-5.9, 5.0), 90), ("TV_CRT_Console", "wall", "F", -2.2),
     ("Armchair_Recliner", "c", (-2.6, 6.5), 180), ("Lamp_Floor", "c", (-7.1, 3.4), 0), ("Bookshelf_Low", "wall", "B", -6.4), ("Picture_Family", "mount", "R", 6.3, 1.6))
room(K, "KIT", ("Counter_Sink", "wall", "B", -3.0), ("Fridge_TopFreezer", "wall", "L", 7.8), ("Stove_Electric", "wall", "R", 10.0), ("Counter_Base_1.2", "wall", "R", 8.9),
     ("DiningTable_Rect", "c", (-5.5, 9.3), 90), *seats(TR, "Vinyl", 0, 180, 90), ("Microwave", "on", "RES_Counter_Base_1.2", (0, 0), 0),
     ("DishRack", "on", "RES_Counter_Sink", (0.3, 0), 0), ("TrashCan_Pedal", "wall", "R", 7.7))
room(K, "DEN", ("Sofa_Loveseat_Leather", "wall", "L", 7.6), ("Bookshelf_Low", "wall", "B", 0.3), ("Bookshelf_Tall", "wall", "F", -0.35))
room(K, "GAR", ("Workbench", "wall", "B", 5.0), ("Shelving_Metal", "wall", "R", 6.6), ("StorageBin", "c", (3.2, 5.6), 0), ("Toolbox", "on", "RES_Workbench", (0.4, 0), 0))
room(K, "LAU", ("WashingMachine", "wall", "R", 9.0), ("WaterHeater", "wall", "F", 5.6), ("LaundryBasket", "wall", "F", 4.6))
room(K, "BED1", ("Bed_Double", "wall", "B", 0.05), ("Nightstand", "wall", "B", 1.25), ("Dresser", "wall", "L", 3.5))
room(K, "BED2", ("Bed_Single", "wall", "R", 5.9), ("Dresser", "wall", "B", 5.2), ("Nightstand", "wall", "R", 5.0))
room(K, "BED3", ("Bed_Single", "wall", "L", 7.5), ("Desk", "wall", "B", 0.0), ("DeskChair_Office", "seat", "RES_Desk", 0), ("Bookshelf_Low", "wall", "F", 1.0))
room(K, "BATH", ("Bathtub", "wall", "R", 8.9), ("Toilet", "wall", "B", 5.2), ("BathSink_Pedestal", "wall", "F", 5.6), ("MedicineCabinet", "over", "RES_BathSink"))
room(K, "UHAL", ("Picture_Family", "mount", "R", 7.2, 1.6))

# ------------------------------------------------------------------ Cottage (the first house you search in Chapter 5)
K = "Cottage"
room(K, "LIV", ("Rug_Oval", "c", (-3.2, 5.2), 90), ("Sofa_Loveseat_Leather", "wall", "L", 5.2), ("CoffeeTable_Wood", "c", (-3.7, 5.2), 90),
     ("Armchair_Wingback", "c", (-3.2, 3.95), 10), ("TVStand", "wall", "B", -1.45), ("TV_CRT_Small", "on", "RES_TVStand", (0, -0.05), 0), ("Lamp_Floor", "c", (-4.85, 3.8), 0),
     ("SideTable_Drawer", "c", (-4.8, 6.45), 0), ("Lamp_Table", "on", "RES_SideTable_Drawer", (0.0, 0.0), 0), ("Newspaper", "on", "RES_CoffeeTable_Wood", (0.1, 0.0), 20),
     ("Curtains_Gingham", "mount", "F", -3.8, 0.0), ("Picture_Landscape", "mount", "L", 6.3, 1.65), ("WallClock", "mount", "B", -1.5),
     ("CoatRack_Wall", "mount", "F", -0.3))
room(K, "KIT", ("Counter_Sink", "wall", "B", -3.0), ("Counter_Base_1.2", "wall", "B", -4.3), ("Stove_Harvest", "wall", "B", -2.0), ("Fridge_Retro", "wall", "L", 7.7),
     ("DiningTable_Round", "c", (-2.6, 8.95), 0), *seats(T, "Wood", 180, -90, 90), ("WallCabinet_0.8", "mount", "B", -4.6),
     ("DishRack", "on", "RES_Counter_Sink", (0.3, 0.0), 0), ("Kettle", "on", "RES_Stove_Harvest", (-0.15, 0.1), 30), ("TrashCan_Pedal", "wall", "R", 8.8),
     ("WallCalendar", "mount", "R", 8.2))
room(K, "BED", ("Bed_Double", "wall", "R", 3.6), ("Nightstand", "wall", "R", 4.75), ("Wardrobe", "wall", "B", 2.4), ("Dresser", "wall", "L", 3.4),
     ("Lamp_Table", "on", "RES_Nightstand", (0.0, 0.0), 0), ("Picture_Family", "mount", "B", 3.9, 1.6), ("Rug_Oval", "c", (2.2, 5.3), 0))
room(K, "BATH", ("Bathtub", "wall", "R", 7.95), ("BathSink_Pedestal", "wall", "F", 2.5), ("Toilet", "wall", "F", 3.5), ("MedicineCabinet", "over", "RES_BathSink"),
     ("TowelRack", "mount", "B", 2.8), ("LaundryBasket", "wall", "B", 2.2))
room(K, "BED2", ("Bed_Single", "wall", "R", 9.6), ("Nightstand", "wall", "R", 10.45), ("Wardrobe", "wall", "F", 2.5), ("StorageBin", "c", (1.3, 11.1), 0),
     ("AlarmClock", "on", "RES_Nightstand", (0.0, 0.0), -15), ("Poster_Band", "mount", "F", 1.4, 1.7))
room(K, "HALL", ("Picture_Landscape", "mount", "R", 8.9, 1.6))

# ------------------------------------------------------------------ Mill-worker house (the refuge of Chapters 11-15): the living room
# keeps its middle free: five people live in it for four chapters
K = "MillWorker"
room(K, "PAR", ("Rug_Oval", "c", (0.6, 6.2), 0), ("Sofa_Plaid", "wall", "R", 6.0), ("Armchair_Recliner", "c", (2.8, 4.1), -140),
     ("TV_CRT_Console", "wall", "B", 0.7), ("Lamp_Floor", "c", (3.2, 7.9), 0), ("Picture_Family", "mount", "R", 7.4, 1.6))
room(K, "KIT", ("Counter_Sink", "wall", "B", -0.5), ("Stove_Electric", "wall", "B", 0.7), ("Fridge_Retro", "wall", "L", 8.85), ("DiningTable_Round", "c", (-2.95, 10.9), 0),
     *seats(T, "Wood", 180), ("DishRack", "on", "RES_Counter_Sink", (0.3, 0), 0))
room(K, "BATH", ("Bathtub", "wall", "R", 10.7), ("Toilet", "wall", "F", 2.0), ("BathSink_Pedestal", "wall", "R", 9.3), ("Mirror_Bathroom", "over", "RES_BathSink"))
room(K, "BED1", ("Bed_Double", "wall", "R", 5.6), ("Nightstand", "wall", "R", 4.5), ("Dresser", "wall", "F", 2.5), ("Wardrobe", "wall", "B", 0.2))
room(K, "BED2", ("Bed_Single", "wall", "R", 8.4), ("Nightstand", "wall", "R", 9.3), ("Wardrobe", "wall", "B", 2.3), ("StorageChest", "wall", "F", 0.5))

# ---------------------------------------------------------------------------
# PLAYER HOME - lived-in, ordinary Friday evening (environmental storytelling)
# ---------------------------------------------------------------------------
L["PlayerHome"] = [
    # living room: TV left on (evening news), plaid sofa, newspaper, game console, keys by the front door
    ("RES_Rug_Oval", "LIV", "c", (-4.1, 4.4), 90),                         # 0
    ("RES_Sofa_Plaid", "LIV", "wall", "L", 4.4),                            # 1
    ("RES_CoffeeTable_Wood", "LIV", "c", (-4.7, 4.4), 90),                 # 2
    ("RES_Newspaper", "LIV", "on", 2, (0.1, 0.2), 15),                     # 3
    ("RES_TVStand", "LIV", "wall", "R", 3.2),                               # 4
    ("RES_TV_CRT_Small", "LIV", "on", 4, (0.0, -0.05), 0),                 # 5  (on: evening news)
    ("RES_GameConsole", "LIV", "c", (-1.9, 4.0), -90),  # 6
    ("RES_Armchair_Recliner", "LIV", "c", (-2.6, 5.5), -125),              # 7
    ("RES_Lamp_Floor", "LIV", "c", (-6.05, 2.7), 0),                       # 8
    ("RES_Curtains_Gingham", "LIV", "mount", "F", -5.0, 0.0),              # 9
    ("RES_Picture_Family", "LIV", "mount", "L", 2.9, 1.6),                 # 10 (off the side window)
    ("RES_CoatRack_Wall", "LIV", "mount", "F", -1.45, 1.65),  # 11 car keys
    ("RES_ShoeRack", "LIV", "wall", "R", 4.6),  # 12
    ("RES_WallClock", "LIV", "mount", "B", -5.4),                          # 13
    # kitchen / dining: dishes in the rack, cereal box, kettle, calendar with Friday circled, radio
    ("RES_Fridge_Retro", "KIT", "wall", "L", 7.25),                         # 14
    ("RES_Counter_Base_1.2", "KIT", "wall", "B", -6.0 + 0.6),             # 15
    ("RES_Counter_Sink", "KIT", "wall", "B", -4.2),                         # 16
    ("RES_Stove_Electric", "KIT", "wall", "B", -3.2),                       # 17
    ("RES_WallCabinet_0.8", "KIT", "mount", "B", -5.95),                   # 18 (off the kitchen window)
    ("RES_DishRack", "KIT", "on", 16, (0.32, 0.0), 0),                     # 19
    ("RES_Kettle", "KIT", "on", 17, (-0.15, 0.1), 30),                     # 20
    ("RES_CerealBox", "KIT", "on", 15, (-0.3, 0.05), 10),                  # 21
    ("RES_Radio", "KIT", "on", 15, (0.25, -0.1), -5),                      # 22
    ("RES_DiningTable_Round", "KIT", "c", (-4.6, 8.5), 0),                 # 23
    ("RES_DiningChair_Wood", "KIT", "seat", T, 90),                 # 24
    ("RES_DiningChair_Wood", "KIT", "seat", T, -90),                # 25
    ("RES_Dishes_Set", "KIT", "on", 23, (0.15, 0.1), 0),                   # 26
    ("RES_WallCalendar", "KIT", "mount", "R", 7.4),                        # 27
    ("RES_TrashCan_Pedal", "KIT", "wall", "R", 8.4),                       # 28
    # bedroom: where the player wakes - unmade bed, alarm clock 6:47 PM, desk with PC, posters, dresser
    ("RES_Bed_Double_Unmade", "BED", "wall", "R", 6.9),                    # 29
    ("RES_Nightstand", "BED", "wall", "R", 5.5),                            # 30
    ("RES_AlarmClock", "BED", "on", 30, (0.0, 0.05), 0),                   # 31
    ("RES_Lamp_Table", "BED", "on", 30, (0.12, -0.05), 0),                 # 32
    ("RES_Desk_Computer", "BED", "wall", "F", 0.9),  # 33  under the front window
    ("RES_DeskChair_Office", "BED", "seat", "RES_Desk", 0),                   # 34
    ("RES_Dresser", "BED", "wall", "L", 5.8),  # 35
    ("RES_Poster_Band", "BED", "mount", "B", 1.3, 1.7),                    # 36
    ("RES_Blanket_Folded", "BED", "on", 35, (0.2, 0.0), 0),                # 37
    # bathroom
    ("RES_Bathtub", "BATH", "wall", "L", 10.7),                              # 38
    ("RES_Toilet", "BATH", "wall", "F", 0.9),                              # 39
    ("RES_BathSink_Pedestal", "BATH", "wall", "R", 11.0),                   # 40
    ("RES_MedicineCabinet", "BATH", "over", "RES_BathSink"),                   # 41
    ("RES_TowelRack", "BATH", "mount", "R", 10.1),                          # 42
    # laundry / mudroom
    ("RES_LaundryBasket", "GAR", "c", (3.4, 8.4), 0),  # 43
    # garage: workbench, shelves, water heater, breaker panel, boxes, toolbox
    ("RES_Workbench", "GAR", "wall", "R", 9.4),                             # 44
    ("RES_Toolbox", "GAR", "on", 44, (0.4, 0.0), 0),                       # 45
    ("RES_Shelving_Metal", "GAR", "wall", "B", 5.6),                        # 46
    ("RES_WaterHeater", "GAR", "wall", "R", 7.2),                           # 47
    ("RES_ElectricalPanel", "GAR", "mount", "R", 6.0),                     # 48
    ("RES_CardboardBox_Stack", "GAR", "c", (3.4, 5.4), 15),                # 49
    ("RES_WashingMachine", "GAR", "wall", "B", 4.0),                        # 50
    ("RES_StorageBin", "GAR", "c", (3.4, 6.2), 0),  # 51
]
