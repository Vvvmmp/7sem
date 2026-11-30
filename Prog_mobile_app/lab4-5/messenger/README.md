# Лабораторная №15 — Работа с сетью

Вариант 6: предстоящие космические события, API `https://ll.thespacedevs.com/2.3.0/events/upcoming/` (список) и `/events/{id}/` (подробности).

Вход: на экране ленты кнопка с ракетой ([feed_screen.dart:99](lib/screens/feed_screen.dart#L99)). Весь код лабы находится в папке [lib/events/](lib/events/).

## Задание 1. Список и экран подробностей

**Условие:** экран со списком данных из API (ListView/GridView/PageView) и экран подробной информации. Переход по нажатию на элемент. При возврате состояние списка сохраняется.

**Где в коде:**
- список `ListView.builder`: [events_screen.dart:99](lib/events/events_screen.dart#L99)
- переход по нажатию: [events_screen.dart:116](lib/events/events_screen.dart#L116)
- экран подробностей `EventDetailScreen`: [events_screen.dart:126](lib/events/events_screen.dart#L126)

**Как работает:** при нажатии на событие открывается новый экран поверх списка (`Navigator.push`). Список остаётся в памяти, поэтому после возврата загруженные данные и позиция прокрутки не теряются и повторного запроса нет.

## Задание 2. Индикатор загрузки

**Условие:** пока идёт загрузка, показывать индикатор прогресса. После ошибки индикатор не должен «зависать».

**Где в коде:**
- перед запросом выдаётся состояние `Loading`: [events_cubit.dart:43](lib/events/events_cubit.dart#L43), [events_cubit.dart:61](lib/events/events_cubit.dart#L61)
- индикатор в списке: [events_screen.dart:61](lib/events/events_screen.dart#L61)

**Как работает:** перед запросом Cubit выдаёт состояние `Loading`, и экран показывает `CircularProgressIndicator`. Запрос завершается одним из двух исходов: `Success` или `Failure` (`try/catch`). В обоих случаях индикатор исчезает.

## Задание 3. Поля в списке и «—» вместо пустых значений

**Условие:** в списке минимум два поля, но не все. Пустые и null-поля показываются как «—».

**Где в коде:**
- список: картинка, название, тип и дата: [events_screen.dart:107-110](lib/events/events_screen.dart#L107-L110)
- подробности: ещё точность даты, место, длительность, трансляция, время обновления и описание: [events_screen.dart:157-169](lib/events/events_screen.dart#L157-L169)
- функция `dash`: [event.dart:23](lib/events/event.dart#L23)

**Как работает:** в списке выводится только краткая информация, а полную показывает второй экран. Каждое значение проходит через `dash()`: если поле равно `null` или пустой строке, вместо него выводится «—».

## Задание 4. Понятные ошибки и кнопка «Повторить»

**Условие:** при ошибке сети, сервера, разбора JSON или пустом ответе показать понятное сообщение и кнопку «Повторить». Нужно различать отсутствие интернета, timeout и HTTP 4xx/5xx. Пользователю не показываются сырые исключения.

**Где в коде:**
- разбор ошибок в `_get`: [events_api.dart:20-45](lib/events/events_api.dart#L20-L45)
- пустой список: [events_api.dart:52](lib/events/events_api.dart#L52)
- ошибка разбора модели: [events_repository.dart:26](lib/events/events_repository.dart#L26)
- перевод любой ошибки в текст: `_message` в [events_cubit.dart:35](lib/events/events_cubit.dart#L35)
- экран ошибки с кнопкой «Повторить»: [events_screen.dart:207](lib/events/events_screen.dart#L207)

**Как работает:** каждая техническая ошибка заменяется на `AppError` с текстом для пользователя:

| Ситуация | Сообщение |
|---|---|
| `SocketException` / `ClientException` | Нет подключения к интернету |
| `TimeoutException` | Сервер не ответил вовремя (timeout) |
| 429 | Слишком много запросов (429). Попробуйте позже |
| 4xx | Ошибка запроса (код) |
| 5xx | Ошибка сервера (код) |
| неверный JSON или структура | Не удалось прочитать ответ сервера |
| пустое тело или пустой `results` | Сервер вернул пустой ответ / список |

Если ошибка неизвестная, Cubit показывает «Что-то пошло не так». Текст исключения на экран не попадает. Кнопка «Повторить» заново вызывает `load()`.

## Задание 5. http, слой данных, timeout и проверка статус-кодов

**Условие:** запросы через `http` или `dio`, выполняются в data source или repository, а не в виджетах. Обязательны timeout и проверка статус-кодов.

**Где в коде:**
- data source `EventsApi`: [events_api.dart:14](lib/events/events_api.dart#L14)
- timeout 10 секунд: [events_api.dart:25](lib/events/events_api.dart#L25)
- проверка статус-кодов: [events_api.dart:33-38](lib/events/events_api.dart#L33-L38)

**Как работает:** только `EventsApi` обращается к сети через пакет `http`. Виджеты про сеть ничего не знают: они вызывают метод Cubit, а Cubit обращается к репозиторию. Если ответа нет дольше 10 секунд, запрос прерывается. Ответ с кодом 400 и выше считается ошибкой.

## Задание 6. Избранное (Hive)

**Условие:** сохранять выбранные элементы локально через Hive или SQLite. Нужно добавление и удаление, сохранение между запусками, отсутствие дубликатов, экран или фильтр «Избранное». Всё это должно работать офлайн.

**Где в коде:**
- открытие Hive-боксов: [events_repository.dart:15-19](lib/events/events_repository.dart#L15-L19), вызов в [main.dart:30](lib/main.dart#L30)
- добавление и удаление: [events_repository.dart:50](lib/events/events_repository.dart#L50)
- `FavoritesCubit`: [events_cubit.dart:70](lib/events/events_cubit.dart#L70), подключение в [main.dart:54](lib/main.dart#L54)
- звёздочка в списке: [events_screen.dart:114](lib/events/events_screen.dart#L114), на экране подробностей: [events_screen.dart:144](lib/events/events_screen.dart#L144)
- фильтр «Избранное» (звезда в AppBar): [events_screen.dart:46-56](lib/events/events_screen.dart#L46-L56)

**Как работает:** событие сохраняется в Hive-бокс `favorites` как JSON-строка, ключ записи равен `id` события. Hive хранит данные на диске, поэтому они сохраняются между запусками. Ключ у каждого события один, поэтому повторное добавление не создаёт дубликат. Сеть для избранного не нужна, и оно работает офлайн. Повторное нажатие на звезду удаляет событие.

## Задание 7. cached_network_image

**Условие:** все изображения из API показывать через `CachedNetworkImage`.

**Где в коде:** виджет `_Image`: [events_screen.dart:190](lib/events/events_screen.dart#L190). Используется для миниатюры в списке (`image.thumbnail_url`) и для большой картинки на экране подробностей (`image.image_url`).

**Как работает:** при первом показе картинка скачивается и сохраняется в кэш на диске. Потом она берётся из кэша, в том числе без интернета. Во время загрузки показывается маленький индикатор, при ошибке — иконка. Если у события нет картинки, выводится иконка-заглушка.

## Задание 8. Офлайн-режим и сохранённые данные

**Условие:** при отсутствии интернета или ошибке сервера показать кнопку перехода к сохранённым данным с пометкой о недоступности сервиса. Обязательно сохранять последний успешный список. Если кэша нет, показать «Сохранённых данных нет». На офлайн-экране вывести баннер «Сервис недоступен. Показаны сохранённые данные» и, по возможности, время обновления.

**Где в коде:**
- сохранение списка и времени после успешной загрузки: [events_repository.dart:29-30](lib/events/events_repository.dart#L29-L30)
- чтение кэша: [events_repository.dart:36-44](lib/events/events_repository.dart#L36-L44)
- кнопка «Сервис недоступен — открыть сохранённые данные»: [events_screen.dart:226-232](lib/events/events_screen.dart#L226-L232)
- `showCached()` → состояние `Offline`: [events_cubit.dart:51](lib/events/events_cubit.dart#L51)
- «Сохранённых данных нет»: [events_screen.dart:68](lib/events/events_screen.dart#L68)
- баннер со временем обновления: [events_screen.dart:72-79](lib/events/events_screen.dart#L72-L79)

**Как работает:** после каждой успешной загрузки репозиторий сохраняет исходный JSON списка и время загрузки в Hive. При ошибке под кнопкой «Повторить» появляется кнопка перехода к сохранённым данным. Она переводит Cubit в состояние `Offline`. Если кэш есть, над списком выводится оранжевый баннер с датой обновления. Если кэша нет, выводится «Сохранённых данных нет». Кнопка обновления в AppBar снова пробует загрузить данные из сети.

## Задание 9. Управление состоянием и слои

**Условие:** использовать Provider + ChangeNotifier, Cubit или Bloc. Разделить слои UI → state management → repository → data source. Явные состояния: initial, loading, success, error, offline/cached. Сетевые вызовы и кэш не находятся в виджетах.

**Где в коде:**
- состояния `Initial`, `Loading`, `Success`, `Failure`, `Offline`: [events_cubit.dart:7-33](lib/events/events_cubit.dart#L7-L33)
- Cubit-ы: `EventsCubit` (список) [events_cubit.dart:37](lib/events/events_cubit.dart#L37), `EventCubit` (подробности) [events_cubit.dart:54](lib/events/events_cubit.dart#L54), `FavoritesCubit` [events_cubit.dart:70](lib/events/events_cubit.dart#L70)
- repository: [events_repository.dart](lib/events/events_repository.dart), data source: [events_api.dart](lib/events/events_api.dart)
- обработка состояний в UI через `switch`: [events_screen.dart:59](lib/events/events_screen.dart#L59), [events_screen.dart:149](lib/events/events_screen.dart#L149)

**Как работает:** цепочка вызовов такая: виджет → Cubit → `EventsRepository` → `EventsApi`.
- `EventsApi` только выполняет HTTP-запросы.
- Репозиторий собирает модели, работает с кэшем и избранным в Hive.
- Cubit переключает состояния.
- Виджет рисует экран по текущему состоянию.

Состояния описаны как `sealed class`, поэтому `switch` в UI должен обработать каждое из них, иначе код не скомпилируется. Репозиторий создаётся один раз через `RepositoryProvider` ([main.dart:49](lib/main.dart#L49)).
