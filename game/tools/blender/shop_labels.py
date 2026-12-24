"""THE VEIL - label art for the supermarket's products. Each product has: brand, name lines, colours, a picture, a layout. See make_shop_art.py."""
import math
from art_kit import C, mix, lum, burst, barcode

W_, K_ = (255, 252, 244), (20, 18, 20)

# variant: (kind, dims (w, h, d) in metres, brand, name, sub, main colour, second colour, lettering colour, picture, font)
P = {
    # cans
    "can_beans": ("can", (.075, .11, .075), "HOLLIS", "BAKED BEANS", "IN MAPLE SAUCE", (122, 58, 24), (236, 196, 110), W_, "beans", "alfa-slab-one"),
    "can_soup": ("can", (.075, .11, .075), "MABEL'S", "TOMATO SOUP", "CONDENSED", (178, 26, 28), (250, 242, 226), W_, "soup", "lobster"),
    "can_tomato": ("can", (.075, .11, .075), "BELLA SERA", "WHOLE TOMATOES", "PEELED", (36, 92, 48), (224, 52, 40), W_, "tomato", "alfa-slab-one"),
    "can_corn": ("can", (.075, .11, .075), "GREEN ACRE", "SWEET CORN", "WHOLE KERNEL", (28, 104, 58), (250, 208, 60), (255, 226, 90), "corn", "bowlby-one"),
    "can_tuna": ("can", (.075, .11, .075), "HARBOR KING", "CHUNK TUNA", "IN SPRING WATER", (22, 62, 128), (200, 226, 240), W_, "fish", "anton"),
    "can_peach": ("can", (.075, .11, .075), "SUNNYSIDE", "PEACH SLICES", "IN LIGHT SYRUP", (240, 140, 62), (255, 226, 160), W_, "peach", "shrikhand"),
    "can_chili": ("can", (.075, .11, .075), "BIG RUFUS", "CHILI", "WITH BEANS", (38, 20, 18), (214, 60, 26), (255, 196, 60), "chili", "bangers"),
    "can_peas": ("can", (.075, .11, .075), "GREEN ACRE", "GARDEN PEAS", "TENDER & SWEET", (214, 232, 196), (60, 140, 62), (24, 92, 46), "peas", "bowlby-one"),
    "can_dogfood": ("can", (.085, .11, .085), "GOOD BOY", "BEEF DINNER", "FOR DOGS", (232, 176, 44), (150, 34, 30), (120, 22, 24), "dog", "chewy"),
    "can_coffee": ("can", (.13, .165, .13), "FOUNDRY", "GROUND COFFEE", "DARK ROAST", (26, 48, 40), (206, 160, 80), (240, 214, 150), "coffee", "alfa-slab-one"),
    # bottles (a wrapped label band)
    "bottle_water": ("bottle", (.073, .296, .073), "BROOK", "SPRING WATER", "16.9 FL OZ", (228, 242, 252), (40, 120, 200), (24, 84, 170), "drops", "righteous"),
    "bottle_sport": ("bottle", (.069, .262, .069), "BOLT", "SPORT", "LEMON-LIME", (20, 36, 84), (70, 230, 140), (120, 255, 170), "bolt", "black-ops-one"),
    "bottle_cola": ("bottle", (.064, .228, .064), "KOLA", "ORIGINAL", "", (184, 18, 26), (255, 255, 255), W_, "swirl", "lobster"),
    "bottle_orange": ("bottle", (.064, .228, .064), "SUNNY", "ORANGE SODA", "", (246, 132, 18), (255, 232, 90), W_, "orange", "luckiest-guy"),
    "bottle_lime": ("bottle", (.064, .228, .064), "ZESTY", "LIME FIZZ", "", (52, 150, 52), (222, 246, 90), W_, "lime", "luckiest-guy"),
    "bottle_tea": ("bottle", (.064, .228, .064), "MAPLE", "ICED TEA", "WITH LEMON", (244, 228, 188), (150, 82, 28), (120, 54, 18), "leaf", "lobster"),
    "bottle_volt": ("bottle", (.061, .205, .061), "VOLT", "ENERGY", "", (16, 16, 20), (246, 226, 30), (250, 232, 40), "bolt", "black-ops-one"),
    "bottle_berry": ("bottle", (.064, .228, .064), "BERRY", "BLAST", "", (110, 28, 128), (255, 130, 190), W_, "berries", "luckiest-guy"),
    "soda_cola": ("soda", (.11, .31, .11), "KOLA", "ORIGINAL", "2 LITERS", (184, 18, 26), (255, 255, 255), W_, "swirl", "lobster"),
    "soda_orange": ("soda", (.11, .31, .11), "SUNNY", "ORANGE SODA", "2 LITERS", (246, 132, 18), (255, 232, 90), W_, "orange", "luckiest-guy"),
    "soda_rootbeer": ("soda", (.11, .31, .11), "OLD BARREL", "ROOT BEER", "2 LITERS", (74, 40, 18), (232, 190, 110), (255, 226, 160), "barrel", "alfa-slab-one"),
    # jars and squeeze bottles
    "jar_sauce_a": ("jar", (.085, .17, .085), "BELLA SERA", "MARINARA", "PASTA SAUCE", (250, 240, 214), (186, 34, 28), (170, 24, 24), "tomato", "lobster"),
    "jar_sauce_b": ("jar", (.085, .17, .085), "BELLA SERA", "ALFREDO", "PASTA SAUCE", (34, 80, 52), (250, 240, 214), W_, "cheese", "lobster"),
    "jar_pickle": ("jar", (.09, .155, .09), "DILL & SONS", "DILL PICKLES", "KOSHER STYLE", (244, 236, 190), (74, 122, 40), (44, 92, 30), "pickle", "bowlby-one"),
    "jar_peanut_a": ("jar", (.085, .12, .085), "NUTFIELD", "PEANUT BUTTER", "CREAMY", (176, 44, 32), (240, 190, 90), W_, "peanut", "chewy"),
    "jar_peanut_b": ("jar", (.085, .12, .085), "NUTFIELD", "PEANUT BUTTER", "CRUNCHY", (30, 78, 150), (240, 190, 90), W_, "peanut", "chewy"),
    "jar_jam_a": ("jar", (.07, .11, .07), "GRANDMA JO", "STRAWBERRY", "PRESERVES", (255, 246, 236), (200, 30, 50), (170, 20, 44), "strawberry", "pacifico"),
    "jar_jam_b": ("jar", (.07, .11, .07), "GRANDMA JO", "BLUEBERRY", "PRESERVES", (255, 246, 236), (64, 62, 150), (50, 44, 130), "berries", "pacifico"),
    "btl_ketchup": ("squeeze", (.07, .2, .07), "REDFIELD", "KETCHUP", "TOMATO", (250, 246, 236), (190, 22, 26), (176, 18, 24), "tomato", "alfa-slab-one"),
    "btl_mustard": ("squeeze", (.06, .18, .06), "REDFIELD", "MUSTARD", "YELLOW", (186, 26, 28), (250, 206, 40), (255, 226, 70), "mustard", "alfa-slab-one"),
    "btl_syrup": ("squeeze", (.08, .22, .06), "MAPLE HOLLOW", "SYRUP", "PANCAKE", (246, 224, 178), (130, 56, 20), (112, 40, 16), "pancake", "lobster"),
    "btl_oil": ("squeeze", (.085, .27, .085), "GOLDEN PAN", "VEGETABLE OIL", "ALL PURPOSE", (250, 204, 40), (30, 110, 60), (24, 92, 50), "sunflower", "bowlby-one"),
    # bags
    "bag_rice_a": ("sack", (.18, .26, .07), "PADDY HOUSE", "LONG GRAIN RICE", "2 LB", (244, 238, 222), (196, 40, 34), (176, 26, 28), "rice", "bowlby-one"),
    "bag_rice_b": ("sack", (.18, .26, .07), "PADDY HOUSE", "BROWN RICE", "2 LB", (206, 170, 116), (98, 56, 24), (76, 40, 16), "rice", "bowlby-one"),
    "bag_rice_c": ("sack", (.18, .26, .07), "PADDY HOUSE", "JASMINE RICE", "2 LB", (222, 238, 236), (30, 120, 100), (16, 92, 78), "rice", "bowlby-one"),
    "bag_beans_a": ("sack", (.15, .20, .06), "PRAIRIE", "PINTO BEANS", "1 LB", (226, 190, 146), (140, 62, 30), (112, 40, 18), "beans_p", "alfa-slab-one"),
    "bag_beans_b": ("sack", (.15, .20, .06), "PRAIRIE", "BLACK BEANS", "1 LB", (46, 44, 54), (232, 226, 214), W_, "beans_b", "alfa-slab-one"),
    "bag_beans_c": ("sack", (.15, .20, .06), "PRAIRIE", "RED BEANS", "1 LB", (154, 38, 34), (246, 224, 190), W_, "beans_r", "alfa-slab-one"),
    "bag_chips_a": ("chips", (.20, .28, .08), "CRUNCH", "CLASSIC CHIPS", "8 OZ", (208, 30, 28), (255, 208, 40), (255, 226, 60), "chips", "bangers"),
    "bag_chips_b": ("chips", (.20, .28, .08), "WAVY", "SALTY CHIPS", "8 OZ", (250, 204, 40), (206, 40, 30), (200, 26, 26), "chips", "luckiest-guy"),
    "bag_chips_c": ("chips", (.20, .28, .08), "CRUNCH", "SOUR CREAM", "& ONION", (38, 134, 70), (240, 250, 220), W_, "chips", "bangers"),
    "bag_chips_d": ("chips", (.20, .28, .08), "WAVY", "SEA SALT", "8 OZ", (28, 84, 172), (214, 236, 250), W_, "chips", "luckiest-guy"),
    "bag_tortilla_a": ("chips", (.22, .30, .09), "EL GATO", "NACHO CHIPS", "BOLD CHEESE", (226, 98, 20), (255, 216, 60), (255, 236, 90), "nachos", "bangers"),
    "bag_tortilla_b": ("chips", (.22, .30, .09), "EL GATO", "CORN CHIPS", "ORIGINAL", (246, 214, 110), (170, 60, 24), (160, 44, 20), "nachos", "bangers"),
    "bag_tortilla_c": ("chips", (.22, .30, .09), "EL GATO", "SPICY CHIPS", "EXTRA HOT", (30, 18, 20), (228, 40, 26), (255, 92, 40), "nachos_hot", "bangers"),
    "bag_flour": ("sack", (.13, .20, .09), "MILLSTONE", "FLOUR", "ALL PURPOSE", (246, 242, 230), (36, 76, 140), (26, 60, 120), "wheat", "alfa-slab-one"),
    "bag_sugar": ("sack", (.12, .18, .08), "SNOWCAP", "SUGAR", "PURE CANE", (252, 252, 250), (220, 90, 130), (190, 40, 96), "sugar", "shrikhand"),
    "bag_bread_a": ("bread", (.28, .14, .12), "SUNRISE", "WHITE BREAD", "", (250, 250, 246), (220, 40, 40), (200, 26, 30), "dots", "lobster"),
    "bag_bread_b": ("bread", (.28, .14, .12), "SUNRISE", "WHOLE WHEAT", "", (190, 126, 60), (250, 226, 170), W_, "wheat", "lobster"),
    "bag_dogfood": ("sack", (.26, .34, .10), "GOOD BOY", "DRY DOG FOOD", "CHICKEN & RICE", (150, 34, 30), (240, 186, 50), (255, 214, 80), "dog", "chewy"),
    # boxes
    "box_cereal_a": ("box", (.20, .30, .07), "SUNRISE", "CORN FLAKES", "GOLDEN TOASTED", (250, 196, 40), (206, 40, 30), (196, 26, 26), "bowl_flakes", "luckiest-guy"),
    "box_cereal_b": ("box", (.20, .30, .07), "SUNRISE", "CHOCO PUFFS", "CHOCOLATEY!", (86, 44, 22), (255, 200, 120), (255, 224, 160), "bowl_choco", "luckiest-guy"),
    "box_cereal_c": ("box", (.20, .30, .07), "HEARTLAND", "OATY RINGS", "WHOLE GRAIN OATS", (32, 86, 160), (250, 214, 130), W_, "bowl_rings", "luckiest-guy"),
    "box_cereal_d": ("box", (.20, .30, .07), "SUNRISE", "FRUITY LOOPS", "NATURAL FLAVORS", (196, 34, 124), (90, 220, 230), (255, 240, 90), "bowl_loops", "luckiest-guy"),
    "box_pasta_a": ("box", (.16, .22, .06), "BELLA SERA", "SPAGHETTI", "No. 5", (24, 50, 120), (246, 212, 100), W_, "spaghetti", "lobster"),
    "box_pasta_b": ("box", (.16, .22, .06), "BELLA SERA", "PENNE", "No. 41", (178, 32, 34), (250, 220, 130), W_, "penne", "lobster"),
    "box_pasta_c": ("box", (.16, .22, .06), "BIG RUFUS", "MAC & CHEESE", "THE CHEESIEST", (32, 80, 176), (255, 186, 30), (255, 214, 50), "mac", "chewy"),
    "box_cake_a": ("box", (.14, .20, .045), "AUNT DOTTIE", "YELLOW CAKE", "MIX", (240, 90, 120), (255, 232, 120), W_, "cake", "pacifico"),
    "box_cake_b": ("box", (.14, .20, .045), "AUNT DOTTIE", "BROWNIES", "FUDGE MIX", (70, 34, 24), (250, 160, 170), (255, 214, 200), "brownie", "pacifico"),
    "box_tea_a": ("boxlow", (.14, .09, .07), "MAPLE", "BLACK TEA", "20 BAGS", (170, 30, 34), (240, 206, 110), (255, 232, 160), "leaf", "lobster"),
    "box_tea_b": ("boxlow", (.14, .09, .07), "MAPLE", "CHAMOMILE", "20 BAGS", (240, 214, 90), (70, 130, 70), (40, 96, 50), "sunflower", "lobster"),
    "box_crackers_a": ("box", (.22, .17, .06), "HEARTLAND", "SALTED CRACKERS", "4 SLEEVES", (28, 70, 150), (250, 236, 200), W_, "crackers", "alfa-slab-one"),
    "box_crackers_b": ("box", (.22, .17, .06), "MOUSETRAP", "CHEESE CRACKERS", "BAKED", (232, 110, 22), (255, 214, 80), (255, 240, 130), "cheesecr", "bangers"),
    "box_crackers_c": ("box", (.22, .17, .06), "HEARTLAND", "WHEAT THINS", "STONE GROUND", (120, 72, 30), (240, 214, 150), (255, 232, 176), "crackers", "alfa-slab-one"),
    "box_cookies_a": ("boxlow", (.20, .10, .07), "AUNT DOTTIE", "CHOC CHIP", "COOKIES", (30, 60, 140), (240, 180, 90), W_, "cookies", "chewy"),
    "box_cookies_b": ("boxlow", (.20, .10, .07), "AUNT DOTTIE", "OAT COOKIES", "WITH RAISINS", (246, 230, 196), (150, 84, 36), (120, 56, 20), "cookies", "chewy"),
    "box_cookies_c": ("boxlow", (.20, .10, .07), "MIDNIGHT", "CREME SANDWICH", "", (26, 26, 60), (240, 240, 250), W_, "sandwich", "righteous"),
    "box_snack_a": ("box", (.17, .20, .05), "MOUSETRAP", "CHEESE PUFFS", "", (244, 150, 20), (255, 236, 130), W_, "puffs", "bangers"),
    "box_snack_b": ("box", (.17, .20, .05), "TRAILHEAD", "TRAIL MIX", "NUTS & FRUIT", (52, 92, 60), (228, 180, 90), (255, 230, 150), "nuts", "alfa-slab-one"),
    "box_snack_c": ("box", (.17, .20, .05), "MATINEE", "POPCORN", "BUTTER", (196, 30, 34), (255, 226, 90), (255, 236, 110), "popcorn", "luckiest-guy"),
    "box_tissue": ("boxlow", (.23, .10, .12), "SOFTLY", "TISSUES", "160 SHEETS", (150, 200, 226), (250, 250, 255), W_, "flowers", "pacifico"),
    # household
    "roll_towel": ("roll", (.12, .28, .12), "STOUT", "PAPER TOWELS", "2-PLY", (244, 246, 250), (30, 110, 190), (22, 84, 160), "stripes", "bowlby-one"),
    "roll_tp": ("rolls4", (.22, .22, .11), "SOFTLY", "BATH TISSUE", "4 ROLLS", (240, 236, 250), (150, 110, 200), (112, 70, 170), "flowers", "pacifico"),
    "jug_detergent": ("jug", (.19, .27, .10), "TORRENT", "DETERGENT", "LAUNDRY", (236, 90, 20), (30, 60, 160), W_, "swirl", "bangers"),
    "jug_bleach": ("jug", (.14, .29, .10), "WHITEOUT", "BLEACH", "DISINFECTS", (30, 80, 180), (250, 250, 255), W_, "drops", "anton"),
    "spray_cleaner": ("spray", (.09, .27, .06), "SPARKLE", "GLASS CLEANER", "STREAK FREE", (240, 248, 255), (20, 120, 200), (12, 88, 170), "sparkle", "righteous"),
    # bars (lying: the "front" is the top)
    "candy_bar_a": ("bar", (.13, .025, .035), "ZAP", "CARAMEL CRUNCH", "", (206, 30, 30), (255, 206, 50), (255, 226, 70), "swirl", "bangers"),
    "candy_bar_b": ("bar", (.13, .025, .035), "FROST", "MINT CHOC", "", (18, 120, 110), (200, 255, 236), W_, "leaf", "righteous"),
    "candy_bar_c": ("bar", (.13, .025, .035), "CHEWY", "PEANUT BAR", "", (30, 84, 180), (255, 200, 90), W_, "peanut", "chewy"),
    "candy_bar_d": ("bar", (.13, .025, .035), "GOOP", "BERRY CHEW", "", (150, 28, 120), (160, 255, 120), (190, 255, 140), "berries", "creepster"),
    "choc_a": ("slab", (.16, .014, .075), "COCOA", "MILK CHOCOLATE", "", (92, 44, 22), (232, 186, 90), (244, 208, 120), "choc", "lobster"),
    "choc_b": ("slab", (.16, .014, .075), "COCOA", "DARK 70%", "", (28, 20, 28), (200, 60, 50), (236, 206, 140), "choc", "lobster"),
    "choc_c": ("slab", (.16, .014, .075), "COCOA", "HAZELNUT", "", (30, 82, 60), (236, 200, 120), (250, 226, 160), "nuts", "lobster"),
    # the fridges: dairy, juice, frozen food
    "milk_whole": ("gallon", (.15, .26, .15), "HOLLIS DAIRY", "WHOLE MILK", "ONE GALLON", (250, 250, 252), (200, 34, 40), (190, 26, 34), "cow", "alfa-slab-one"),
    "milk_two": ("gallon", (.15, .26, .15), "HOLLIS DAIRY", "2% MILK", "ONE GALLON", (250, 250, 252), (34, 92, 180), (24, 74, 160), "cow", "alfa-slab-one"),
    "milk_choc": ("carton", (.075, .20, .075), "HOLLIS DAIRY", "CHOCOLATE MILK", "ONE PINT", (108, 60, 32), (250, 226, 180), (255, 236, 200), "cow", "chewy"),
    "juice_orange": ("carton", (.095, .25, .095), "SUNNY", "ORANGE JUICE", "NOT FROM CONCENTRATE", (246, 150, 30), (255, 236, 120), W_, "orange", "luckiest-guy"),
    "juice_apple": ("carton", (.095, .25, .095), "GREEN ACRE", "APPLE JUICE", "100% JUICE", (96, 158, 52), (250, 232, 150), W_, "apple", "luckiest-guy"),
    "tub_yogurt_a": ("tub", (.08, .09, .08), "MEADOW", "STRAWBERRY", "YOGURT", (255, 244, 246), (226, 70, 100), (190, 30, 66), "strawberry", "pacifico"),
    "tub_yogurt_b": ("tub", (.08, .09, .08), "MEADOW", "BLUEBERRY", "YOGURT", (244, 246, 255), (84, 92, 190), (54, 56, 150), "berries", "pacifico"),
    "tub_cottage": ("tub", (.115, .10, .115), "HOLLIS DAIRY", "COTTAGE CHEESE", "SMALL CURD", (236, 246, 250), (30, 120, 150), (18, 92, 122), "cow", "lobster"),
    "eggs_large": ("eggs", (.30, .075, .115), "GREEN ACRE", "LARGE EGGS", "ONE DOZEN", (196, 206, 190), (236, 210, 120), (70, 84, 60), "egg", "alfa-slab-one"),
    "butter_salted": ("boxlow", (.14, .07, .07), "HOLLIS DAIRY", "BUTTER", "LIGHTLY SALTED", (250, 226, 120), (30, 84, 160), (24, 70, 140), "butter", "lobster"),
    "cheese_cheddar": ("boxlow", (.17, .075, .06), "MOUSETRAP", "CHEDDAR", "SHARP", (232, 120, 26), (255, 222, 110), W_, "cheese", "alfa-slab-one"),
    "frozen_pizza_a": ("box", (.26, .26, .036), "NONNA'S", "PEPPERONI", "PIZZA", (178, 30, 30), (255, 214, 90), W_, "pizza", "lobster"),
    "frozen_pizza_b": ("box", (.26, .26, .036), "NONNA'S", "SUPREME", "PIZZA", (30, 92, 60), (255, 226, 130), W_, "pizza", "lobster"),
    "frozen_dinner_a": ("box", (.23, .165, .045), "BIG RUFUS", "MAC DINNER", "HEAT AND EAT", (32, 80, 176), (255, 186, 30), (255, 214, 50), "mac", "chewy"),
    "frozen_dinner_b": ("box", (.23, .165, .045), "BELLA SERA", "SPAGHETTI", "HEAT AND EAT", (120, 30, 40), (246, 212, 100), W_, "spaghetti", "lobster"),
    "frozen_peas": ("sack", (.17, .22, .055), "GREEN ACRE", "FROZEN PEAS", "1 LB", (226, 240, 246), (52, 130, 64), (26, 96, 48), "peas", "bowlby-one"),
    "ice_vanilla": ("tub", (.125, .13, .125), "SNOWCAP", "VANILLA", "ICE CREAM", (252, 240, 206), (206, 150, 60), (150, 92, 24), "cone", "shrikhand"),
    "ice_chocolate": ("tub", (.125, .13, .125), "SNOWCAP", "CHOCOLATE", "ICE CREAM", (96, 52, 30), (250, 206, 160), W_, "cone", "shrikhand"),
    "ice_strawberry": ("tub", (.125, .13, .125), "SNOWCAP", "STRAWBERRY", "ICE CREAM", (250, 190, 204), (190, 40, 80), (170, 24, 66), "cone", "shrikhand"),
}


# ====================================================================== pictures (centred on x, y; r = half size)
def _blobs(c, x, y, r, n, fn, sx=1.0, sy=0.75):
    pts = []
    for i in range(n):
        a, q = c.r.random() * math.tau, math.sqrt(c.r.random())
        pts.append((y + math.sin(a) * q * r * sy, x + math.cos(a) * q * r * sx))
    for yy, xx in sorted(pts):
        fn(xx, yy)


def _shiny(c, x, y, rx, ry, col):
    c.ell(x, y, rx, ry, mix(col, K_, 0.35))
    c.ell(x - rx * .04, y - ry * .06, rx * .92, ry * .92, col)
    c.ell(x - rx * .25, y - ry * .3, rx * .5, ry * .42, mix(col, W_, 0.25))
    c.ell(x - rx * .36, y - ry * .42, rx * .16, ry * .13, mix(col, W_, 0.85))


def _bean(c, x, y, r, col):
    c.ell(x, y, r, r * .68, mix(col, K_, .4))
    c.ell(x - r * .05, y - r * .08, r * .86, r * .54, col)
    c.ell(x - r * .3, y - r * .25, r * .28, r * .13, mix(col, W_, .6))


def _bowl(c, x, y, r, inner, piece, n=46, rim=(250, 250, 252), milk=(252, 250, 244)):
    c.ell(x, y + r * .62, r * .95, r * .16, (0, 0, 0)) if False else None
    c.poly([(x - r, y), (x - r * .55, y + r * .72), (x + r * .55, y + r * .72), (x + r, y)], mix(rim, (90, 110, 160), .25))
    c.poly([(x - r, y), (x - r * .55, y + r * .72), (x - r * .1, y + r * .72), (x - r * .3, y)], rim)
    c.ell(x, y, r, r * .34, mix(rim, K_, .12))
    c.ell(x, y, r * .93, r * .29, milk)
    _blobs(c, x, y - r * .06, r * .82, n, piece, 1.0, .3)
    c.arc(x, y, r, r * .34, 8, 172, rim, r * .05)


def pic(c, k, x, y, r, a, b):
    R = c.r
    if k == "beans" or k.startswith("beans_"):
        col = {"beans": (150, 72, 30), "beans_p": (190, 130, 90), "beans_b": (38, 34, 44), "beans_r": (150, 36, 34)}[k]
        if k == "beans":
            c.ell(x, y + r * .1, r * 1.05, r * .72, (96, 34, 14))
        _blobs(c, x, y, r * .95, 38, lambda xx, yy: _bean(c, xx, yy, r * .2, mix(col, (230, 180, 140) if k == "beans_p" else W_, R.random() * .22)))
    elif k in ("soup", "chili"):
        body = (214, 56, 30) if k == "soup" else (140, 40, 20)
        c.ell(x, y + r * .25, r * 1.25, r * .5, (225, 222, 214))
        c.poly([(x - r, y), (x - r * .6, y + r * .6), (x + r * .6, y + r * .6), (x + r, y)], (244, 242, 236))
        c.ell(x, y, r, r * .36, (210, 206, 198))
        c.ell(x, y, r * .92, r * .3, body)
        if k == "soup":
            c.arc(x, y, r * .55, r * .16, 20, 330, (250, 226, 200), r * .07)
            for i in range(3):
                c.ell(x + (i - 1) * r * .16, y - r * .02 * (i % 2), r * .07, r * .04, (60, 130, 50))
        else:
            _blobs(c, x, y, r * .75, 16, lambda xx, yy: _bean(c, xx, yy, r * .12, (110, 26, 20)), 1, .28)
            _blobs(c, x, y, r * .7, 9, lambda xx, yy: c.rect(xx, yy, xx + r * .1, yy + r * .07, (240, 180, 50)), 1, .26)
        for i in (-1, 0, 1):
            c.line([(x + i * r * .35 + math.sin(t * .9 + i) * r * .07, y - r * .42 - t * r * .09) for t in range(7)], mix(a, W_, .45), r * .05)
    elif k in ("tomato",):
        _shiny(c, x + r * .5, y + r * .12, r * .55, r * .5, (206, 38, 28))
        _shiny(c, x - r * .3, y, r * .72, r * .66, (222, 46, 32))
        for i in range(6):
            t = i * math.tau / 6 + .3
            c.poly([(x - r * .3, y - r * .52), (x - r * .3 + math.cos(t) * r * .1, y - r * .5 + math.sin(t) * r * .05), (x - r * .3 + math.cos(t) * r * .42, y - r * .5 + math.sin(t) * r * .2)], (46, 124, 50))
        c.line([(x - r * .3, y - r * .5), (x - r * .24, y - r * .8)], (46, 104, 40), r * .08)
    elif k == "corn":
        for s, ang in ((-1, -.5), (1, .45)):
            for i in range(9):
                for j in range(5):
                    t = i / 8 - .5
                    w = (1 - (2 * t) ** 2 * .75) * .26
                    px, py = (j - 2) / 2 * w * r, t * r * 1.7
                    X = x + s * r * .32 + px * math.cos(ang) - py * math.sin(ang)
                    Y = y + px * math.sin(ang) + py * math.cos(ang)
                    c.ell(X, Y, r * .085, r * .1, mix((252, 206, 50), (214, 140, 20), abs(j - 2) / 3))
            q = .95 * r
            bx, by = x + s * r * .32 - q * math.sin(ang), y + q * math.cos(ang)
            for e in (-.35, .35):
                c.poly([(bx, by), (bx + math.sin(ang + e) * r * 1.0 + e * r * .5, by - math.cos(ang + e) * r * 1.0), (bx + e * r * .3, by - r * .3)], (74, 156, 62) if e < 0 else (48, 120, 48))
    elif k == "fish":
        c.ell(x, y, r * 1.0, r * .42, (40, 92, 150))
        c.ell(x, y + r * .1, r * .92, r * .28, (190, 214, 226))
        c.poly([(x + r * .8, y), (x + r * 1.35, y - r * .45), (x + r * 1.18, y), (x + r * 1.35, y + r * .45)], (40, 92, 150))
        c.poly([(x - r * .1, y - r * .36), (x + r * .25, y - r * .72), (x + r * .4, y - r * .3)], (30, 74, 128))
        c.ell(x - r * .62, y - r * .06, r * .09, r * .09, W_); c.ell(x - r * .62, y - r * .06, r * .045, r * .045, K_)
        c.arc(x - r * .4, y, r * .14, r * .3, -80, 80, (24, 60, 110), r * .05)
    elif k == "peach":
        for i, (dx, dy) in enumerate(((-.5, .1), (.45, .15), (0, -.12))):
            c.ell(x + dx * r, y + dy * r, r * .62, r * .56, (222, 96, 40)); c.ell(x + dx * r - r * .06, y + dy * r - r * .05, r * .54, r * .48, (252, 176, 72)); c.ell(x + dx * r - r * .14, y + dy * r - r * .14, r * .26, r * .2, (255, 214, 130))
        c.poly([(x, y - r * .6), (x + r * .5, y - r * .95), (x + r * .28, y - r * .5)], (70, 146, 60))
    elif k == "peas":
        c.ell(x, y + r * .05, r * 1.15, r * .4, (52, 128, 50)); c.ell(x, y, r * 1.02, r * .28, (120, 190, 80))
        for i in range(6):
            _shiny(c, x + (i - 2.5) * r * .33, y - r * .02, r * .2, r * .2, (86, 172, 60))
    elif k == "dog":
        f, e = (176, 116, 62), (104, 60, 30)
        c.ell(x, y, r * .72, r * .7, f); c.ell(x - r * .7, y - r * .05, r * .24, r * .52, e); c.ell(x + r * .7, y - r * .05, r * .24, r * .52, e)
        c.ell(x, y + r * .3, r * .42, r * .34, (240, 220, 190)); c.ell(x, y + r * .14, r * .16, r * .11, K_)
        for s in (-1, 1):
            c.ell(x + s * r * .28, y - r * .16, r * .1, r * .12, K_); c.ell(x + s * r * .25, y - r * .2, r * .035, r * .035, W_)
        c.ell(x, y + r * .52, r * .13, r * .19, (226, 90, 100)); c.arc(x, y + r * .22, r * .22, r * .2, 10, 170, K_, r * .05)
    elif k == "coffee":
        c.ell(x, y + r * .7, r * .95, r * .16, mix(a, W_, .75)); c.poly([(x - r * .6, y - r * .2), (x - r * .4, y + r * .66), (x + r * .4, y + r * .66), (x + r * .6, y - r * .2)], (246, 240, 226))
        c.arc(x + r * .58, y + r * .16, r * .26, r * .26, -90, 100, (246, 240, 226), r * .11); c.ell(x, y - r * .2, r * .6, r * .17, (214, 206, 190)); c.ell(x, y - r * .19, r * .52, r * .12, (70, 36, 18))
        for i in (-1, 1):
            c.line([(x + i * r * .2 + math.sin(t) * r * .07, y - r * .42 - t * r * .09) for t in range(6)], b, r * .06)
    elif k == "drops":
        for dx, dy, s in ((0, 0, .8), (-.75, .35, .42), (.72, .3, .46)):
            q = s * r; X, Y = x + dx * r, y + dy * r
            c.poly([(X, Y - q * 1.1), (X - q * .52, Y + q * .1), (X + q * .52, Y + q * .1)], b); c.ell(X, Y + q * .28, q * .57, q * .57, b); c.ell(X - q * .2, Y + q * .2, q * .13, q * .24, mix(b, W_, .75))
    elif k == "bolt":
        c.poly([(x + r * .25, y - r), (x - r * .55, y + r * .12), (x - r * .05, y + r * .12), (x - r * .28, y + r), (x + r * .6, y - r * .2), (x + r * .08, y - r * .2)], b)
    elif k == "swirl":
        c.line([(x + (t - 10) * r * .16, y + math.sin(t * .32) * r * .3) for t in range(21)], b, r * .2); c.line([(x + (t - 10) * r * .16, y + r * .3 + math.sin(t * .32) * r * .3) for t in range(21)], mix(a, b, .45), r * .09)
    elif k in ("orange", "lime"):
        o = (250, 150, 30) if k == "orange" else (110, 190, 50)
        c.ell(x, y, r * .85, r * .85, mix(o, K_, .15)); c.ell(x, y, r * .76, r * .76, mix(o, W_, .75))
        for i in range(8):
            t = i * math.tau / 8
            c.poly([(x + math.cos(t + .39) * r * .08, y + math.sin(t + .39) * r * .08), (x + math.cos(t + .1) * r * .68, y + math.sin(t + .1) * r * .68), (x + math.cos(t + .68) * r * .68, y + math.sin(t + .68) * r * .68)], mix(o, W_, .15))
    elif k == "leaf":
        for s in (-1, 1):
            c.poly([(x, y + r * .5), (x + s * r * .3, y - r * .1), (x + s * r * .95, y - r * .5), (x + s * r * .72, y + r * .2)], (62, 140, 64) if s < 0 else (42, 112, 52)); c.line([(x, y + r * .5), (x + s * r * .8, y - r * .36)], (170, 214, 140), r * .05)
    elif k == "berries":
        for i, (dx, dy) in enumerate(((-.45, .25), (.42, .28), (0, -.2), (-.05, .5), (.7, -.15), (-.72, -.12))):
            _shiny(c, x + dx * r, y + dy * r, r * .36, r * .36, (74, 60, 160) if i % 3 else (150, 40, 110)); c.ell(x + dx * r + r * .03, y + dy * r - r * .16, r * .09, r * .06, (40, 30, 90))
    elif k == "barrel":
        c.ell(x, y, r * .72, r * .95, (150, 92, 40)); c.rect(x - r * .6, y - r * .85, x + r * .6, y + r * .85, (166, 104, 48))
        for i in range(-2, 3):
            c.line([(x + i * r * .24, y - r * .85), (x + i * r * .28, y + r * .85)], (110, 62, 26), r * .04)
        for yy in (-.6, -.1, .5):
            c.rect(x - r * .7, y + yy * r, x + r * .7, y + (yy + .13) * r, (70, 66, 66))
    elif k in ("cheese",):
        c.poly([(x - r, y + r * .1), (x + r * .5, y - r * .6), (x + r, y - r * .1), (x + r, y + r * .6), (x - r, y + r * .6)], (250, 206, 80)); c.poly([(x - r, y + r * .1), (x + r * .5, y - r * .6), (x + r, y - r * .1)], (255, 232, 150))
        for dx, dy, q in ((-.4, .34, .14), (.2, .25, .11), (.6, .4, .13)):
            c.ell(x + dx * r, y + dy * r, q * r, q * r, (214, 160, 40))
    elif k == "pickle":
        for s, dy in ((-1, .22), (1, -.18)):
            c.ell(x + s * r * .1, y + dy * r, r * .95, r * .3, (52, 96, 30)); c.ell(x + s * r * .08, y + dy * r - r * .04, r * .86, r * .22, (104, 152, 52))
            for i in range(7):
                c.ell(x + (i - 3) * r * .24, y + dy * r + (i % 2) * r * .1 - r * .06, r * .035, r * .035, (190, 214, 120))
    elif k == "peanut":
        for s, ang in ((-1, -.45), (1, .5)):
            for q in (-.32, .32):
                X, Y = x + s * r * .36 + math.cos(ang) * q * r, y + math.sin(ang) * q * r
                c.ell(X, Y, r * .36, r * .3, (150, 94, 40)); c.ell(X - r * .03, Y - r * .04, r * .31, r * .24, (222, 168, 92))
                for i in range(4):
                    c.ell(X + (i - 1.5) * r * .13, Y + (i % 2 - .5) * r * .16, r * .03, r * .03, (150, 94, 40))
    elif k == "strawberry":
        for dx, dy in ((-.42, .1), (.45, .18), (0, -.08)):
            X, Y = x + dx * r, y + dy * r
            c.poly([(X - r * .42, Y - r * .3), (X + r * .42, Y - r * .3), (X, Y + r * .6)], (206, 26, 44)); c.ell(X, Y - r * .2, r * .43, r * .3, (214, 32, 48))
            for i in range(7):
                c.ell(X + (i % 3 - 1) * r * .2, Y - r * .2 + (i // 3) * r * .2, r * .025, r * .04, (255, 220, 120))
            for i in range(5):
                c.poly([(X, Y - r * .4), (X + (i - 2) * r * .2, Y - r * .28), (X + (i - 2) * r * .12, Y - r * .52)], (60, 150, 60))
    elif k == "mustard":
        c.line([(x - r + t * r * .2, y + math.sin(t * 1.3) * r * .35) for t in range(11)], (255, 226, 60), r * .28)
    elif k == "pancake":
        for i in range(4):
            c.ell(x, y + r * (.5 - i * .22), r, r * .3, (150, 86, 34)); c.ell(x, y + r * (.44 - i * .22), r * .97, r * .27, (232, 170, 90))
        c.ell(x, y - r * .24, r * .6, r * .15, (130, 60, 16)); c.rect(x + r * .5, y - r * .2, x + r * .64, y + r * .45, (130, 60, 16), r * .06); c.rect(x - r * .18, y - r * .5, x + r * .18, y - r * .24, (255, 236, 130), r * .04)
    elif k == "sunflower":
        for i in range(16):
            t = i * math.tau / 16
            c.poly([(x + math.cos(t - .16) * r * .4, y + math.sin(t - .16) * r * .4), (x + math.cos(t) * r, y + math.sin(t) * r), (x + math.cos(t + .16) * r * .4, y + math.sin(t + .16) * r * .4)], (250, 190, 30) if i % 2 else (255, 236, 200) if a[0] > 238 and a[1] < 216 else (255, 216, 60))
        c.ell(x, y, r * .44, r * .44, (96, 54, 22)); _blobs(c, x, y, r * .36, 26, lambda xx, yy: c.ell(xx, yy, r * .04, r * .04, (170, 110, 40)), 1, 1)
    elif k == "rice":
        c.ell(x, y + r * .2, r * 1.05, r * .5, mix(b, K_, .1)); c.ell(x, y + r * .06, r * .95, r * .42, W_)
        _blobs(c, x, y - r * .05, r * .9, 90, lambda xx, yy: c.line([(xx, yy), (xx + R.uniform(-.1, .1) * r, yy + R.uniform(-.05, .05) * r)], mix((255, 255, 250), (196, 180, 150), R.random() * .7), r * .05), 1, .42)
    elif k == "wheat":
        for s in (-1, 0, 1):
            c.line([(x, y + r), (x + s * r * .5, y - r * .5)], (190, 140, 50), r * .06)
            for i in range(6):
                X, Y = x + s * r * (.18 + i * .075), y + r * (.1 - i * .2)
                for e in (-1, 1):
                    c.ell(X + e * r * .1, Y, r * .09, r * .15, (232, 184, 80) if e < 0 else (206, 150, 50))
    elif k == "sugar":
        for i, (dx, dy) in enumerate(((-.5, .3), (.45, .32), (0, .36), (-.24, -.12), (.25, -.1), (0, -.5))):
            X, Y, q = x + dx * r, y + dy * r, r * .27
            c.poly([(X - q, Y - q * .5), (X, Y - q), (X + q, Y - q * .5), (X, Y)], W_); c.poly([(X - q, Y - q * .5), (X, Y), (X, Y + q * 1.1), (X - q, Y + q * .6)], (226, 226, 236)); c.poly([(X + q, Y - q * .5), (X, Y), (X, Y + q * 1.1), (X + q, Y + q * .6)], (196, 198, 214))
    elif k == "dots":
        for i in range(9):
            for j in range(3):
                c.ell(x + (i - 4) * r * .5, y + (j - 1) * r * .62 + (i % 2) * r * .3, r * .2, r * .2, [(224, 44, 44), (50, 110, 200), (250, 200, 50)][(i + j) % 3])
    elif k.startswith("bowl_"):
        def flake(xx, yy):
            q = r * .13; co = mix((236, 164, 50), (190, 104, 24), R.random() * .7); c.poly([(xx + math.cos(t) * q * R.uniform(.7, 1.2), yy + math.sin(t) * q * .7) for t in (0, 1.1, 2.2, 3.4, 4.6, 5.5)], co)
        def ball(xx, yy):
            _shiny(c, xx, yy, r * .1, r * .09, mix((112, 58, 26), (70, 32, 14), R.random()))
        def ring(xx, yy, cols=((222, 176, 100),)):
            co = R.choice(cols); c.ell(xx, yy, r * .12, r * .09, mix(co, K_, .25)); c.ell(xx, yy - r * .015, r * .11, r * .075, co); c.ell(xx, yy, r * .045, r * .03, mix(co, K_, .45))
        fn = {"bowl_flakes": flake, "bowl_choco": ball, "bowl_rings": ring, "bowl_loops": lambda xx, yy: ring(xx, yy, ((236, 60, 70), (250, 200, 50), (80, 190, 90), (70, 140, 230), (240, 130, 40), (180, 90, 200)))}[k]
        _bowl(c, x, y, r, None, fn, 60, rim=(248, 248, 252) if k != "bowl_choco" else (240, 120, 60))
        for i in range(6):
            fn(x + R.uniform(-.8, .8) * r, y - r * R.uniform(.45, .95))
    elif k == "spaghetti":
        for i in range(23):
            c.line([(x - r * .16 + (i - 11) * r * .012, y), (x + (i - 11) * r * .062, y - r * 1.1)], mix((250, 220, 120), (206, 150, 50), (i % 3) / 2.2), r * .05); c.line([(x - r * .0 + (i - 11) * r * .012, y), (x + (i - 11) * r * .062, y + r * 1.1)], mix((250, 220, 120), (206, 150, 50), (i % 3) / 2.2), r * .05)
        c.rect(x - r * .24, y - r * .09, x + r * .2, y + r * .09, (186, 32, 30), r * .04)
    elif k in ("penne", "mac"):
        if k == "mac":
            c.ell(x, y + r * .2, r * 1.15, r * .72, W_); c.ell(x, y + r * .12, r * 1.0, r * .6, (246, 160, 30))
        def tube(xx, yy):
            t = R.uniform(0, math.pi); q = r * .2; co = (246, 206, 110) if k == "penne" else (255, 190, 40)
            if k == "mac":
                c.arc(xx, yy, q, q, math.degrees(t), math.degrees(t) + 200, mix(co, (190, 100, 10), .5), q * .72); c.arc(xx, yy, q * .97, q * .97, math.degrees(t), math.degrees(t) + 200, co, q * .46)
            else:
                dx, dy = math.cos(t) * q * 1.3, math.sin(t) * q * 1.3
                c.line([(xx - dx, yy - dy), (xx + dx, yy + dy)], (180, 124, 40), q * .85); c.line([(xx - dx * .95, yy - dy * .95), (xx + dx * .95, yy + dy * .95)], co, q * .62); c.ell(xx + dx, yy + dy, q * .26, q * .26, (150, 96, 30))
        _blobs(c, x, y + (r * .1 if k == "mac" else 0), r * .9, 34 if k == "penne" else 40, tube, 1, .62)
    elif k in ("cake", "brownie"):
        dark = k == "brownie"
        A_, B_ = ((92, 46, 24), (58, 26, 14)) if dark else ((250, 214, 110), (236, 180, 70))
        c.ell(x, y + r * .62, r * 1.2, r * .2, (235, 235, 240))
        c.poly([(x - r, y - r * .1), (x + r * .8, y - r * .1), (x + r * .8, y + r * .6), (x - r, y + r * .6)], A_)
        c.poly([(x + r * .8, y - r * .1), (x + r * 1.05, y - r * .4), (x + r * 1.05, y + r * .32), (x + r * .8, y + r * .6)], B_)
        if not dark:
            c.rect(x - r, y + r * .2, x + r * .8, y + r * .32, (255, 246, 236))
        c.poly([(x - r, y - r * .1), (x - r * .4, y - r * .46), (x + r * 1.05, y - r * .42), (x + r * .8, y - r * .04)], (110, 58, 30) if dark else (255, 170, 190))
        c.rect(x - r, y - r * .16, x + r * .82, y + r * .03, (110, 58, 30) if dark else (255, 150, 176), r * .06)
        _blobs(c, x, y - r * .28, r * .7, 14, lambda xx, yy: c.ell(xx, yy, r * .04, r * .03, R.choice([(250, 220, 170)] if dark else [(80, 170, 230), (250, 230, 90), W_])), 1, .16)
    elif k in ("crackers", "cheesecr"):
        co = (238, 200, 130) if k == "crackers" else (250, 160, 40)
        for i in range(7):
            X, Y, q, t = x + (i % 4 - 1.5) * r * .55 + (i // 4) * r * .25, y + (i // 4 - .4) * r * .62, r * .36, R.uniform(-.3, .3)
            pts = [(X + (u * math.cos(t) - v * math.sin(t)) * q, Y + (u * math.sin(t) + v * math.cos(t)) * q) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            c.poly([(p[0] + q * .1, p[1] + q * .14) for p in pts], mix(co, K_, .45)); c.poly(pts, mix(co, W_, .1 * (i % 3)))
            for u in range(3):
                for v in range(3):
                    c.ell(X + ((u - 1) * .55 * math.cos(t) - (v - 1) * .55 * math.sin(t)) * q, Y + ((u - 1) * .55 * math.sin(t) + (v - 1) * .55 * math.cos(t)) * q, q * .07, q * .07, mix(co, K_, .5))
    elif k == "cow":
        c.ell(x, y, r * .95, r * .62, (252, 252, 250)); c.ell(x - r * .55, y - r * .2, r * .3, r * .26, (30, 28, 32)); c.ell(x + r * .5, y + r * .12, r * .34, r * .24, (30, 28, 32)); c.ell(x + r * .12, y - r * .42, r * .2, r * .13, (30, 28, 32))
        c.ell(x, y + r * .34, r * .42, r * .26, (244, 176, 176)); c.ell(x - r * .16, y + r * .34, r * .06, r * .06, (150, 80, 86)); c.ell(x + r * .16, y + r * .34, r * .06, r * .06, (150, 80, 86))
        for s in (-1, 1):
            c.ell(x + s * r * .3, y - r * .06, r * .08, r * .1, K_)
    elif k == "apple":
        _shiny(c, x - r * .2, y + r * .1, r * .55, r * .6, (196, 40, 34)); _shiny(c, x + r * .22, y + r * .1, r * .55, r * .6, (212, 52, 38))
        c.line([(x, y - r * .3), (x + r * .1, y - r * .85)], (92, 58, 30), r * .1); c.poly([(x + r * .08, y - r * .62), (x + r * .5, y - r * .95), (x + r * .62, y - r * .6)], (70, 150, 60))
    elif k == "egg":
        for dx, dy, q in ((-.62, .1, .52), (.62, .1, .52), (0, .02, .6)):
            c.ell(x + dx * r, y + dy * r, q * r * .82, q * r * 1.1, (206, 170, 130)); c.ell(x + dx * r - r * .04, y + dy * r - r * .05, q * r * .74, q * r * 1.0, (244, 220, 190)); c.ell(x + dx * r - r * .14, y + dy * r - r * .24, q * r * .22, q * r * .3, (255, 246, 232))
    elif k == "butter":
        c.poly([(x - r, y - r * .1), (x - r * .6, y - r * .45), (x + r, y - r * .45), (x + r * .6, y - r * .1)], (255, 240, 160)); c.rect(x - r, y - r * .1, x + r * .6, y + r * .45, (246, 212, 90)); c.poly([(x + r * .6, y - r * .1), (x + r, y - r * .45), (x + r, y + r * .1), (x + r * .6, y + r * .45)], (222, 180, 60))
        c.line([(x + r * .1, y - r * .1), (x + r * .1, y + r * .45)], (222, 180, 60), r * .05)
    elif k == "pizza":
        c.ell(x, y, r * 1.02, r * .82, (150, 88, 36)); c.ell(x, y - r * .03, r * .98, r * .78, (214, 150, 74)); c.ell(x, y - r * .03, r * .82, r * .64, (196, 60, 30)); c.ell(x, y - r * .04, r * .78, r * .6, (250, 206, 96))
        _blobs(c, x, y, r * .66, 11, lambda xx, yy: (c.ell(xx, yy, r * .13, r * .1, (140, 26, 22)), c.ell(xx, yy - r * .01, r * .11, r * .08, (196, 50, 36))), 1.0, .72)
        _blobs(c, x, y, r * .7, 12, lambda xx, yy: c.ell(xx, yy, r * .04, r * .025, (60, 130, 50)), 1.0, .72)
    elif k == "cone":
        c.poly([(x - r * .42, y), (x + r * .42, y), (x, y + r * .98)], (214, 158, 84))
        for i in (-.2, .0, .2):
            c.line([(x + i * r - r * .1, y + r * .05), (x + i * r * .4 + r * .06, y + r * .6)], (170, 112, 50), r * .04)
        for dx, dy in ((-.3, -.16), (.3, -.16), (0, -.52)):
            _shiny(c, x + dx * r, y + dy * r, r * .4, r * .36, mix(a, (255, 236, 214), .25))
        c.ell(x, y - r * .9, r * .11, r * .11, (206, 30, 40))
    elif k in ("cookies", "sandwich"):
        for i, (dx, dy) in enumerate(((-1.1, .1), (1.1, .12), (0, -.05))):
            X, Y, q = x + dx * r * .75, y + dy * r, r * .62
            if k == "sandwich":
                c.ell(X, Y + q * .28, q, q * .8, (24, 18, 20)); c.ell(X, Y + q * .14, q * .97, q * .78, W_); c.ell(X, Y - q * .04, q, q * .8, (44, 32, 32)); c.ell(X, Y - q * .04, q * .72, q * .55, (62, 46, 44))
            else:
                c.ell(X + q * .05, Y + q * .1, q, q * .9, (120, 66, 26)); c.ell(X, Y, q, q * .88, (214, 150, 80)); c.ell(X - q * .1, Y - q * .12, q * .75, q * .62, (230, 172, 100))
                for j in range(8):
                    t = j * 2.4; c.ell(X + math.cos(t) * q * (.2 + .07 * j), Y + math.sin(t) * q * (.18 + .06 * j), q * .12, q * .1, (64, 32, 16))
    elif k in ("chips", "nachos", "nachos_hot", "puffs", "popcorn", "nuts"):
        def one(xx, yy):
            t = R.uniform(0, math.tau)
            if k == "chips":
                q = r * R.uniform(.26, .36); co = mix((250, 206, 90), (226, 160, 50), R.random())
                c.ell(xx + q * .06, yy + q * .12, q, q * .72, mix(co, (120, 60, 0), .5)); c.ell(xx, yy, q, q * .7, co); c.arc(xx, yy + q * .1, q * .7, q * .4, 200, 340, mix(co, W_, .5), q * .1)
            elif k.startswith("nachos"):
                q = r * R.uniform(.34, .44); co = (244, 170, 50) if k == "nachos" else (222, 74, 26)
                p = [(xx + math.cos(t + i * 2.09) * q, yy + math.sin(t + i * 2.09) * q * .85) for i in range(3)]
                c.poly([(u + q * .06, v + q * .14) for u, v in p], mix(co, K_, .5)); c.poly(p, co)
                for i in range(7):
                    c.ell(xx + R.uniform(-.3, .3) * q, yy + R.uniform(-.28, .28) * q, q * .05, q * .05, (190, 50, 20) if k == "nachos" else (90, 10, 10))
            elif k == "puffs":
                q = r * .15
                p = [(xx + math.cos(t) * u * q, yy + math.sin(t) * u * q + abs(u) * q * .2) for u in (-1.6, -.8, 0, .8, 1.6)]
                c.line(p, (190, 90, 0), q * 1.7); c.line(p, (252, 160, 30), q * 1.35); c.line([(u - q * .15, v - q * .3) for u, v in p], (255, 206, 100), q * .35)
            elif k == "popcorn":
                q = r * .13
                for i in range(5):
                    c.ell(xx + math.cos(t + i * 1.26) * q * .8, yy + math.sin(t + i * 1.26) * q * .8, q * .8, q * .75, mix((255, 250, 226), (250, 214, 120), R.random() * .8))
                c.ell(xx, yy, q * .3, q * .25, (200, 130, 40))
            else:
                q = r * .19; i = R.randrange(4)
                if i == 0: _bean(c, xx, yy, q, (196, 126, 60))
                elif i == 1: _shiny(c, xx, yy, q * .6, q * .5, (120, 26, 34))
                elif i == 2: c.poly([(xx - q, yy), (xx, yy - q * .6), (xx + q, yy), (xx, yy + q * .6)], (224, 180, 110)); c.line([(xx - q * .8, yy), (xx + q * .8, yy)], (160, 104, 50), q * .12)
                else: _shiny(c, xx, yy, q * .55, q * .55, (110, 64, 30))
        _blobs(c, x, y, r * .95, {"chips": 26, "nachos": 20, "nachos_hot": 20, "puffs": 34, "popcorn": 46, "nuts": 46}[k], one, 1.05, .62)
    elif k == "flowers":
        for i in range(8):
            X, Y = x + (i - 3.5) * r * .55, y + ((i * 5) % 3 - 1) * r * .5
            for j in range(5):
                t = j * 1.257 + i; c.ell(X + math.cos(t) * r * .17, Y + math.sin(t) * r * .17, r * .13, r * .13, W_ if i % 2 else mix(b, W_, .35))
            c.ell(X, Y, r * .09, r * .09, (250, 206, 80))
    elif k == "stripes":
        for i in range(-3, 4):
            c.poly([(x + i * r * .6, y + r), (x + i * r * .6 + r * .25, y + r), (x + i * r * .6 + r * .75, y - r), (x + i * r * .6 + r * .5, y - r)], b)
    elif k == "sparkle":
        for dx, dy, q in ((0, 0, 1), (.8, -.55, .45), (-.75, .5, .5)):
            X, Y, q = x + dx * r, y + dy * r, q * r * .8
            c.poly([(X, Y - q), (X + q * .16, Y - q * .16), (X + q, Y), (X + q * .16, Y + q * .16), (X, Y + q), (X - q * .16, Y + q * .16), (X - q, Y), (X - q * .16, Y - q * .16)], b)
    elif k == "choc":
        for i in range(3):
            for j in range(2):
                X, Y, q = x + (i - 1) * r * .62, y + (j - .5) * r * .62, r * .29
                c.rect(X - q, Y - q, X + q, Y + q, (54, 26, 14)); c.rect(X - q * .85, Y - q * .85, X + q * .7, Y + q * .7, (112, 60, 32)); c.rect(X - q * .6, Y - q * .6, X + q * .6, Y + q * .6, (88, 44, 24))


# ====================================================================== panels
def nutrition(c, x, y, w, h, ink=K_):
    c.rect(x, y, x + w, y + h, (250, 250, 246), 1, ink, .6)
    c.text("NUTRITION FACTS", x + w / 2, y + h * .09, w * .88, h * .1, "archivo-black", ink)
    c.rect(x + w * .06, y + h * .17, x + w * .94, y + h * .2, ink)
    for i in range(8):
        yy = y + h * (.26 + i * .088)
        c.rect(x + w * .06, yy, x + w * (.3 + .07 * ((i * 3) % 5)), yy + h * .032, mix(ink, W_, .25)); c.rect(x + w * .78, yy, x + w * .94, yy + h * .032, mix(ink, W_, .25)); c.line([(x + w * .06, yy + h * .058), (x + w * .94, yy + h * .058)], mix(ink, W_, .6), .4)


def two(name):
    """split a product name in up to two balanced lines"""
    ws = name.split(" ")
    if len(ws) == 1:
        return [name]
    best = min(range(1, len(ws)), key=lambda i: max(len(" ".join(ws[:i])), len(" ".join(ws[i:]))))
    return [" ".join(ws[:best]), " ".join(ws[best:])]


def title(c, name, cx, cy, w, h, fnt, col, a, b, ext=2.0, rot=0.0):
    ls = two(name)
    dark = mix(a, K_, .72) if lum(col) > 120 else W_
    u = h / len(ls)
    for i, s in enumerate(ls):
        c.text(s, cx, cy + (i - (len(ls) - 1) / 2) * u, w, u * .86, fnt, mix(col, W_, .35) if lum(col) > 120 else mix(col, W_, .1), dark, max(1.0, u * .07), ext, mix(dark, K_, .35) if lum(dark) < 120 else mix(a, K_, .5), col, rot)


def brandtag(c, s, cx, cy, w, h, bg, ink, fnt="oswald"):
    c.ell(cx, cy, w / 2, h / 2, mix(bg, K_, .3)); c.ell(cx, cy - h * .04, w / 2 - h * .06, h / 2 - h * .06, bg)
    c.arc(cx, cy - h * .04, w / 2 - h * .14, h / 2 - h * .14, 0, 360, ink, max(.6, h * .025))
    c.text(s, cx, cy - h * .04, w * .74, h * .42, fnt, ink)


def front(w, h, spec, seed):
    kind, dims, brand, name, sub, a, b, ink, pk, fnt = spec
    c = C(w, h, a, seed)
    ta = b if lum(b) > lum(a) + 20 or lum(a) > 200 else mix(b, W_, .1)
    if kind == "box":
        c.grad(mix(a, W_, .12), mix(a, K_, .22))
        c.rays(w / 2, h * .68, 18, max(w, h), mix(a, W_, .45), .3)
        c.glow(w / 2, h * .68, w * .62, mix(b, W_, .5), .75, 1.4, mode="mix")
        wide = w > h
        pic(c, pk, w / 2, h * (.72 if not wide else .7), w * (.36 if not wide else .2), a, b)
        c.poly([(0, 0), (w, 0), (w, h * .13), (w / 2, h * .2), (0, h * .13)], b if lum(b) < 235 or lum(a) < 150 else mix(b, a, .2)); c.line([(0, h * .14), (w / 2, h * .21), (w, h * .14)], W_, 1.6)
        c.text(brand, w / 2, h * .075, w * .62, h * .075, "oswald", mix(a, K_, .55) if lum(b) > 130 else W_)
        title(c, name, w / 2, h * (.35 if not wide else .36), w * .9, h * (.29 if not wide else .32), fnt, ink, a, b, 2.4)
        if sub:
            c.poly([(w * .12, h * .515), (w * .88, h * .505), (w * .85, h * .565), (w * .15, h * .575)], mix(a, K_, .55)) if not wide else None
            c.text(sub, w / 2, h * (.54 if not wide else .95), w * .62, h * .04 if not wide else h * .055, "archivo-black", W_)
        tag = {0: ("NEW", (250, 226, 40), (190, 20, 20)), 2: ("50% MORE", (226, 40, 40), W_), 3: ("KIDS!", (60, 170, 90), W_)}.get(seed % 5)
        if tag:
            burst(c, w * .84, h * (.89 if not wide else .78), w * (.13 if not wide else .1), tag[1]); c.text(tag[0], w * .84, h * (.89 if not wide else .78), w * (.17 if not wide else .13), h * .05, "bangers", tag[2], rot=12)
        if not wide: c.text("NET WT 14 OZ", w * .22, h * .965, w * .34, h * .024, "archivo-black", W_)
    elif kind == "boxlow":
        c.grad(mix(a, W_, .14), mix(a, K_, .2)); c.glow(w * .78, h * .55, w * .34, mix(b, W_, .4), .8, 1.3, mode="mix")
        c.poly([(0, 0), (w * .5, 0), (w * .4, h * .2), (0, h * .2)], b); c.text(brand, w * .22, h * .1, w * .34, h * .13, "oswald", mix(a, K_, .5) if lum(b) > 130 else W_)
        pic(c, pk, w * .77, h * .55, h * .33, a, b)
        title(c, name, w * .3, h * .52, w * .54, h * .5, fnt, ink, a, b, 1.6)
        if sub: c.text(sub, w * .28, h * .88, w * .44, h * .1, "archivo-black", mix(ink, W_, .2) if lum(a) < 150 else mix(a, K_, .7))
    elif kind in ("chips",):
        c.grad(mix(a, W_, .2), mix(a, K_, .35)); c.rays(w / 2, h * .66, 16, h, b, .3); c.glow(w / 2, h * .7, w * .6, mix(b, W_, .4), .7, 1.3, mode="mix")
        pic(c, pk, w / 2, h * .74, w * .4, a, b)
        c.ell(w / 2, h * .2, w * .4, h * .085, mix(b, K_, .35)); c.ell(w / 2, h * .195, w * .385, h * .075, b); c.text(brand, w / 2, h * .195, w * .56, h * .095, "bangers", mix(a, K_, .3) if lum(b) > 120 else W_, W_ if lum(b) <= 150 else None, 1.2, rot=3)
        title(c, name, w / 2, h * .4, w * .88, h * .27, fnt, ink, a, b, 2.4, 4)
        if sub: c.text(sub, w / 2, h * .92, w * .5, h * .035, "archivo-black", W_, mix(a, K_, .7), 1.2)
        c.soft(lambda t: [t.line([(w * .12, h * .1), (w * .18, h * .9)], W_, w * .05), t.line([(w * .9, h * .14), (w * .86, h * .8)], W_, w * .025)], 4, .35, "add")
        c.grad(mix(b, K_, .25), mix(b, W_, .3), 0, h * .055); c.grad(mix(b, W_, .3), mix(b, K_, .25), h * .945, h)
        for i in range(int(w / 3)):
            for y0 in (0, h * .945): c.line([(i * 3, y0), (i * 3, y0 + h * .055)], mix(b, K_, .45), .6)
    elif kind == "sack":
        c.grad(mix(a, W_, .15), mix(a, K_, .12)); lt = lum(a) > 150
        c.rect(0, h * .05, w, h * .2, b); c.line([(0, h * .22), (w, h * .22)], b, 1.4); c.text(brand, w / 2, h * .125, w * .8, h * .085, "oswald", W_ if lum(b) < 150 else mix(a, K_, .5))
        title(c, name, w / 2, h * .37, w * .86, h * .25, fnt, ink, a, b, 1.6)
        pic(c, pk, w / 2, h * .7, w * .32, a, b)
        c.rect(0, h * .9, w, h * .965, b); c.text(sub, w / 2, h * .933, w * .6, h * .042, "archivo-black", W_ if lum(b) < 150 else mix(a, K_, .5))
        c.soft(lambda t: [t.line([(c.r.random() * w, 0), (c.r.random() * w, h * c.r.random())], W_, 2) for _ in range(5)], 5, .25, "mix", K_ if lt else W_)
    elif kind == "bread":
        clear = pk == "dots"
        c.grad((226, 172, 104) if clear else (170, 104, 50), (186, 120, 60) if clear else (128, 72, 32))
        if clear: pic(c, "dots", w * .5, h * .5, h * .3, a, b)
        c.rect(w * .2, h * .16, w * .8, h * .84, b if clear else mix(b, W_, .1), h * .3); c.rect(w * .22, h * .21, w * .78, h * .79, a if clear else mix(a, K_, .35), h * .26)
        c.text(brand, w / 2, h * .33, w * .34, h * .15, "oswald", b); c.text(name, w / 2, h * .58, w * .48, h * .28, fnt, ink, None, 1)
        c.soft(lambda t: [t.line([(w * .05, h * .16), (w * .95, h * .1)], W_, h * .05)], 3, .5, "add")
    elif kind in ("bar",):
        c.grad(mix(a, W_, .2), mix(a, K_, .25)); c.poly([(w * .62, 0), (w * .8, 0), (w * .68, h), (w * .5, h)], b); c.poly([(w * .83, 0), (w * .87, 0), (w * .75, h), (w * .71, h)], b)
        c.text(brand, w * .36, h * .42, w * .5, h * .62, fnt, ink, mix(a, K_, .7), 1.6, 1.6, rot=3); c.text(name, w * .36, h * .86, w * .44, h * .16, "archivo-black", W_)
        pic(c, pk, w * .84, h * .5, h * .34, a, b if lum(b) > 90 else W_)
    elif kind == "slab":
        c.grad(mix(a, W_, .12), mix(a, K_, .2)); c.rect(3, 3, w - 3, h - 3, a, 2, b, 1.2); c.rect(w * .7, 0, w * .96, h, mix(b, a, .2)); pic(c, pk, w * .83, h * .5, h * .24, a, b)
        c.text(brand, w * .35, h * .36, w * .56, h * .42, fnt, ink, mix(a, K_, .6), 1.2, 1.2); c.rect(w * .08, h * .62, w * .62, h * .82, b); c.text(name, w * .35, h * .72, w * .48, h * .12, "archivo-black", mix(a, K_, .3))
    elif kind in ("roll", "rolls4", "jug", "spray", "squeeze"):
        c.grad(mix(a, W_, .15), mix(a, K_, .1)); pic(c, pk, w / 2, h * .74, w * .26, a, b)
        c.poly([(0, 0), (w, 0), (w, h * .2), (0, h * .27)], b); c.text(brand, w / 2, h * .115, w * .84, h * .15, fnt if kind != "squeeze" else "oswald", W_ if lum(b) < 170 else mix(a, K_, .2), mix(b, K_, .5) if lum(b) < 170 else None, 1.2)
        title(c, name, w / 2, h * .42, w * .9, h * .28, "archivo-black" if kind != "squeeze" else fnt, ink, a, b, 1.0)
        c.rect(0, h * .9, w, h, b); c.text(sub, w / 2, h * .95, w * .8, h * .06, "archivo-black", W_ if lum(b) < 170 else mix(a, K_, .2))
    return c


def wrap(w, h, spec, seed):
    """a label that goes right round a can / bottle / jar: the front in the middle, facts and bar code at the sides"""
    kind, dims, brand, name, sub, a, b, ink, pk, fnt = spec
    c = C(w, h, a, seed)
    c.grad(mix(a, W_, .15), mix(a, K_, .15))
    fw, cx = w * .44, w / 2
    if kind in ("bottle", "soda"):
        c.poly([(cx - fw * .66, h * .92), (cx - fw * .4, h * .06), (cx + fw * .66, h * .06), (cx + fw * .4, h * .92)], mix(a, K_, .22) if lum(a) < 200 else mix(b, W_, .72))
        pic(c, pk, cx + fw * .42, h * .74, h * .16, a, b)
        c.text(brand, cx, h * .38, fw * .95, h * .5, fnt, ink, mix(a, K_, .6) if lum(ink) > 120 else W_, 1.6, 1.4, rot=5)
        c.text(name, cx - fw * .16, h * .74, fw * .62, h * .18, "archivo-black", ink if lum(a) > 170 else W_)
        if sub: c.text(sub, cx - fw * .1, h * .89, fw * .5, h * .09, "oswald", ink if lum(a) > 170 else W_)
        c.rect(0, 0, w, h * .04, b); c.rect(0, h * .96, w, h, b)
        for s in (.07, .93): pic(c, pk, w * s, h * .5, h * .2, a, b)
    else:
        lt = lum(a) > 170
        c.glow(cx, h * .72, fw * .55, mix(b, W_, .45), .75, 1.2, mode="mix")
        pic(c, pk, cx, h * .735, h * .2, a, b)
        c.rect(0, 0, w, h * .13, b); c.rect(0, h * .145, w, h * .16, b)
        c.text(brand, cx, h * .068, fw * .78, h * .085, "oswald", mix(a, K_, .55) if lum(b) > 130 else W_)
        title(c, name, cx, h * .35, fw * .98, h * .33, fnt, ink, a, b, 1.5)
        c.rect(0, h * .93, w, h, b); c.text(sub, cx, h * .965, fw * .7, h * .045, "archivo-black", mix(a, K_, .55) if lum(b) > 130 else W_)
        for s in (0.0, 1.0): pic(c, pk, w * s, h * .52, h * .16, a, b)
    nutrition(c, w * .775, h * .2, w * .13, h * .68)
    barcode(c, w * .1, h * .52, w * .13, h * .3, seed); c.text("HOLLIS COUNTY FOODS", w * .165, h * .42, w * .12, h * .06, "oswald", ink)
    return c


def side(w, h, spec, seed):
    kind, dims, brand, name, sub, a, b, ink, pk, fnt = spec
    c = C(w, h, a, seed); c.grad(mix(a, W_, .05), mix(a, K_, .3))
    if h > w * 1.4:
        nutrition(c, w * .1, h * .34, w * .8, h * .42); barcode(c, w * .14, h * .82, w * .72, h * .12, seed)
        t = C(h * .28, w * .8, mix(a, K_, .1)); t.text(brand, h * .14, w * .4, h * .26, w * .5, fnt, ink); c.sub(t, w * .1, h * .03, rot=90)
    else:
        c.rect(0, 0, w, h * .16, b); c.text(brand, w / 2, h * .38, w * .84, h * .3, fnt, ink); barcode(c, w * .2, h * .62, w * .6, h * .28, seed)
    return c


def top(w, h, spec, seed):
    kind, dims, brand, name, sub, a, b, ink, pk, fnt = spec
    c = C(w, h, a, seed); c.grad(mix(a, W_, .15), a); c.rect(0, h * .44, w, h * .56, mix(a, K_, .35)); c.rect(0, h * .47, w, h * .49, mix(a, W_, .4))
    c.text(name, w * .5, h * .25, w * .8, h * .26, fnt, ink); c.text(brand, w * .5, h * .76, w * .4, h * .22, "oswald", b)
    return c
