# Лиса — пробная пиксельная роспись

Слева в compare.png исходная игровая лиса, справа вариант с отдельным лицевым атласом. На игровом материале ink_trial выключен. Для сравнения в Godot 4.8 запустить из корня проекта с параметрами --resolution 960x540 --script res://source/motion/review_fox_ink.gd.

- Референс формы цвета и организации атласа — [Chill the Wolf, DaBigChill](https://lospec.com/gallery/dabigchill/chill-the-wolf-low-poly-pixel-model). Оригинальные текстуры нарисованы для лисы.
- Рисунок формы, ступеней и цветов проверен по [Pixel Art Fundamentals](https://github.com/ProkStudio/skills/blob/main/skills/game/2d/pixel-art-fundamentals/SKILL.md) и [Pixel Art Professional](https://github.com/willibrandon/pixel-plugin/blob/main/skills/pixel-art-professional/SKILL.md).
- Пересборка в Blender через -b --python-exit-code 1 -P source/motion/fox_ink.py. Ресурсы находятся в characters/textures. Мордочка и четыре артикуляции в fox_muzzle.png, веко и зрачок в fox_eyes.png, уши, хвост и куртка в fox_ink.png.
- Оба курьера используют исходный скелет. Глазные контроллеры остаются независимыми. На тестовой лисе рот переключается между четырьмя рисунками.
