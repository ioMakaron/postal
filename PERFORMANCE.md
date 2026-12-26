# Исходная производительность · 26.12.2026

Godot 4.8.stable.steam.6b1d9928d, macOS 26.7.3 (25G342), MacBook Air Apple M5, 16 ГБ. Исходный полигон, локальный дуэт, неподвижная камера и курьеры на стартовой позиции. 1920×1080, VSync отключена, 120 кадров прогрева, 5 секунд замера. Один прогон на каждый режим.

| Показатель | Compatibility (OpenGL 4.1 Metal, 90.5) | Forward+ (Metal 4.0, Apple9) |
|---|---:|---:|
| Средняя частота кадров | 249,9 | 311,6 |
| 95-й процентиль интервала кадров, мс | 6,67 | 11,96 |
| Draw calls в момент замера | 402 | 448 |
| Статическая память Godot, байт | 122202826 | 137956663 |
| Активные 3D-объекты в момент замера | 0 | 0 |

Команда для воспроизведения (заменить `$godot` путём к движку):

```sh
POSTAL_BENCH_SCREENSHOT=/tmp/postal-base.png "$godot" --rendering-method gl_compatibility --resolution 1920x1080 --disable-vsync --script res://benchmark.gd
POSTAL_BENCH_SCREENSHOT=/tmp/postal-forward.png "$godot" --rendering-method forward_plus --resolution 1920x1080 --disable-vsync --script res://benchmark.gd
```

Измерены интервалы процессных кадров и счётчики движка. Данных о загрузке CPU/GPU, VRAM, трафике сети и длительной игре пока нет. Эти результаты короткой статической сцены не характеризуют расширенный мир и не подтверждают целевые 60 FPS на Intel i3-1315U. Основной режим пока Compatibility. После создания первой локации повторить обе проверки на маршруте с грузом и транспортом, включая Windows Intel.
