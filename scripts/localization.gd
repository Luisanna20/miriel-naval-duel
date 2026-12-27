extends RefCounted

const SETTINGS_PATH := "user://game_settings.cfg"
const LOCALES := ["ru", "uk", "en"]

const STRINGS := {
	"ru": {
		"WINDOW_TITLE": "Miriel: Морская дуэль",
		"TITLE": "МОРСКАЯ ДУЭЛЬ",
		"LANGUAGE": "РУССКИЙ",
		"VIEW_TOP": "ВИД: СВЕРХУ",
		"VIEW_ANGLE": "ВИД: ПОД УГЛОМ",
		"SOUND": "ЗВУК",
		"REROLL": "↻  ПЕРЕСТАВИТЬ ФЛОТ",
		"RANDOM_FLEET": "↻  СЛУЧАЙНЫЙ ФЛОТ",
		"MANUAL_SETUP": "РУЧНАЯ РАССТАНОВКА",
		"ROTATE_HORIZONTAL": "↻  ГОРИЗОНТАЛЬНО",
		"ROTATE_VERTICAL": "↻  ВЕРТИКАЛЬНО",
		"START": "В БОЙ!",
		"NEW_BATTLE": "НОВЫЙ БОЙ",
		"NEW_BATTLE_CONFIRM": "ТОЧНО СБРОСИТЬ?",
		"AUDIO_TITLE": "ЗВУК И МУЗЫКА",
		"MUSIC": "МУЗЫКА",
		"EFFECTS": "ЭФФЕКТЫ",
		"AUDIO_HINT": "Треки сменяют друг друга и повторяются по кругу.",
		"DONE": "ГОТОВО",
		"PLAYER_BOARD": "ТВОЙ ФЛОТ",
		"ENEMY_BOARD": "ВОДЫ ПРОТИВНИКА",
		"FLEET_COUNT": "ФЛОТ: %d/10",
		"GRID_LETTERS": "ABCDEFGHIJ",
		"FLEET_READY": "Флот готов к выходу. Проверь строй перед боем.",
		"PREP_HELPER": "Кликни по любому кораблю, чтобы перенести его, или переставляй весь строй.",
		"REROLLED": "Новый строй готов. Ни один корабль не касается другого.",
		"MANUAL_PLACE": "Поставь корабль длиной %d. Размещено: %d/10.",
		"MANUAL_READY": "Флот расставлен. Можно перенести корабль или начать бой.",
		"MANUAL_INVALID": "Сюда поставить нельзя. Корабли не должны касаться.",
		"MANUAL_HELPER": "Левый клик — поставить или поднять корабль. Правый клик или R — повернуть.",
		"MANUAL_READY_HELPER": "Кликни по кораблю, чтобы перенести его, или начинай бой.",
		"PLAYER_TURN": "Твой ход, капитан. Выбери клетку на правой доске.",
		"BATTLE_HELPER": "Левая доска — твой флот. Правая — скрытые воды противника.",
		"PLAYER_FIRE": "Орудия заряжены... ОГОНЬ!",
		"ENEMY_FIRE": "Противник открыл огонь!",
		"VICTORY": "ПОБЕДА! Вражеский флот ушёл на дно!",
		"VICTORY_HELPER": "Адмирал противника официально требует вернуть ему море.",
		"DEFEAT": "Наш последний корабль затонул. Реванш?",
		"DEFEAT_HELPER": "ИИ победил честно: он видел только результаты своих выстрелов.",
		"BATTLE_STATS": "Ходов: %d  •  Точность: ты %d%%, ИИ %d%%  •  Лучшая серия: %d",
		"PLAYER_EXTRA": "Попадание даёт дополнительный выстрел. Выбирай следующую цель!",
		"AI_EXTRA": "ИИ попал и по классическим правилам стреляет ещё раз.",
		"TURN_HELPER": "Ход %d. Выбери цель на правой доске.",
		"PLAYER_SUNK": "Вражеский корабль длиной %d потоплен! Стреляй ещё!",
		"PLAYER_HIT": "Попадание! У тебя дополнительный выстрел.",
		"PLAYER_MISS": "Мимо. Теперь отвечает противник...",
		"AI_SUNK": "Наш корабль длиной %d потоплен. ИИ стреляет ещё.",
		"AI_HIT": "В нас попали! ИИ стреляет ещё.",
		"AI_MISS": "Противник промахнулся. Твой ход."
	},
	"uk": {
		"WINDOW_TITLE": "Miriel: Морська дуель",
		"TITLE": "МОРСЬКА ДУЕЛЬ",
		"LANGUAGE": "УКРАЇНСЬКА",
		"VIEW_TOP": "ВИГЛЯД: ЗГОРИ",
		"VIEW_ANGLE": "ВИГЛЯД: ПІД КУТОМ",
		"SOUND": "ЗВУК",
		"REROLL": "↻  ПЕРЕСТАВИТИ ФЛОТ",
		"RANDOM_FLEET": "↻  ВИПАДКОВИЙ ФЛОТ",
		"MANUAL_SETUP": "РУЧНЕ РОЗТАШУВАННЯ",
		"ROTATE_HORIZONTAL": "↻  ГОРИЗОНТАЛЬНО",
		"ROTATE_VERTICAL": "↻  ВЕРТИКАЛЬНО",
		"START": "У БІЙ!",
		"NEW_BATTLE": "НОВИЙ БІЙ",
		"NEW_BATTLE_CONFIRM": "ТОЧНО СКИНУТИ?",
		"AUDIO_TITLE": "ЗВУК І МУЗИКА",
		"MUSIC": "МУЗИКА",
		"EFFECTS": "ЕФЕКТИ",
		"AUDIO_HINT": "Треки змінюють один одного й повторюються по колу.",
		"DONE": "ГОТОВО",
		"PLAYER_BOARD": "ТВІЙ ФЛОТ",
		"ENEMY_BOARD": "ВОДИ ПРОТИВНИКА",
		"FLEET_COUNT": "ФЛОТ: %d/10",
		"GRID_LETTERS": "ABCDEFGHIJ",
		"FLEET_READY": "Флот готовий до виходу. Перевір стрій перед боєм.",
		"PREP_HELPER": "Клікни по будь-якому кораблю, щоб перенести його, або переставляй увесь стрій.",
		"REROLLED": "Новий стрій готовий. Жоден корабель не торкається іншого.",
		"MANUAL_PLACE": "Розмісти корабель завдовжки %d. Розміщено: %d/10.",
		"MANUAL_READY": "Флот розташовано. Можна перенести корабель або почати бій.",
		"MANUAL_INVALID": "Сюди поставити не можна. Кораблі не мають торкатися.",
		"MANUAL_HELPER": "Лівий клік — поставити або підняти корабель. Правий клік чи R — повернути.",
		"MANUAL_READY_HELPER": "Клікни по кораблю, щоб перенести його, або починай бій.",
		"PLAYER_TURN": "Твій хід, капітане. Обери клітинку на правій дошці.",
		"BATTLE_HELPER": "Ліва дошка — твій флот. Права — приховані води противника.",
		"PLAYER_FIRE": "Гармати заряджено... ВОГОНЬ!",
		"ENEMY_FIRE": "Противник відкрив вогонь!",
		"VICTORY": "ПЕРЕМОГА! Ворожий флот пішов на дно!",
		"VICTORY_HELPER": "Адмірал противника офіційно вимагає повернути йому море.",
		"DEFEAT": "Наш останній корабель затонув. Реванш?",
		"DEFEAT_HELPER": "ШІ переміг чесно: він бачив лише результати своїх пострілів.",
		"BATTLE_STATS": "Ходів: %d  •  Влучність: ти %d%%, ШІ %d%%  •  Найкраща серія: %d",
		"PLAYER_EXTRA": "Влучання дає додатковий постріл. Обирай наступну ціль!",
		"AI_EXTRA": "ШІ влучив і за класичними правилами стріляє ще раз.",
		"TURN_HELPER": "Хід %d. Обери ціль на правій дошці.",
		"PLAYER_SUNK": "Ворожий корабель завдовжки %d клітинок потоплено! Стріляй ще!",
		"PLAYER_HIT": "Влучання! У тебе додатковий постріл.",
		"PLAYER_MISS": "Повз. Тепер відповідає противник...",
		"AI_SUNK": "Наш корабель завдовжки %d клітинок потоплено. ШІ стріляє ще.",
		"AI_HIT": "У нас влучили! ШІ стріляє ще.",
		"AI_MISS": "Противник схибив. Твій хід."
	},
	"en": {
		"WINDOW_TITLE": "Miriel: Naval Duel",
		"TITLE": "NAVAL DUEL",
		"LANGUAGE": "ENGLISH",
		"VIEW_TOP": "VIEW: TOP",
		"VIEW_ANGLE": "VIEW: ANGLED",
		"SOUND": "SOUND",
		"REROLL": "↻  REROLL FLEET",
		"RANDOM_FLEET": "↻  RANDOM FLEET",
		"MANUAL_SETUP": "MANUAL PLACEMENT",
		"ROTATE_HORIZONTAL": "↻  HORIZONTAL",
		"ROTATE_VERTICAL": "↻  VERTICAL",
		"START": "BATTLE!",
		"NEW_BATTLE": "NEW BATTLE",
		"NEW_BATTLE_CONFIRM": "ABANDON BATTLE?",
		"AUDIO_TITLE": "SOUND & MUSIC",
		"MUSIC": "MUSIC",
		"EFFECTS": "EFFECTS",
		"AUDIO_HINT": "Tracks alternate and repeat continuously.",
		"DONE": "DONE",
		"PLAYER_BOARD": "YOUR FLEET",
		"ENEMY_BOARD": "ENEMY WATERS",
		"FLEET_COUNT": "FLEET: %d/10",
		"GRID_LETTERS": "ABCDEFGHIJ",
		"FLEET_READY": "Fleet ready. Check the formation before battle.",
		"PREP_HELPER": "Click any ship to move it, or reroll the formation before battle.",
		"REROLLED": "New formation ready. Ships do not touch.",
		"MANUAL_PLACE": "Place the length-%d ship. Placed: %d/10.",
		"MANUAL_READY": "Fleet placed. Move a ship or start the battle.",
		"MANUAL_INVALID": "That placement is invalid. Ships must not touch.",
		"MANUAL_HELPER": "Left click places or picks up a ship. Right click or R rotates it.",
		"MANUAL_READY_HELPER": "Click a ship to move it, or start the battle.",
		"PLAYER_TURN": "Your turn, Captain. Choose a cell on the right board.",
		"BATTLE_HELPER": "The left board is your fleet. The right board hides the enemy waters.",
		"PLAYER_FIRE": "Guns loaded... FIRE!",
		"ENEMY_FIRE": "The enemy has opened fire!",
		"VICTORY": "VICTORY! The enemy fleet has gone down!",
		"VICTORY_HELPER": "The enemy admiral formally requests the return of his sea.",
		"DEFEAT": "Our last ship has sunk. Rematch?",
		"DEFEAT_HELPER": "The AI won fairly. It saw only the results of its own shots.",
		"BATTLE_STATS": "Turns: %d  •  Accuracy: you %d%%, AI %d%%  •  Best streak: %d",
		"PLAYER_EXTRA": "A hit grants another shot. Choose your next target!",
		"AI_EXTRA": "The AI hit and fires again under the classic rules.",
		"TURN_HELPER": "Turn %d. Choose a target on the right board.",
		"PLAYER_SUNK": "Enemy ship of length %d sunk! Fire again!",
		"PLAYER_HIT": "Hit! You get another shot.",
		"PLAYER_MISS": "Miss. The enemy returns fire...",
		"AI_SUNK": "Our ship of length %d sank. The AI fires again.",
		"AI_HIT": "We've been hit! The AI fires again.",
		"AI_MISS": "The enemy missed. Your turn."
	}
}

var locale := "ru"


# On the first launch the game follows the system language, or English if there is no translation.
static func default_locale(system_language := OS.get_locale_language()) -> String:
	return system_language if system_language in LOCALES else "en"


func setup() -> void:
	locale = default_locale()
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		var saved := str(config.get_value("interface", "language", locale))
		if saved in LOCALES:
			locale = saved


func cycle() -> void:
	locale = LOCALES[(LOCALES.find(locale) + 1) % LOCALES.size()]
	save()


func save() -> void:
	var config := ConfigFile.new()
	config.set_value("interface", "language", locale)
	config.save(SETTINGS_PATH)


func text(key: String, values: Array = []) -> String:
	var translated: String = STRINGS[locale].get(key, STRINGS["ru"].get(key, key))
	return translated if values.is_empty() else translated % values
