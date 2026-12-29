# Пиксельные материалы персонажей

## Референсы для сравнения

- [Chill the Wolf, DaBigChill](https://lospec.com/gallery/dabigchill/chill-the-wolf-low-poly-pixel-model) — пиксельная текстура на модели зверя.
- [Lowres Fox Character, skeddles](https://lospec.com/gallery/skeddles/lowres-fox-character) — читаемость лисьего силуэта и мордочки в маленьком кадре. Размер рендера не указывает размер развёртки.
- [Low Poly 3D Pixel Girl, BITGEM](https://3docean.net/item/low-poly-3d-pixel-girl/4370040) — сочетание пиксельной текстуры и плоского освещения.
- [How to Make Low-Poly Models with Pixel Texture](https://www.youtube.com/watch?v=GukhptdHlPk) — работа с текстурой в Blockbench.

## Реализация

Собственная маска coat_pixels.png 32×32. Каналы R, G и B задают рисунок шерсти, ткани и кожи. Маска stitch_pixels.png 16×16 задаёт штрихи на щеках и ромбы на шарфе. Атласы анимированных глаз и рта остаются в исходном разрешении. У Зины нулевой MouthOpen закрывает рот в игровой сцене, исходный GLB содержит старый рисунок. Модели и скелеты не изменены.

Пересборка масок в Blender через source/motion/build_character_pixels.py. Снимки Godot без фильтра через --script res://source/motion/review_pixels.gd. Сравнить rest.png, speech.png, return.png, couriers.png и cast.png.
