# Лабораторная №13 — Unit, Widget и Integration тесты

Тестируется приложение из лабы №11-12.

Изменения в коде приложения (только ради тестов):
- [posts_bloc.dart](lib/data/posts_bloc.dart): `PostsBloc(user, [FirebaseFirestore? db])`. Второй аргумент необязательный, по умолчанию берётся `FirebaseFirestore.instance`. Через него в unit-тестах подставляется мок.
- [config_bloc.dart](lib/data/config_bloc.dart): после `fetchAndActivate` событие добавляется только если блок не закрыт (`isClosed`). Без этой проверки закрытый блок после теста бросал ошибку «Cannot add new events after calling close».
- [main.dart:25](lib/main.dart#L25): `requestPermission()` временно закомментирован, чтобы системный диалог уведомлений не блокировал integration-тесты. Перед сдачей и демонстрацией push его нужно раскомментировать.

Запуск:
- `flutter test` — unit + widget тесты.
- `dart run build_runner build --delete-conflicting-outputs` — перегенерировать моки. Файл `test/mocks.mocks.dart` уже сгенерирован, руками его не правят.
- Integration-тесты — см. задание 3.

## Задание 1

**Условие:** Минимум 5 Unit-тестов с использованием Mockito.

**Где в коде:**
- [test/unit_test.dart](test/unit_test.dart) — 5 тестов
- [test/mocks.dart](test/mocks.dart) — список классов для мокирования и вспомогательные функции
- [test/mocks.mocks.dart](test/mocks.mocks.dart) — сгенерированный код моков

**Как работает:** Unit-тесты проверяют логику без Firebase и без UI. Firestore, документы и пользователь заменены моками Mockito: `when(...).thenReturn(...)` задаёт, что вернёт мок, `verify(...)` проверяет, что мок вызвали.

### Что есть в [mocks.dart](test/mocks.dart)

| Элемент | Зачем нужен |
|---|---|
| `@GenerateNiceMocks([...])` | Аннотация для `build_runner`. Он по списку классов пишет `mocks.mocks.dart` с готовыми мок-классами. «Nice» означает, что вызов метода без `when` не падает, а возвращает значение по умолчанию. |
| `MockSpec<FirebaseFirestore>(as: #MockFirestore)` | Мок базы данных. Параметр `as` задаёт короткое имя класса. |
| `MockSpec<CollectionReference<Map<String, dynamic>>>(as: #MockCollection)` | Мок коллекции (`posts`, `users`). Нужен, чтобы `db.collection(...)` вернул не настоящую коллекцию, а мок. |
| `MockSpec<DocumentReference<...>>(as: #MockDocRef)` | Мок ссылки на документ `users/{uid}`. На нём проверяется `update(...)` и подставляется `snapshots()`. |
| `MockSpec<DocumentSnapshot<...>>(as: #MockDocSnap)` | Мок «снимка» документа с данными пользователя (имя, роль, избранное). |
| `MockSpec<SnapshotMetadata>(as: #MockSnapMeta)` | Мок метаданных снимка. `PostsBloc` читает `snap.metadata`, поэтому его нужно вернуть из мок-документа. |
| `MockSpec<User>()` | Мок пользователя Firebase Auth. Нужен только `uid`. |
| `MockSpec<PostsBloc>()`, `MockSpec<ConfigBloc>()` | Моки блоков для widget-тестов. Экран получает блок с заранее заданным состоянием и не ходит в сеть. |
| `void main() {}` | Пустая функция, на которую «вешается» аннотация. Сам файл тестом не является. |
| `fakeUser()` | Мок пользователя с `uid = 'u1'`. |
| `fakePostsBloc(state)` | Мок `PostsBloc`: отдаёт заданное состояние (`state`) и пользователя (`user`), которые читают экраны. |
| `fakeConfigBloc(state)` | То же для `ConfigBloc`. С его помощью включают и выключают Like (флаг `like_enabled`). |
| `post(id, {owner})` | Готовый тестовый `PostItem`. Позволяет не писать конструктор с десятком полей в каждом тесте. |
| `export 'mocks.mocks.dart'` | Тестам достаточно импортировать один `mocks.dart`, и сгенерированные классы подтягиваются вместе с ним. |

Файл `mocks.mocks.dart` большой (около 1700 строк), потому что Mockito для каждого мок-класса пишет заглушки всех методов оригинала (у `FirebaseFirestore`, `CollectionReference` и `DocumentReference` их много).

### Что есть в [unit_test.dart](test/unit_test.dart)

| Элемент | Зачем нужен |
|---|---|
| `setUp` | Перед каждым тестом создаёт чистые моки. Связки `db.collection('posts') → posts`, `db.collection('users') → users`, `users.doc('u1') → userDoc` повторяют путь, по которому `PostsBloc` ходит в Firestore. |
| `bloc()` | Создаёт настоящий `PostsBloc` с мок-пользователем и мок-базой (`PostsBloc(fakeUser(), db)`). |
| `extension copyEmpty()` | Делает `PostItem` с пустыми полями. Нужен, чтобы проверить валидацию в `SavePost`. |

Тесты:
1. **`PostsState.visible`** — при `onlyFavorites: true` из постов 1 и 2 остаётся только пост 2 (избранный). Проверяет фильтр «только избранное».
2. **`WatchUser`** — `userDoc.snapshots()` возвращает мок-документ с `role: admin`, `favs: ['1']`. После события блок выставляет имя, `isAdmin = true` и список избранного. Проверяет чтение профиля из `users/{uid}`.
3. **`SavePost` с пустыми полями** — состояния идут по порядку `loading`, затем `error` (`emitsInOrder`), а `verifyNever(posts.add(...))` подтверждает, что в Firestore ничего не записано.
4. **`SetFav('1', false)`** — `verify(userDoc.update(captureAny))` перехватывает данные и проверяет, что обновляется только поле `favs`. Проверяет, что блок пишет в нужный документ и нужное поле.
5. **`ToggleFavorites`** — после события `onlyFavorites` становится `true`.

Приём `any as dynamic` / `captureAny as dynamic` нужен из-за null-safety: Mockito возвращает `null`, а тип параметра ненулевой, и приведение к `dynamic` обходит эту проверку.

## Задание 2

**Условие:** Минимум 5 Widget-тестов, покрывающих `enterText`, `tap`, `drag`.

**Где в коде:** [test/widget_test.dart](test/widget_test.dart) — 5 тестов
- `enterText` — тест 1 (поля Username и Description)
- `tap` — тесты 1, 2, 3
- `drag` — `dragUntilVisible` в тестах 4, 5

**Как работает:** Экран строится в тестовой среде (`pumpWidget`) без эмулятора. Блоки заменены моками с заданным состоянием. Тест действует как пользователь и смотрит, что изменилось на экране.

### Что есть в [widget_test.dart](test/widget_test.dart)

| Элемент | Зачем нужен |
|---|---|
| `app(child, {posts, config})` | Оборачивает проверяемый экран в `MultiBlocProvider` и `MaterialApp`. Блоки передаются через `BlocProvider.value`, то есть готовые моки, которые провайдер не создаёт и не закрывает. Если блок не передан, берётся мок по умолчанию. |
| `pumpWidget` | Строит экран в тестовой среде. |
| `find.widgetWithText`, `find.byKey`, `find.text` | Поиск виджетов, с которыми «взаимодействует» пользователь. Ключ `postDetailLikeButton` позволяет найти именно кнопку Like. |
| `enterText` | Вводит текст в поле, как с клавиатуры. |
| `tap` | Нажатие на виджет. |
| `pump` | Один кадр после действия, чтобы UI перерисовался. |
| `dragUntilVisible` | Листает список жестом `drag` (`Offset(0, -300)`, то есть вверх на 300 px), пока нужный виджет не появится. Список ленивый, и без прокрутки нижних элементов в дереве нет. |
| `verify(bloc.add(captureAny))` | Проверяет, что экран отправил в блок событие, и перехватывает его для проверки полей. |
| `t.widget<...>(finder)` | Достаёт сам виджет, чтобы прочитать его свойства (`selected`, `onPressed`). |

Тесты:
1. **Форма: `enterText` + `tap`** — вводим `alice` и `hello`, выбираем фото `photo_1.jpg`, жмём Save. В блок ушло `SavePost` с `username = 'alice'`, `captionPrefix = 'hello'`, `imageAssets = ['assets/images/photo_1.jpg']`.
2. **Форма: `tap` по чипу** — `FilterChip` фото из `selected == false` становится `true`.
3. **Экран поста: `tap`** — нажимаем Like, надпись меняется на «Liked».
4. **Экран поста: Like отключён** — `ConfigState(false, ...)` имитирует `like_enabled = false` в Remote Config. После прокрутки у кнопки `onPressed == null`.
5. **Список постов: `drag`** — из 12 постов видны первые, `user12` в дереве нет (`findsNothing`). После `dragUntilVisible` он появляется.

## Задание 3

**Условие:** Три integration-теста: от админа с добавлением, от пользователя с «избранным», с информацией о текущем пользователе.

**Где в коде:** [integration_test/app_test.dart](integration_test/app_test.dart)

**Как работает:** Тесты запускают настоящее приложение на эмуляторе или телефоне с реальным Firebase, входят через экран логина и проходят сценарий кликами.

Что нужно заранее:
- Два аккаунта в Firebase Auth (email/password). У админа в `users/{uid}` должно быть `role: admin`.
- В Remote Config `like_enabled = true`, иначе Like отключён и тест 2 упадёт с понятным сообщением.
- На Android 13+ разрешение на уведомления: либо `requestPermission()` остаётся закомментированным, либо выдайте его командой `adb shell pm grant com.example.messenger android.permission.POST_NOTIFICATIONS`. Системный диалог тест нажать не может.
- Опубликованные правила [firestore.rules](firestore.rules).

Запуск:
```
flutter test integration_test/app_test.dart -d emulator-5554 \
  --dart-define=ADMIN_EMAIL=... --dart-define=ADMIN_PASS=... \
  --dart-define=USER_EMAIL=... --dart-define=USER_PASS=...
```
Логины и пароли передаются через `--dart-define`, чтобы не хранить их в коде. В тесте они читаются через `String.fromEnvironment`.

### Что есть в [app_test.dart](integration_test/app_test.dart)

| Элемент | Зачем нужен |
|---|---|
| `IntegrationTestWidgetsFlutterBinding.ensureInitialized()` | Подключает integration-режим: тесты работают на устройстве с настоящим приложением. |
| `adminEmail`, `adminPass`, `userEmail`, `userPass` | Данные для входа из `--dart-define`. |
| `waitFor(t, finder)` | Ждёт до 20 секунд (100 раз по 200 мс), пока виджет появится. Реальная сеть отвечает не мгновенно, а `pumpAndSettle` в приложении с бесконечными потоками Firestore не завершается. |
| `launchAndLogin(t, email, pass)` | Инициализирует Firebase, делает `signOut` (чтобы тест начинался с экрана логина), запускает `app.main()`, вводит email и пароль, нажимает Sign in и ждёт появления иконки главного экрана. |
| `openPosts(t)` | Нажимает иконку `storage_outlined` и открывает экран постов. |
| `tapVisible(t, finder)` | `ensureVisible` + `pumpAndSettle` + `tap`. Прокручивает к виджету, который может быть за краем экрана (чип фото, кнопка Save), и только потом нажимает. |
| `addPost(t)` | Общий сценарий добавления: FAB `+`, ввод Username (уникальное имя `it_<время>`) и Description, выбор `photo_1.jpg`, Save. Потом ждёт, пока форма («New post») закроется, и листает список до нового поста. Возвращает имя поста. Уникальное имя нужно, чтобы тест находил именно свой пост, а не чужие. |
| `dragUntilVisible` в `addPost` | Новый пост может оказаться ниже видимой части ленивого списка. |

Тесты:
1. **Админ: добавляет пост и удаляет его** — вход админом, экран постов, `addPost`. Затем иконка удаления ищется только внутри блока своего поста (`find.ancestor(... Column)` + `find.descendant(... Icons.delete)`), чтобы не удалить чужой пост. После нажатия тест ждёт, пока имя поста исчезнет. Это заодно чистит данные после теста.
2. **Пользователь: Like и избранное** — вход обычным пользователем, `addPost`, открытие поста, прокрутка к Like. Проверяется, что кнопка активна (иначе понятное сообщение про Remote Config), нажатие, надпись «Liked». Кнопка «назад» (`postDetailBackButton`), затем тап по сердечку `favorite_border` включает фильтр «избранное». Ждём заполненное сердечко и имя поста: пост попал в избранное и виден в отфильтрованном списке. Пост после теста остаётся в базе, его можно удалить вручную (имена `it_...`).
3. **Информация о текущем пользователе** — вход, иконка профиля `person_outline`, экран Account. Видны заголовок, email, UID (сверяется с `FirebaseAuth.instance.currentUser!.uid`) и провайдер `password`.

Замечание про вывод: в конце успешного прогона может появиться предупреждение `tap() ... would not hit test on the specified widget`. Это не ошибка: иконка сама нажатия не принимает, тап попадает в обёртку `IconButton`, и пост удаляется.

## Вопросы

1. **Unit-тест** — проверяет одну маленькую единицу кода (функцию, класс, BLoC) изолированно, без UI и сети. Быстрый, нужен чтобы ловить ошибки в логике и безопасно рефакторить.
2. **Widget-тест** — собирает один виджет или экран в тестовой среде Flutter, без эмулятора, и имитирует действия пользователя (`tap`, `enterText`, `drag`). Проверяет, что UI правильно показывает состояние и реагирует на ввод.
3. **Integration-тест** — запускает всё приложение целиком на устройстве или эмуляторе с реальными сервисами и проходит пользовательский сценарий. Проверяет, что части работают вместе (экраны, навигация, Firebase). Медленнее, но ближе всего к реальному использованию.
4. **Mockito** — библиотека для создания «заглушек» (моков) зависимостей. Позволяет задать, что вернёт зависимость (`when`), и проверить, как её вызывали (`verify`), поэтому тест не зависит от Firebase, сети и других внешних вещей.
