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

### Построчно: [widget_test.dart](test/widget_test.dart)

**Импорты**
```dart
import 'package:flutter/material.dart';              // Widget, MaterialApp, Key, Offset, Colors, TextField, FilterChip
import 'package:flutter_bloc/flutter_bloc.dart';     // BlocProvider, MultiBlocProvider
import 'package:flutter_test/flutter_test.dart';     // testWidgets, find, expect, WidgetTester, isNull и т. д.
import 'package:messenger/data/config_bloc.dart';    // ConfigBloc, ConfigState
import 'package:messenger/data/posts_bloc.dart';     // PostsBloc, PostsState, Status, SavePost
import 'package:messenger/screens/post_detail_screen.dart'; // проверяемый экран поста
import 'package:messenger/screens/post_form_screen.dart';   // проверяемая форма
import 'package:messenger/screens/posts_screen.dart';       // проверяемый список постов
import 'package:mockito/mockito.dart';               // verify, captureAny
import 'mocks.dart';                                 // fakePostsBloc, fakeConfigBloc, post()
```

**Хелпер `app(...)`**
```dart
Widget app(
  Widget child, {
  PostsBloc? posts,
  ConfigBloc? config,
}) => MultiBlocProvider(
  providers: [
    BlocProvider<PostsBloc>.value(
      value: posts ?? fakePostsBloc(const PostsState(status: Status.success)),
    ),
    BlocProvider<ConfigBloc>.value(
      value: config ?? fakeConfigBloc(const ConfigState(true, Colors.white)),
    ),
  ],
  child: MaterialApp(home: child),
);
```
- `Widget app(Widget child, {...})` — функция-обёртка: принимает экран и необязательные блоки `posts` и `config`.
- `MultiBlocProvider` — кладёт в дерево виджетов сразу два блока. Экраны достают их через `context.read<PostsBloc>()` и `BlocBuilder`, поэтому без провайдеров они упадут.
- `BlocProvider<PostsBloc>.value(value: ...)` — отдаёт уже готовый объект (мок). Обычный `BlocProvider(create: ...)` сам создаёт блок и закрывает его, а нам нужен именно наш мок.
- `posts ?? fakePostsBloc(...)` — если тест не передал блок, берётся мок по умолчанию: состояние `success`, постов нет.
- `config ?? fakeConfigBloc(const ConfigState(true, Colors.white))` — по умолчанию Remote Config разрешает Like (`true`), цвет фона белый.
- `MaterialApp(home: child)` — экранам нужны `Navigator`, `Theme` и `Scaffold`-окружение, которые даёт `MaterialApp`.

**`void main()`**
```dart
void main() {
```
Точка входа теста. `flutter test` вызывает её, и каждый `testWidgets` внутри регистрирует один тест.

**Тест 1: форма — `enterText` + `tap`**
```dart
testWidgets('form: enterText + tap sends SavePost with typed values', (t) async {
```
- `testWidgets(название, (t) async {...})` — объявляет widget-тест. `t` — `WidgetTester`, «руки» тестировщика: через него строят экран, вводят текст и нажимают.
```dart
final bloc = fakePostsBloc(const PostsState(status: Status.success));
await t.pumpWidget(app(const PostFormScreen(), posts: bloc));
```
- Создаём мок-блок и сохраняем в переменную, чтобы потом проверить, какие события в него отправили.
- `pumpWidget` — строит экран в тестовой среде (без эмулятора) и рисует первый кадр.
```dart
await t.enterText(find.widgetWithText(TextField, 'Username'), 'alice');
await t.enterText(find.widgetWithText(TextField, 'Description'), 'hello');
```
- `find.widgetWithText(TextField, 'Username')` — находит поле ввода (`TextField`), у которого есть подпись `Username`.
- `enterText(поле, текст)` — вводит текст, как с клавиатуры, и вызывает `onChanged`/обновляет контроллер. **Это покрытие `enterText`.**
```dart
await t.tap(find.widgetWithText(FilterChip, 'photo_1.jpg'));
await t.tap(find.text('Save'));
```
- Первый `tap` выбирает чип с фото. `pump` между ними не нужен: выбор сохраняется сразу в состоянии формы, а кнопка Save читает его при нажатии (проверено: без `pump` тест проходит).
- Второй `tap` — по тексту `Save`: форма собирает `PostItem` и отправляет событие в блок. **Это покрытие `tap`.**
```dart
final e = verify(bloc.add(captureAny as dynamic)).captured.single as SavePost;
```
- `verify(bloc.add(...))` — проверяет, что у мок-блока вызвали `add`. Если не вызывали, тест упадёт.
- `captureAny` — «запомни аргумент вызова», `.captured.single` — единственный запомненный аргумент (событие). Если вызовов было два, `single` бросит ошибку.
- `as dynamic` — обход null-safety: Mockito подставляет `null`, а `add` ожидает ненулевое событие.
- `as SavePost` — приведение события к нужному типу, чтобы читать его поля.
```dart
expect(e.post.username, 'alice');
expect(e.post.captionPrefix, 'hello');
expect(e.post.imageAssets, ['assets/images/photo_1.jpg']);
```
Проверяем, что из формы в событие попало ровно то, что ввели: имя, описание и выбранное фото.

**Тест 2: форма — `tap` по чипу**
```dart
await t.pumpWidget(app(const PostFormScreen()));
final chip = find.widgetWithText(FilterChip, 'photo_2.jpg');
expect(t.widget<FilterChip>(chip).selected, isFalse);
await t.tap(chip);
await t.pump();
expect(t.widget<FilterChip>(chip).selected, isTrue);
```
- Блок не передаём — работает мок по умолчанию из `app`.
- `chip` — только «поисковый запрос» (`Finder`), а не сам виджет. Его можно переиспользовать до и после нажатия.
- `t.widget<FilterChip>(chip)` — достаёт настоящий виджет из дерева, чтобы прочитать свойство `selected`.
- До нажатия чип не выбран (`isFalse`).
- `tap` — нажатие. `pump()` — один кадр, чтобы форма перерисовалась с новым состоянием. Здесь он **нужен**: мы читаем уже перерисованный виджет (проверено: без него тест падает).
- После нажатия чип выбран (`isTrue`).

**Тест 3: экран поста — `tap` по Like**
```dart
await t.pumpWidget(app(PostDetailScreen(post: post('1'))));
expect(find.text('Like'), findsOneWidget);
await t.tap(find.byKey(const Key('postDetailLikeButton')));
await t.pump();
expect(find.text('Liked'), findsOneWidget);
```
- `post('1')` — тестовый пост из `mocks.dart`.
- `findsOneWidget` — на экране ровно один виджет с текстом `Like`.
- `find.byKey(const Key('postDetailLikeButton'))` — ищем по ключу, заданному в коде приложения: так находится именно кнопка, а не любой текст `Like`.
- `tap` — нажатие. Прокрутка не нужна: при одной картинке кнопка видна сразу (проверено).
- `pump()` — перерисовка. Без него надпись не успевает смениться (проверено).
- Проверяем, что надпись стала `Liked`.

**Тест 4: Like отключён Remote Config**
```dart
await t.pumpWidget(
  app(
    PostDetailScreen(post: post('1')),
    config: fakeConfigBloc(const ConfigState(false, Colors.white)),
  ),
);
```
`ConfigState(false, ...)` — как будто в Remote Config `like_enabled = false`. Передаём этот мок вместо стандартного.
```dart
final like = find.byKey(const Key('postDetailLikeButton'));
await t.dragUntilVisible(like, find.byType(ListView), const Offset(0, -300));
expect(t.widget<ButtonStyleButton>(like).onPressed, isNull);
```
- `dragUntilVisible(что_искать, где_листать, смещение)` — жестом `drag` листает `ListView` вверх на 300 px, пока кнопка не появится. Здесь это **нужно**: без прокрутки кнопки нет в дереве (список ленивый), и тест падает. **Это покрытие `drag`.**
- `ButtonStyleButton` — общий родитель `TextButton`, `ElevatedButton` и т. д. У него есть `onPressed`.
- `onPressed == null` — Flutter считает кнопку отключённой, если у неё нет обработчика. Значит, Like неактивен.

**Тест 5: список постов — `drag`**
```dart
final state = PostsState(
  status: Status.success,
  posts: [for (var i = 1; i <= 12; i++) post('$i')],
);
await t.pumpWidget(app(const PostsScreen(), posts: fakePostsBloc(state)));
```
- Состояние с 12 постами (`user1` … `user12`): `[for (...) post('$i')]` — генерация списка в цикле.
- Блок с этим состоянием передаём в `PostsScreen`.
```dart
expect(find.text('user12'), findsNothing);
```
12-го поста на экране нет: он ниже видимой области, а ленивый список его не строит. Эта проверка доказывает, что прокрутка потом действительно что-то меняет.
```dart
await t.dragUntilVisible(find.text('user12'), find.byType(ListView), const Offset(0, -300));
expect(find.text('user12'), findsOneWidget);
```
Листаем вверх шагами по 300 px, пока `user12` не появится. После этого он найден ровно один раз. **Это второе покрытие `drag`.**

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

### Построчно: [app_test.dart](integration_test/app_test.dart)

**Импорты и данные для входа**
```dart
import 'package:firebase_auth/firebase_auth.dart';      // FirebaseAuth: signOut и currentUser
import 'package:firebase_core/firebase_core.dart';      // Firebase.initializeApp
import 'package:flutter/material.dart';                 // Icons, Key, Offset, виджеты Material
import 'package:flutter_test/flutter_test.dart';        // testWidgets, find, expect
import 'package:integration_test/integration_test.dart'; // режим integration-тестов
import 'package:messenger/main.dart' as app;            // настоящая точка входа приложения
```
```dart
const adminEmail = String.fromEnvironment('ADMIN_EMAIL');
const adminPass = String.fromEnvironment('ADMIN_PASS');
const userEmail = String.fromEnvironment('USER_EMAIL');
const userPass = String.fromEnvironment('USER_PASS');
```
`String.fromEnvironment('ИМЯ')` — читает значение, переданное при запуске флагом `--dart-define=ИМЯ=значение`. Если флаг не передан, будет пустая строка. Так логины не хранятся в коде (`.env` во Flutter из коробки не читается).

**`waitFor` — ждать появления виджета**
```dart
Future<void> waitFor(WidgetTester t, Finder f) async {
  for (var i = 0; i < 100 && f.evaluate().isEmpty; i++) {
    await t.pump(const Duration(milliseconds: 200));
  }
  expect(f, findsWidgets);
}
```
- `f.evaluate()` — сейчас ищет виджеты в дереве; `isEmpty` — ничего не найдено.
- Цикл: пока не нашли и прошло меньше 100 итераций — `pump` на 200 мс (кадры идут, приходят ответы сети). Максимум 100 × 200 мс = 20 секунд.
- `expect(f, findsWidgets)` — после ожидания виджет обязан быть, иначе тест падает с понятным сообщением «найдено 0».
- Зачем так, а не `pumpAndSettle`: он ждёт, пока в приложении не останется анимаций и задач, а потоки Firestore не заканчиваются, и он зависал бы.

**`launchAndLogin` — запуск и вход**
```dart
await Firebase.initializeApp();
await FirebaseAuth.instance.signOut();
await app.main();
```
- `Firebase.initializeApp()` — подключаем Firebase до первого обращения к `FirebaseAuth`.
- `signOut()` — выходим из аккаунта, оставшегося с прошлого запуска. Тест всегда начинается с экрана логина.
- `app.main()` — запускает настоящее приложение (`runApp(MessengerApp())`).
```dart
await waitFor(t, find.text('Sign in'));
```
Ждём, пока появится экран логина (надпись `Sign in`).
```dart
await t.enterText(find.widgetWithText(TextField, 'Email'), email);
await t.enterText(find.widgetWithText(TextField, 'Password'), pass);
await t.tap(find.widgetWithText(ElevatedButton, 'Sign in'));
```
Вводим email и пароль и нажимаем кнопку `Sign in`. Ищем именно `ElevatedButton`, потому что текст `Sign in` есть и в заголовке экрана.
```dart
await waitFor(t, find.byIcon(Icons.storage_outlined));
```
Вход считается успешным, когда на главном экране появилась иконка `storage_outlined` (переход на экран постов). Вход идёт по сети, поэтому ждём, а не проверяем сразу.

**`openPosts`**
```dart
await t.tap(find.byIcon(Icons.storage_outlined));
await t.pumpAndSettle();
```
Нажимаем иконку и ждём окончания анимации перехода. Здесь `pumpAndSettle` безопасен: на главном экране бесконечных анимаций нет.

**`tapVisible` — нажать на виджет, даже если он за краем экрана**
```dart
await t.ensureVisible(f);   // прокручивает ближайший список, пока виджет не окажется в видимой области
await t.pumpAndSettle();    // ждём окончания прокрутки
await t.tap(f);             // нажимаем
await t.pump();             // один кадр, чтобы приложение отреагировало на нажатие
```
Нужен для чипа `photo_1.jpg` и кнопки `Save`: форма длинная, и на экране эмулятора они бывают ниже видимой части. Без этого тап уходит «мимо» (в логе появляется предупреждение про hit-test).

**`addPost` — добавить пост (общий для тестов 1 и 2)**
```dart
final name = 'it_${DateTime.now().millisecondsSinceEpoch}';
```
Уникальное имя `it_<время>`. По нему тест находит именно свой пост среди чужих и потом может его удалить.
```dart
await t.tap(find.byIcon(Icons.add));
await t.pumpAndSettle();
```
Нажимаем плавающую кнопку `+` и ждём открытия формы.
```dart
await t.enterText(find.widgetWithText(TextField, 'Username'), name);
await t.enterText(find.widgetWithText(TextField, 'Description'), 'integration test');
```
Заполняем поля формы.
```dart
await tapVisible(t, find.widgetWithText(FilterChip, 'photo_1.jpg'));
await tapVisible(t, find.text('Save'));
```
Выбираем фото (без фото форма не сохранится) и жмём `Save`.
```dart
for (var i = 0; i < 50 && find.text('New post').evaluate().isNotEmpty; i++) {
  await t.pump(const Duration(milliseconds: 200));
}
```
Ждём (до 10 секунд), пока форма закроется, то есть пока исчезнет её заголовок `New post`. Нельзя ждать появления `find.text(name)`: имя поста уже есть в текстовом поле формы, и ожидание завершилось бы сразу.
```dart
await t.dragUntilVisible(find.text(name), find.byType(ListView), const Offset(0, -400), maxIteration: 200);
return name;
```
Новый пост может быть ниже видимой части ленивого списка, поэтому листаем (до 200 шагов по 400 px), пока не появится. Возвращаем имя для следующих шагов теста.

**`main` и общий режим**
```dart
IntegrationTestWidgetsFlutterBinding.ensureInitialized();
```
Переключает тесты в режим integration: они идут на устройстве с настоящим приложением и настоящими плагинами. Вызывается один раз в начале `main`.

**Тест 1: админ добавляет и удаляет пост**
```dart
await launchAndLogin(t, adminEmail, adminPass);
await openPosts(t);
final name = await addPost(t);
```
Входим админом, открываем посты, добавляем пост.
```dart
final item = find
    .ancestor(of: find.text(name), matching: find.byType(Column))
    .last;
```
- `find.ancestor(of: ..., matching: ...)` — ищет предков виджета с именем нашего поста, у которых тип `Column`.
- `.last` — самый «ближний» к тексту из найденных (список внутри списка даёт несколько подходящих колонок).
- Это нужно, чтобы нажать удаление **в своём** посте: если искать иконку удаления по всей странице, можно удалить чужой пост.
```dart
await tapVisible(t, find.descendant(of: item, matching: find.byIcon(Icons.delete)));
```
`find.descendant` — ищет иконку корзины только внутри блока этого поста; `tapVisible` докручивает и нажимает. (В выводе может быть предупреждение про hit-test: нажатие попадает в `IconButton` вокруг иконки, и это нормально.)
```dart
for (var i = 0; i < 50 && find.text(name).evaluate().isNotEmpty; i++) {
  await t.pump(const Duration(milliseconds: 200));
}
expect(find.text(name), findsNothing);
```
Ждём, пока пост исчезнет из списка (удаление идёт через Firestore), и проверяем, что его больше нет. Заодно тест убирает за собой.

**Тест 2: пользователь — Like и избранное**
```dart
await launchAndLogin(t, userEmail, userPass);
await openPosts(t);
final name = await addPost(t);
```
Входим обычным пользователем, добавляем пост.
```dart
await tapVisible(t, find.text(name));
await t.pumpAndSettle();
```
Открываем свой пост (нажатие по его имени) и ждём перехода.
```dart
final like = find.byKey(const Key('postDetailLikeButton'));
await t.dragUntilVisible(like, find.byType(ListView), const Offset(0, -300));
await t.ensureVisible(like);
await t.pumpAndSettle();
```
Находим кнопку Like по ключу, листаем до неё, затем `ensureVisible` + `pumpAndSettle` гарантируют, что она целиком на экране и прокрутка завершилась.
```dart
expect(
  t.widget<ButtonStyleButton>(like).onPressed,
  isNotNull,
  reason: 'Like disabled: set like_enabled=true in Remote Config',
);
```
Проверяем, что кнопка активна. Если нет, тест падает с подсказкой: в Remote Config выключен `like_enabled`. Без этой проверки падение выглядело бы как загадочное «Liked не найден».
```dart
await t.tap(like);
await t.pump();
expect(find.text('Liked'), findsOneWidget);
```
Нажимаем Like и проверяем, что надпись сменилась на `Liked`.
```dart
await t.tap(find.byKey(const Key('postDetailBackButton')));
await t.pumpAndSettle();
```
Возвращаемся назад к списку по кнопке с ключом `postDetailBackButton`.
```dart
await t.tap(find.byIcon(Icons.favorite_border));
await t.pump();
await waitFor(t, find.byIcon(Icons.favorite));
await waitFor(t, find.text(name));
```
- Иконка `favorite_border` (пустое сердечко) включает фильтр «только избранное».
- `pump` — один кадр; затем `waitFor(Icons.favorite)` ждёт, пока сердечко станет заполненным. Это значит, что фильтр включился (без ожидания проверка бежала раньше обновления экрана).
- `waitFor(find.text(name))` — наш пост виден в отфильтрованном списке, то есть он действительно в избранном.

**Тест 3: информация о текущем пользователе**
```dart
await launchAndLogin(t, userEmail, userPass);
await t.tap(find.byIcon(Icons.person_outline));
await t.pumpAndSettle();
```
Входим и открываем экран профиля нажатием на иконку `person_outline`.
```dart
expect(find.text('Account'), findsOneWidget);
expect(find.text(userEmail), findsOneWidget);
expect(find.text(FirebaseAuth.instance.currentUser!.uid), findsOneWidget);
expect(find.text('password'), findsOneWidget);
```
- Заголовок экрана `Account`.
- Показан email, под которым вошли.
- Показан UID. Ожидаемое значение берётся у самого Firebase (`currentUser!.uid`), поэтому его не нужно хардкодить.
- Показан провайдер входа `password` (вход по email и паролю, а не через GitHub).

Замечание про вывод: в конце успешного прогона может появиться предупреждение `tap() ... would not hit test on the specified widget`. Это не ошибка: иконка сама нажатия не принимает, тап попадает в обёртку `IconButton`, и пост удаляется.

## Вопросы

1. **Unit-тест** — проверяет одну маленькую единицу кода (функцию, класс, BLoC) изолированно, без UI и сети. Быстрый, нужен чтобы ловить ошибки в логике и безопасно рефакторить.
2. **Widget-тест** — собирает один виджет или экран в тестовой среде Flutter, без эмулятора, и имитирует действия пользователя (`tap`, `enterText`, `drag`). Проверяет, что UI правильно показывает состояние и реагирует на ввод.
3. **Integration-тест** — запускает всё приложение целиком на устройстве или эмуляторе с реальными сервисами и проходит пользовательский сценарий. Проверяет, что части работают вместе (экраны, навигация, Firebase). Медленнее, но ближе всего к реальному использованию.
4. **Mockito** — библиотека для создания «заглушек» (моков) зависимостей. Позволяет задать, что вернёт зависимость (`when`), и проверить, как её вызывали (`verify`), поэтому тест не зависит от Firebase, сети и других внешних вещей.
