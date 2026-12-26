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
