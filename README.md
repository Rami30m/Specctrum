# SPECTRUM — ОПИСАНИЕ АССЕТОВ

Перечень составлен по текущей папке Godot-проекта. Пути указаны
от корня проекта. Покадровые анимации перечислены сериями:
BaseColor содержит цветные кадры, Normal — карты нормалей для
реакции спрайта на освещение. Служебные файлы .import, .uid
и кэш Godot в перечень не входят.

## 1. Персонаж игрока

Зелёный персонаж с флюгером. Игровой спрайт собран в
Scenes/Player/player.tscn, а набор кадров — в
Scenes/Player/player_animations.tres.

- Assets/Idle/ — поза ожидания, 23 кадра и 23 карты нормалей.
- Assets/Run/ — бег, 24 кадра и 24 карты нормалей.
- Assets/Jump/ — прыжок, 12 кадров и 12 карт нормалей.
- Assets/Levitate/ — левитация, 12 кадров и 12 карт нормалей.
- Assets/Swinging/ — взмах флюгером, 12 кадров и 12 карт нормалей.
- Assets/GetHit/BaseColor/ и Assets/GetHit/Normal/ — получение
  удара, 12 кадров и 12 карт нормалей.
- Assets/GetHit/Swinging/ — дополнительная серия кадров в папке
  получения удара, 12 цветных кадров и 12 карт нормалей.
  В текущем player_animations.tres эта серия отсутствует.
- Assets/IdleMainMenu/ — отдельная поза для меню, 23 цветных кадра
  и 23 карты нормалей. Анимация портрета в меню использует цветные
  кадры. Карты нормалей этой серии лежат рядом как исходные файлы.

## 2. Противники

- Стрекоза — летающий противник. В Assets/Bug/Idle/ 31 кадр
  полёта в ожидании, в Assets/Bug/Attack/ 12 кадров атаки.
  Обе серии включают цветные кадры и карты нормалей.
  Сцена и анимации — Scenes/Enemies/dragonfly.tscn
  и Scenes/Enemies/dragonfly_animations.tres.
- Каменный голем — наземный противник. В Assets/golem/ лежат
  четыре анимации по 25 кадров: idle (ожидание), walk (ходьба),
  attack (атака) и dead (гибель).
  Сцена и анимации — Scenes/Enemies/golem.tscn
  и Scenes/Enemies/golem_animations.tres.

## 3. Окружение, фоны и тайлсеты

- Scenes/Campaign/cave_backdrop.tscn и cave_backdrop.gdshader —
  процедурный пещерный задник из тестовой кампании. Используется
  в Scenes/Levels/Level2.tscn.
- Assets/background-1/background-0.png — дальний слой пещеры.
  background-1.png и background-2.png — два слоя с силуэтами
  парящих островов. Слои собраны в Scenes/Levels/IslandSky.tscn.
  Эта сцена подключена к Level2.tscn и скрыта в текущей версии
  уровня. Шейдер island_sky.gdshader добавляет оттенок дымки.
- Assets/MGE_Groundtileset_standard.png — атлас грунта и камня.
  Assets/MGE_GroundNormaltileset_standard.png — его карта нормалей.
- Assets/MGE_Brickstileset_standard.png — атлас кирпичной кладки.
  Assets/MGE_BricksNormaltileset_standard.png — его карта нормалей.
  Оба атласа собраны в Assets/dual/tileset/island_placeholder.tres
  и подключены через Scenes/Levels/IslandTerrain.tscn на втором
  уровне. Сцена включает игровой рельеф и отдельный слой кладки.
- `Assets/StoneBrick.tres` — ресурс CanvasTexture на основе
  атласа MGE_Brickstileset_standard.png. Подключён к тайлсету
  с ячейками 64 × 64 в Scenes/Levels/Level1.tscn.
- Assets/dual/tileset_standard.png и Assets/dual/tileset/square.tres —
  стандартный квадратный тайлсет TileMapDual, подключённый
  в сценах первого уровня и в тестах тайлов.
- Assets/Tiles/free-swamp-game-tileset-pixel-art/1 Tiles/Tileset.png —
  пиксельный болотный тайлсет. На него ссылаются Level1.tscn,
  Level1Doors.tscn и TileSceneTest.tscn.
- Assets/Placeholder/9df12dc0-3463-4690-a190-6bf4645e91ec.jpg —
  изображение парящего островка с травой. Файл
  b38d1855-f8dc-47ad-a987-a911fa0cc45f.jpg в той же папке
  используется как его карта нормалей. Оба файла подключены
  к CanvasTexture в Level1.tscn и Level1Doors.tscn.
- Assets/Placeholder/f7d6e1b8-374a-4714-aa55-d8d9aefc272f.png —
  изображение персонажа в Т-позе, сохранённое как заготовка.
- Scenes/Campaign/stone_platform.tscn — каменная платформа
  тестовой кампании. В Scenes/Campaign/tutorial.tscn и cavern.tscn
  также есть нарисованные в сценах арки, стены и отражающие
  элементы для головоломок с рикошетом.

## 4. Декоративные спрайты

В Assets/Envirement_Elements/ лежат 10 цветных спрайтов
и 9 карт нормалей. В проверенных сценах и скриптах ссылок
на эти файлы нет.

- El1_01.png–El6_06.png — шесть вариантов башен и шпилей
  на каменных основаниях. У каждого есть файл *_Normal.png.
- El7_07.png и El7_07_Normal.png — фрагмент каменной стены.
- Statue_01.png и Statue_01_Normal.png — статуя в доспехах
  с копьём.
- Eqq.png и EqqNormal.png — зелёное яйцо и его карта нормалей.
- Portal.png — овальный золотистый спрайт портала. Игровой
  телепорт имеет собственную сцену Scenes/World/teleporter.tscn.
- `Assets/incubatures/` — два спрайта инкубатора.
  `incubature.png` — целый, `incubature-cracked.png` — треснувший.
  Треснувшие инкубаторы расставлены на обоих уровнях. Целые
  стоят в точках появления врагов на арене первого уровня.
- `Assets/plants/` — четыре спрайта травы. `grass1.png` и
  `grass2.png` — низкие варианты, `tallgrass1.png` и
  `tallgrass2.png` — высокие. Все четыре используются
  для оформления обоих уровней.

## 5. Объекты мира, эффекты и освещение

- Scenes/World/wind_vane.tscn — флюгер с визуализацией потока
  воздуха. Scenes/World/physics_box.tscn — физический ящик.
- `Scenes/Particles/surgebase.tscn` — частицы у основания
  флюгера. `Scenes/Particles/wind.tscn` — частицы воздушного
  потока вдоль его рабочей зоны.
- `Scenes/Particles/windPower.tscn` — основа эффекта ветра
  для способностей. Игровая сцена
  `Scenes/Weapon/ability_wind_power.tscn` используется для
  порывов ветра и следует за физическим объектом при его
  перетаскивании.
- `Scenes/Particles/hair (2).tscn` — эмиттер CloudHair,
  подключённый к сцене игрока. `Scenes/Particles/windchaotic.tscn`
  — отдельный вариант частиц с хаотичным движением.
- Scenes/World/button.tscn и door.tscn — кнопка и дверь для
  головоломок. Scenes/World/teleporter.tscn и checkpoint.tscn —
  телепорт и контрольная точка.
- Scenes/World/ability_pickup.tscn и health_pack.tscn — предметы
  для получения способности и восстановления здоровья.
  health_pack.tscn используется в тестовой сцене голема.
- Scenes/World/enemy_spawner.tscn — размещаемый в сцене
  генератор противников. Scenes/Campaign/death_zone.tscn —
  граница опасной зоны, в том числе бездны второго уровня.
- Scenes/Weapon/pebble.tscn — снаряд-камешек.
  Assets/Imcts/fe0001.png–fe0006.png — шесть кадров эффекта
  попадания, собранных в Scenes/Weapon/impact_effect.tscn.
- Scenes/Weapon/magic_light.tscn — магический свет персонажа.
  Assets/Resources/BasicLightGradient.tres — градиентная
  текстура свечения для него, факелов кампании и света уровня.
- Scenes/World/Lights.tscn — источник света с частицами огня,
  используемый на обоих уровнях. Текстура частиц —
  Assets/Resources/Fire.tres. Scenes/Campaign/torch.tscn —
  отдельная сцена факела из тестовой кампании.
- Assets/Resources/Cloud.tres — градиентная текстура частиц
  для сцен в Scenes/Particles/ и TileSceneTest.tscn.
- Assets/Shader/GodRays.gdshader — шейдер световых лучей.
  Assets/Shader/island_placeholder.gdshader и
  Assets/Resources/IslandPlaceholderMaterial.tres — шейдер
  и материал тестового камня островов. Эти файлы сохранены
  в проекте как отдельные ресурсы.

## 6. Интерфейс и оформление

- Scenes/UI/health_ui.tscn — индикатор здоровья игрока.
- Scenes/UI/skill_cooldowns.tscn — индикаторы перезарядки умений.
- Scenes/UI/weapon_hints.tscn — подсказки управления оружием.
  Часть иконок рисуется кодом Scripts/UI/weapon_hint_icon.gd.
- Scenes/UI/rune_inscription.tscn — руническая табличка для
  обучения. В Level1.tscn такие таблички объясняют перемещение,
  бросок камешка, рикошет и прохождение арены.
- Scenes/Campaign/menu.tscn — стартовое меню с анимацией
  персонажа и фоном, собранным из геометрии и градиента в сцене.
  Новая игра из меню открывает Level1.tscn.
- Assets/icon.svg — значок проекта Godot.

## 7. Музыка и звуки

- Assets/BackgroundSound/GameJamDungeon.mp3 — фоновая музыка
  подземелья. Воспроизводится через Scripts/Audio/background_music.gd.
- Assets/main-sounds/ — звуки персонажа, подключённые в
  Scripts/Player/player_sounds.gd. main-attack1.wav и
  main-attack2.wav — два звука атаки, main-gethurt.wav —
  получение урона, main-idle.wav — звук ожидания,
  main-sneer.wav — дополнительная реплика персонажа.
- Assets/dragonfly-sound/ — ragonfly-flying.wav (звук полёта)
  и ragonfly.wav (дополнительный звук стрекозы).
- Assets/golem-sound/ — golem-preattack.wav (подготовка к атаке),
  golem-attack.wav (атака), golem-hurt.wav (получение урона)
  и golem-step1.wav, golem-step2.wav (два звука шагов).
  Звуковые файлы стрекозы и голема есть в проекте. Прямых
  ссылок на них в проверенных сценах и скриптах не найдено.

## 8. Демонстрационные и редакторские ресурсы

- Assets/dual/ — файлы примеров TileMapDual. Помимо игрового
  квадратного атласа здесь лежат атласы травы, песка, Jess и
  изометрии, горизонтальные и вертикальные кирпичные атласы,
  плоские и высокие шестиугольные атласы, схемы Hex Full Tiles,
  SVG-курсор и ресурсы .tres для этих наборов. Папка shader/
  содержит демонстрационные текстуры, карту нормалей, шейдер,
  материал и атлас. TileSceneTest.tscn ссылается на материал.
- addons/TileMapDual/ — подключённый плагин TileMapDual v5.0.3
  с редакторскими значками cursor_dual.svg и tile_map_dual.svg
  и материалом предпросмотра. Автор — Pablo Gila-Herranz
  (@GilaPixel), лицензия MIT указана в копии плагина.
  https://github.com/pablogila/TileMapDual
- TileMapDual-main/, Assets/TileMapDual-main/ и
  Scenes/Player/TileMapDual-main/ — копии исходного пакета
  TileMapDual. В них лежат примеры атласов и материалов,
  редакторские значки, иллюстрации, GIF и видео к документации.
- Scenes/Tests/ хранит сцены для проверки стрекозы, голема,
  взаимодействий с объектами, тайлов и воздушного потока.
  Scenes/Levels/main.tscn — ранняя сцена с персонажем,
  стрекозой и процедурной текстурой.

## 9. Сторонние ассеты, использованные при создании графики

Эти 3D-модели использовались при подготовке части ассетов
Spectrum. В самой игре исходные модели отсутствуют.

1. Hair Pack (part 1) — набор 3D-причёсок от rendysix.
   https://sketchfab.com/3d-models/hair-pack-part-1-41f1709e39e24a3fafdbcd2c2aac72a1

2. Pomni T-Pose (Clown Girl, String Bikini) — модель персонажа
   Помни в Т-позе.
   https://sketchfab.com/3d-models/pomni-t-pose-clown-girl-string-bikini-89023484a2b74d30bcd4a2ad22a25acb

3. Lemon Leaf — 3D-модель листа лимона.
   https://sketchfab.com/3d-models/lemon-leaf-0ecdce2705c649638c7d4d791899e1bd

4. Wood Stick 03 — фотограмметрическая модель деревянной
   палки от 3dhdscan.
   https://sketchfab.com/3d-models/wood-stick-03-1c3f0b7635e342f2bf3789a6bae48b1d

5. FREE Fantasy Gothic-Baroque Cathedral Complex — модель
   фэнтезийного соборного комплекса от Hamanzz.
   https://sketchfab.com/3d-models/free-fantasy-gothic-baroque-cathedral-complex-4a4e1101f4f74dbda6e0b5f2812c3e0b

6. Spider Monster — 3D-модель паукообразного монстра.
   https://sketchfab.com/3d-models/spider-monster-2003047556bf4d8aaeedfd94bfacb286

7. Athena Statue — 3D-модель статуи Афины.
   https://sketchfab.com/3d-models/athena-statue-4544954f00d04054a2399e474a5441cf
