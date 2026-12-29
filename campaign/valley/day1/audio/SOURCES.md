# Долина, день 1 — записи Freesound

Все семь исходных карточек указывают [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/). Используются официальные версии Ogg Vorbis с CDN Freesound без перекодирования. Музыки, синтезированных звуков и ассетов чужих игр здесь нет. Время входа, огибающие громкости и выбор фрагментов задаёт audio.gd.

| Файл | Автор и оригинал | Ссылка на запись | Пик исходника, dBFS | Усиление, dB |
|---|---|---|---:|---:|
| bus.ogg | qubodup — [Bus Motor/Engine Sound Loop](https://freesound.org/people/qubodup/sounds/54909/) | [Ogg](https://cdn.freesound.org/previews/54/54909_71257-lq.ogg) | −7,69 | −6 |
| country.ogg | zoozio — [Outdoor ambience near a forest with birdsong (Midlands, England)](https://freesound.org/people/zoozio/sounds/727609/) | [Ogg](https://cdn.freesound.org/previews/727/727609_6209123-lq.ogg) | −16,99 | +4 |
| bike.ogg | thisisjoewells — [motorcytle-idle-and-reving-BMW.aif](https://freesound.org/people/thisisjoewells/sounds/463842/) | [Ogg](https://cdn.freesound.org/previews/463/463842_9749052-lq.ogg) | −9,16 | −9 / −8 |
| door.ogg | MarcelWagner — [Open and close wooden door](https://freesound.org/people/MarcelWagner/sounds/639660/) | [Ogg](https://cdn.freesound.org/previews/639/639660_11538612-lq.ogg) | −8,49 | −6 / −8 |
| bell.ogg | FlashTrauma — [Reception Bell](https://freesound.org/people/FlashTrauma/sounds/398281/) | [Ogg](https://cdn.freesound.org/previews/398/398281_2351866-lq.ogg) | +3,67 | −16 |
| parcel.ogg | deoking — [BoxDropx4.wav](https://freesound.org/people/deoking/sounds/411678/) | [Ogg](https://cdn.freesound.org/previews/411/411678_5218537-lq.ogg) | −3,18 | −10 |
| step.ogg | Joao_Janz — [Footsteps_Grass+Dirt_1](https://freesound.org/people/Joao_Janz/sounds/571933/) | [Ogg](https://cdn.freesound.org/previews/571/571933_9961300-lq.ogg) | −13,96 | −6 |

Пик измерен по максимуму абсолютной амплитуды при декодировании в float через Blender 5.3.1 Audaspace. Краткий пик в записи звонка выше 0 dBFS, поэтому выставлен запас 16 dB. Замер относится к отдельным файлам до сведения. Для мотора записан BMW, не оригинальный двигатель игрового мотоцикла.

Проверка загрузки, таймингов, переключения дорожек и остановки без звуковой карты из корня проекта

```
godot --headless --script res://campaign/valley/day1/audio/test_audio.gd
```

