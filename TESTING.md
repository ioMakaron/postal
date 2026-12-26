# Проверки

В каталоге проекта замените godot на путь к консольной версии Godot 4.8.

- godot --headless --import
- godot --headless --quit-after 1500 -- solo
- godot --headless --quit-after 1500 -- lab
- godot --headless --main-pack source/Postal.pck --quit-after 1500 -- lab
- python verify.py godot.exe запускает три отдельных процесса с ролями host, client и solo. Ошибка любой роли даёт ненулевой код. Успех lab требует строки TEST lab true и отсутствия ошибок сценария. Используется временное сохранение Windows.
- godot --rendering-method gl_compatibility -- portrait и вариант -- field создают снимки в TEMP.

Проверить вручную на 16:9 и 16:10 переключение экранов, физику поворотов, брод, загрузку коляски, утопление, повреждение хрупкого груза, восстановление резервной копии и стабильность на длительной смене. Сравнить скорость движения и физику при разных частотах кадров.

## Регрессия резервного сохранения и графическая база

- `godot --headless --script res://test_archive.gd` проверяет сохранение, замену, повреждение основного файла и повторную запись после восстановления. Использует отдельный файл с PID, затем удаляет его.
- `godot --rendering-method gl_compatibility --resolution 1920x1080 --disable-vsync --script res://benchmark.gd` измеряет статическую стартовую сцену. `POSTAL_BENCH_SCREENSHOT` позволяет указать абсолютный путь PNG. Методика и результаты в PERFORMANCE.md.


## Проверки графического маршрута

- `godot --headless --script res://test_environment.gd` проверяет физические высоты асфальта, моста, брода и нового рельефа.
- `test_interface.gd` дополнительно проверяет пресет, масштаб рендера, FOV, сохранение настроек и вход/выход из фоторежима.
- `godot --rendering-method gl_compatibility --resolution 1280x720 --script res://environment/test_photo.gd` проверяет реальную запись PNG, удаляя временный файл после проверки.
- `POSTAL_REVIEW_DIR=/tmp POSTAL_GRAPHICS_QUALITY=2 godot --rendering-method gl_compatibility --resolution 1920x1080 --script res://environment/review.gd` — фиксированные камеры почты, реки, адреса и модели персонажей. Повторить с Forward+.
- `POSTAL_GRAPHICS_QUALITY=0 godot --rendering-method gl_compatibility --resolution 1920x1080 --disable-vsync --script res://benchmark.gd` — замер выбранного пресета 0–3. Методика в PERFORMANCE.md.


## Графическая детализация

- `test_environment.gd` проверяет также высоту естественного учебного склона и реальный проход `Courier` по наружным ступеням внутрь почты.
- `test_interface.gd` проверяет принятие второго заказа внутри помещения через обычное действие.
- `POSTAL_REVIEW_PREFIX=postal-stage1-pbr POSTAL_REVIEW_DIR=/tmp POSTAL_GRAPHICS_QUALITY=2 godot --rendering-method forward_plus --resolution 1920x1080 --script res://environment/review.gd` также сохраняет крупные виды материалов, интерьера и постановочный кадр героев из игрового viewport.
- `POSTAL_BENCH_TRAVEL=1 POSTAL_GRAPHICS_QUALITY=1 godot --rendering-method gl_compatibility --resolution 1920x1080 --disable-vsync --script res://benchmark.gd` измеряет 12 секунд реального передвижения курьера по мосту и до адреса с обычной игровой камерой. Вывод содержит положение и число достигнутых точек.
