# Реестр ассетов POSTAL

## Исходные и оригинальные ассеты

| Ресурс | Происхождение | Условия |
|---|---|---|
| `environment/rural_mesh.gd`, `rural_environment.gd`, `forest_mesh.gd` | Оригинальная процедурная геометрия POSTAL | Создана в рамках проекта |
| `environment/*.gdshader`, `courier_face.gdshader` | Оригинальные шейдеры проекта | Созданы в рамках проекта |
| `docs/Postal_Astra_Art03/art/post.png`, `07_ford.png`, `05_interior.png`, `10_fox.png` | Существующие рисунки исходного репозитория | Визуальные ориентиры, сохранён исходный каталог |
| `courier_fox.glb`, `courier_cat.glb`, `sidecar.glb`, `steering.glb`, карты мимики и интерфейсы | Существующие ассеты POSTAL | Сохранены из исходного репозитория |
| `environment/textures/foliage_atlas.png` | Оригинальный атлас, создан встроенным ImageGen для POSTAL 26.12.2026 | RGBA с прозрачностью, использован для карточек 3D-растительности |

## Сканированные PBR-материалы и HDRI

Все файлы ниже получены через официальный API/CDN Poly Haven, лицензия [CC0](https://polyhaven.com/en/license). В `environment/textures/sources.json` записаны конкретные URL исходных файлов и проверенные MD5. Использованы карты Diffuse, Normal GL и ARM (ambient occlusion, roughness, metallic) 1K, а также HDRI 2K. При импорте настроены mipmaps, BC1/3/5 и сохранение покрытия альфа-теста для атласа.

| Префикс файла | Источник |
|---|---|
| `forest_*` | [Forest Ground 01](https://polyhaven.com/a/forrest_ground_01) |
| `asphalt_*` | [Worn Asphalt](https://polyhaven.com/a/worn_asphalt) |
| `gravel_*` | [Gravel Road](https://polyhaven.com/a/gravel_road) |
| `mud_*` | [Mud Forest](https://polyhaven.com/a/mud_forest) |
| `painted_wood_*` | [Wood Peeling Paint Weathered](https://polyhaven.com/a/wood_peeling_paint_weathered) |
| `wood_*` | [Wood Planks Dirt](https://polyhaven.com/a/wood_planks_dirt) |
| `roof_*` | [Worn Corrugated Iron](https://polyhaven.com/a/worn_corrugated_iron) |
| `bark_*` | [Knotted Pine Bark](https://polyhaven.com/a/knotted_pine_bark) |
| `concrete_*` | [Concrete Moss](https://polyhaven.com/a/concrete_moss) |
| `stone_*` | [Rock Wall 02](https://polyhaven.com/a/rock_wall_02) |
| `evening_sky.hdr` | [Evening Road 01 (Pure Sky)](https://polyhaven.com/a/evening_road_01_puresky) |
| `environment/models/rock_moss_set_01/` | [Rock Moss Set 01](https://polyhaven.com/a/rock_moss_set_01), шесть фотограмметрических моделей и карты 1K, отдельный sources.json |

## Запрос генерации атласа

Метод: встроенный ImageGen, прозрачный фон. Итоговый файл `environment/textures/foliage_atlas.png` (1536×1024, RGBA). Использован непосредственно как текстура на ветвях оригинальной процедурной геометрии, а не как изображение готовой игровой сцены.

> Production game texture atlas, transparent RGBA PNG, orthographic botanical flat lay on true transparent background. 2 columns, left and right separated by generous blank transparent gutters. LEFT HALF: one realistic dark evergreen Scots pine / spruce branch spray, stem begins centered on bottom edge of its own tile and spreads upward like an elongated triangular fan, densely covered in clusters of individually visible fine green needles, shaggy irregular silhouette, several side twigs; foliage color olive dark green and forest green, neutral diffuse light, no cast shadows. RIGHT HALF: one realistic silver birch autumn branch spray, stem enters centered at bottom of tile and spreads upward/outwards with small finely serrated golden yellow and muted olive yellow-green leaves, numerous delicate twigs, irregular stem and individual separated leaf silhouettes at edges, cool brown stem, neutral diffuse light, no cast shadows. Both branches at same image height, occupy own half with no overlap, enough alpha margin around each. Texture scanning look, detailed and natural, compatible with stylized photorealistic 3D forest game using alpha-cutout foliage cards. No text, no decorations, no labels, no checkerboard, no white or black backdrop. Real transparent background.

## Материалы курьеров · итерация 3

- `characters/textures/uniform_*` — [Rough Linen](https://polyhaven.com/a/rough_linen), CC0.
- `characters/textures/leather_*` — [Brown Leather](https://polyhaven.com/a/brown_leather), CC0.
- Карты 1K, исходные URL и MD5 в `characters/textures/sources.json`. Собственные Blender-исходники и процедурные ремни, пряжки и реквизит созданы в проекте.
