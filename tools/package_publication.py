"""Prepare public downloads and the manually entered store listing. Never include keys."""
from pathlib import Path
import hashlib
import json
import shutil
import zipfile

PROJECT=Path(__file__).resolve().parents[1]
RELEASE=PROJECT.parent/'releases/ExperimentJohn-v0.12.2'
OUT=PROJECT.parent/'Публикация/ExperimentJohn-0.12.2'
OUT.mkdir(parents=True,exist_ok=True)
(OUT/'Скриншоты').mkdir(exist_ok=True)
description='''Experiment John — физическая песочница от первого лица. Создавай персонажей John, исследуй их поведение и проводи эксперименты с предметами, падениями и игровым оружием.

В игре:
• Пять карт: комната наблюдений, полигон падений, грузовой терминал, каменный карьер и технический сектор.
• До восьми John одновременно, физические тела и реакции на столкновения.
• Сканер состояния, внутренние органы и линии последних 24 попаданий.
• Предметы, которые можно создавать, поднимать и бросать.
• 10 видов оружия: прежний набор, снайперская винтовка с оптикой 4× / 8×, мачете, скальпель, кухонный и метательный ножи, коктейль Молотова.
• Выбор карты, количества John и начального оружия перед запуском.
• Увеличенные сенсорные кнопки и поворот камеры тем же пальцем, которым удерживается огонь.
• Объёмные надрезы пластилиновой кожи: углубление и края изменяют саму геометрию персонажа.
• Клинки в одной руке: размашистый и колющий удары.
• Разлив огня по поверхности, горение персонажей и медленное обугливание до пепла.
• Отдача камеры и оружия, умеренный толчок от выстрелов вблизи.
• Игрок не получает урон от собственных падений.
• Новое главное меню и карточки выбора карт с кадрами из игры.

Ранняя версия в разработке. Есть игровые изображения крови и травм. Физика и повреждения условны: это не медицинский симулятор.

ПК: распакуй ZIP и запусти ExperimentJohn.exe. WASD — движение, мышь — обзор, ЛКМ — огонь/взмах, ПКМ — прицел/укол, 1–0 — оружие, R — перезарядка, E — создать John, Tab — сканер, B — карта и предметы, F — взять, G — бросить предмет/метательный нож, пробел — прыжок, V — смена вида, Esc — меню.

Android: установи APK. Движение и действия управляются экранными кнопками. Зажми «Огонь» и двигай этим же пальцем для поворота камеры. Для клинков: «УДАР» / «УКОЛ», для метательного ножа доступна отдельная кнопка броска. Сборка для Android ещё не проверена на настоящем телефоне.

В разработке использовался генеративный ИИ: программный код, часть текстов и прежняя 2D-иллюстрация, сохранённая в ресурсах игры. Модели оружия и часть звуков — CC0; сведения об авторах и лицензиях включены в архив Windows.

Игра использует Godot Engine (MIT). Лицензия движка и сведения о сторонних компонентах: https://godotengine.org/license/
'''
(OUT/'Описание-для-itch.txt').write_text(description,encoding='utf-8-sig')
instructions=r'''EXPERIMENT JOHN · 0.12.2

КАК ЗАПОЛНИТЬ ITCH.IO

Для обновления существующей игры замени файлы на прежней странице itch.io. В RuStore добавь новую версию существующего приложения org.experimentjohn.lab, код версии APK — 18.

Title: Experiment John
Project URL: experiment-john (только часть после адреса твоего профиля; если занято, experiment-john-halloween)
Short description or tagline: Физическая песочница: создавай John, изучай поведение и проводи эксперименты.
Classification: Games
Kind of project: Downloadable
Release status: In development
Pricing: No payments — бесплатная загрузка без подключения выплат.

Upload Cover Image: Cover-630x500.png
Gameplay video or trailer: оставь пустым — трейлер пока не подготовлен.
Add screenshots: три файла из папки «Скриншоты».

Uploads → Upload files:
1. ExperimentJohn-Windows-0.12.2.zip → платформа Windows.
2. ExperimentJohn-Android-0.12.2.apk → платформа Android.
Исходники, ключи подписи и весь проект загружать не требуется.

Description: скопируй содержимое файла «Описание-для-itch.txt».
Genre: Simulation.
Tags: Sandbox, Physics, Ragdoll, First-Person, Singleplayer, 3D.
AI generation disclosure: Yes. Если появятся уточнения, отметь Graphics, Code и Text/Text & Dialog: для них использовался генеративный ИИ. Sound не отмечай: звуки записаны авторами или созданы обычным процедурным синтезом.
App store links: пока пусто.
Custom noun: пусто.
Community: Comments.
Visibility & access: Draft.
Нажми Save & view page. Это сохраняет черновик; после просмотра можно включить Public.
Если появится вопрос о взрослом содержании/крови и насилии, укажи его честно.

ДЛЯ RUSTORE
Android APK из этой папки — релизный, с постоянным ключом проекта.
Icon-512x512.png — иконка, соответствующая значку в игре.
Ключи не включены в эту папку. Они находятся отдельно: D:\Игры Codex\Ключи\ExperimentJohn.
Потребуются кабинет разработчика и контакт поддержки владельца игры; эти данные нельзя выдумывать.
Нельзя гарантировать прохождение модерации: в игре есть кровь и травмы. Описания и скриншоты должны соответствовать фактическому содержимому.

ПРИМЕЧАНИЯ К ANDROID
APK проверен на корректность архива, release/debuggable, версию, подпись и выравнивание. На настоящем телефоне пока не запускался.
Старый тестовый APK подписан другим ключом. Если Android откажется обновлять его этой сборкой, потребуется удалить тестовую установку перед установкой релизной; локальные настройки тестовой установки при этом удалятся.
'''
(OUT/'КАК-ЗАПОЛНИТЬ-ITCH.txt').write_text(instructions,encoding='utf-8-sig')
readme='''Experiment John 0.12.2 — Windows x86_64

Распакуйте весь архив в папку и запустите ExperimentJohn.exe.
Версия в разработке. Игровая кровь и травмы; физика и повреждения условны.
WASD — движение, мышь — обзор, ЛКМ/ПКМ — огонь/прицел, у клинков — взмах/укол, 1–0 — оружие,
R — перезарядка, E — John, Tab — сканер, B — карта/предметы,
F/G — взять/бросить, пробел — прыжок, V — вид, Esc — меню.
Лицензии сторонних материалов: THIRD_PARTY_NOTICES.md и папка Audio-Licenses.
Godot Engine (MIT): https://godotengine.org/license/
'''
with zipfile.ZipFile(OUT/'ExperimentJohn-Windows-0.12.2.zip','w',zipfile.ZIP_DEFLATED,compresslevel=7) as z:
    z.write(RELEASE/'ExperimentJohn.exe','ExperimentJohn.exe')
    z.writestr('README.txt',readme.encode('utf-8-sig'))
    for name in ['THIRD_PARTY_NOTICES.md','Quaternius-License.txt','weapon-provenance.json']:
        z.write(RELEASE/name,name)
    for path in sorted((RELEASE/'Weapon-Licenses').glob('*')):
        if path.is_file(): z.write(path,Path('Weapon-Licenses')/path.name)
    for path in sorted((RELEASE/'Audio-Licenses').glob('*')):
        if path.is_file(): z.write(path,Path('Audio-Licenses')/path.name)
for source,dest in [('FieldMenu-Mobile.png','01-Главное-меню.png'),('FieldMapSelect-Mobile.png','02-Выбор-карты.png'),('TrajectoryScanner-Mobile.png','03-Траектории-в-сканере.png')]:
    shutil.copyfile(PROJECT/'tests'/source,OUT/'Скриншоты'/dest)
files={}
for path in sorted(OUT.rglob('*')):
    if path.is_file() and path.name!='manifest.json':
        assert path.suffix.lower() not in ['.keystore','.jks','.xml','.ps1'],path
        files[path.relative_to(OUT).as_posix()]={'bytes':path.stat().st_size,'sha256':hashlib.file_digest(path.open('rb'),'sha256').hexdigest()}
(OUT/'manifest.json').write_text(json.dumps({'version':'0.12.2','files':files},ensure_ascii=False,indent=2),encoding='utf-8')
print('Publication kit:',OUT)
for name,data in files.items(): print(name,data['bytes'])
