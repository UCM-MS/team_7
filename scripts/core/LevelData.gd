extends RefCounted
class_name LevelData

# Ten short missions. Each task is a deterministic number-line movement.
# `tasks` holds [start, delta] pairs; the destination is start + delta.
# `art` is the suffix of the planet sprite and background files:
#   assets/sprites/planets/planet_<art>.png
#   assets/backgrounds/bg_level_<art>.png
const TASKS_PER_LEVEL := 5
const MIN_VALUE := -10.0
const MAX_VALUE := 10.0
const LEVELS := [
	{"name":"Planéta PLUS", "art":"01_plus", "topic":"Kladné čísla", "story":"RX-7 opravuje solárne panely. Každý správny krok ho posunie doprava.", "objective":"Precvič si pohyb doprava po kladných číslach.", "tasks":[[0,2],[1,3],[2,4],[3,2],[4,3]]},
	{"name":"Planéta MÍNUS", "art":"02_minus", "topic":"Záporné čísla", "story":"Na ľadovej planéte sa robot musí pohybovať doľava k zamrznutému vysielaču.", "objective":"Precvič si odčítanie a pohyb doľava.", "tasks":[[5,-2],[3,-4],[1,-3],[0,-2],[-2,-3]]},
	{"name":"Planéta NULA", "art":"03_nula", "topic":"Prechod cez nulu", "story":"Most cez nulový kráter sa aktivuje iba vtedy, keď správne prejdeš cez nulu.", "objective":"Prechádzaj medzi zápornými a kladnými číslami.", "tasks":[[-3,5],[2,-4],[-2,4],[3,-6],[-4,7]]},
	{"name":"Planéta ZRKADLO", "art":"04_zrkadlo", "topic":"Absolútna hodnota", "story":"Zrkadlový kryštál ukazuje vzdialenosť čísla od nuly.", "objective":"Nájdi absolútnu hodnotu a prejdi na jej pozíciu.", "tasks":[[-5,10],[-3,6],[4,-0],[-7,14],[2,-4]], "absolute":true},
	{"name":"Planéta ROVNICE", "art":"05_rovnice", "topic":"Sčítanie a odčítanie", "story":"Energetické články sa nabijú po vyriešení zmiešaných príkladov.", "objective":"Vyrieš sčítanie a odčítanie celých čísel.", "tasks":[[-2,5],[4,-7],[-5,3],[1,-6],[-3,8]]},
	{"name":"Planéta POROVNANIE", "art":"06_porovnanie", "topic":"Porovnávanie čísel", "story":"Navigačný systém potrebuje správne určiť cieľ na číselnej osi.", "objective":"Vypočítaj výsledok a skontroluj jeho polohu na osi.", "tasks":[[6,-3],[-6,4],[2,-5],[-4,6],[5,-8]]},
	{"name":"Planéta DESATINNÁ", "art":"07_desatinna", "topic":"Desatinné čísla", "story":"RX-7 kalibruje presné meracie zariadenie. Tentoraz pracuje s polovicami jednotiek.", "objective":"Rozpoznaj znamienko a veľkosť zmeny; výsledok sa zaokrúhli na polovicu.", "tasks":[[-2,1],[1,-2],[-3,2],[2,1],[-1,-2]], "scale":0.5},
	{"name":"Planéta DVOJKROK", "art":"08_dvojkrok", "topic":"Výrazy s viacerými krokmi", "story":"Dve brány strážia cestu ku kryštálu. Vyrieš oba pohyby v správnom poradí.", "objective":"Spoj dva kroky do jedného výsledku.", "tasks":[[1,4],[-2,5],[4,-6],[-5,7],[3,-5]], "two_step":true},
	{"name":"Planéta PREKÁŽKY", "art":"09_prekazky", "topic":"Zmiešané opakovanie", "story":"Meteority blokujú trasu. Každá správna odpoveď bezpečne navedie robota ďalej.", "objective":"Zopakuj kladné, záporné čísla aj prechod cez nulu.", "tasks":[[-6,4],[5,-9],[-3,8],[7,-5],[-2,-6]], "hazards":true},
	{"name":"BOSS: Pevnosť", "art":"10_boss", "topic":"Záverečná matematická výzva", "story":"Boss stráži centrálny kryštál. Použi všetko, čo si sa naučil na predchádzajúcich planétach.", "objective":"Dokonči päť náročnejších výpočtov a obnov energiu základne.", "tasks":[[-7,9],[6,-10],[-4,8],[8,-12],[-6,11]], "boss":true}
]

static func count() -> int:
	return LEVELS.size()

static func get_level(index: int) -> Dictionary:
	return LEVELS[clampi(index, 0, LEVELS.size() - 1)]

static func get_task(level_index: int, task_index: int) -> Dictionary:
	var level: Dictionary = get_level(level_index)
	var pair: Array = level.tasks[task_index % level.tasks.size()]
	var start_value: float = float(pair[0])
	var delta_value: float = float(pair[1])
	if level.has("scale"):
		start_value *= float(level.scale)
		# Alternate half-step values while retaining a readable number line.
		delta_value *= float(level.scale)
	var answer: float = start_value + delta_value
	var expression := format_number(start_value) + (" + " if delta_value >= 0 else " − ") + format_number(absf(delta_value))
	if level.get("absolute", false):
		var original: float = start_value
		answer = absf(original)
		delta_value = answer - original
		expression = "|" + format_number(original) + "|"
	elif level.get("two_step", false):
		var second: float = -2.0 if task_index % 2 == 0 else 3.0
		answer += second
		expression += (" + " if second >= 0 else " − ") + format_number(absf(second))
		# Keep the single displayed movement equal to the combined route.
		delta_value = answer - start_value
	return {"start":start_value, "delta":delta_value, "answer":answer, "expression":expression, "display_start":format_number(start_value), "display_answer":format_number(answer)}

# Four unique answer options. `rotation` moves the correct answer to a
# different slot per task while keeping the order deterministic.
static func get_choices(answer: float, rotation: int) -> Array[float]:
	var values: Array[float] = [answer, answer + 1.0, answer - 1.0, -answer]
	if is_equal_approx(answer, 0.0): values = [0.0, 1.0, -1.0, 2.0]
	var unique: Array[float] = []
	for v in values:
		if not unique.has(v): unique.append(v)
	var offset := 2
	while unique.size() < 4:
		var candidate := answer + float(offset)
		if not unique.has(candidate): unique.append(candidate)
		offset += 1
	var shift := posmod(rotation, 4)
	var ordered: Array[float] = []
	for i in range(4): ordered.append(unique[(i + shift) % 4])
	return ordered

static func format_number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(int(roundf(value)))
	return str(snappedf(value, 0.5)).replace(".", ",")
