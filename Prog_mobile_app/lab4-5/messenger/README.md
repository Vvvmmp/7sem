# Лабораторная №14 — Анимации

Все анимации встроены в экран ленты ([FeedScreen](lib/screens/feed_screen.dart)): новых страниц и элементов нет, анимированы уже существующие виджеты. Вариант кривой: №5, `f(t) = 1 - (t - 1)⁴`.

## Задание 1. Минимум три Implicit-анимации

**Условие:** показать работу минимум трёх неявных анимаций.

**Где в коде:**
- `AnimatedContainer` (цвет и скругление кнопки «+») — [feed_bottom_bar.dart:73](lib/widgets/feed_bottom_bar.dart#L73)
- `AnimatedRotation` (иконка «+» превращается в «×») — [feed_bottom_bar.dart:93](lib/widgets/feed_bottom_bar.dart#L93)
- `AnimatedDefaultTextStyle` (вкладки Discover / Following) — [feed_screen.dart:41](lib/screens/feed_screen.dart#L41)

**Как работает:** при смене значения (`_open`, `_following`) виджет сам плавно «доезжает» от старого значения к новому. Контроллер не нужен. Нажмите «+» внизу или переключите вкладку Discover / Following.

## Задание 2. Кастомная кривая по варианту

**Условие:** создать кривую `f(t)` по варианту и назначить её одной из анимаций.

**Где в коде:**
- класс `_Variant5` — [feed_bottom_bar.dart:6](lib/widgets/feed_bottom_bar.dart#L6)
- назначение `curve: const _Variant5()` — [feed_bottom_bar.dart:75](lib/widgets/feed_bottom_bar.dart#L75)

**Как работает:** `Curve` превращает время `t` (0…1) в прогресс анимации. В `transformInternal` записана формула `1 - (t - 1)⁴`: кнопка «+» быстро стартует и плавно тормозит в конце.

## Задание 3. Действие по окончании анимации (onEnd)

**Условие:** добавить действие, которое запускается после завершения анимации.

**Где в коде:** `onEnd` у `AnimatedContainer` — [feed_bottom_bar.dart:76](lib/widgets/feed_bottom_bar.dart#L76)

**Как работает:** когда кнопка «+» закончила менять цвет и форму, вызывается `onEnd` и показывает SnackBar «Create menu opened / closed».

## Задание 4. TweenAnimationBuilder

**Условие:** показать несколько анимаций через `TweenAnimationBuilder`.

**Где в коде:**
- счётчик уведомлений «0 → 3» — [feed_screen.dart:232](lib/screens/feed_screen.dart#L232)
- появление каждого поста (прозрачность + сдвиг снизу) — [post_card.dart:14](lib/widgets/post_card.dart#L14)

**Как работает:** виджет сам запускает анимацию от `begin` до `end` (`Tween`) и на каждом кадре вызывает `builder` с текущим значением. Для счётчика это целое число, для поста — число 0…1, из которого считаются прозрачность и сдвиг.

## Задание 5. Минимум две Explicit-анимации

**Условие:** создать и показать минимум две явные анимации.

**Где в коде:**
- контроллеры `_bell` и `_enter` — [feed_screen.dart:28-29](lib/screens/feed_screen.dart#L28)
- качание колокольчика (`RotationTransition`, кривая `elasticOut`) — [feed_screen.dart:227](lib/screens/feed_screen.dart#L227). Повторяется по нажатию на плашку с уведомлениями ([feed_screen.dart:78](lib/screens/feed_screen.dart#L78)).
- появление списка постов (`FadeTransition` + `SlideTransition`) — [feed_screen.dart:151](lib/screens/feed_screen.dart#L151)

**Как работает:** `AnimationController` сам управляет временем (`forward`, `dispose`), а `*Transition`-виджеты перерисовывают только свой участок экрана при каждом кадре.

## Задание 6. Минимум две Staggered-анимации (≥ 5 ступеней, разные)

**Условие:** создать две разные ступенчатые анимации минимум из 5 шагов.

**Где в коде:**
- ряд сторис: 6 ступеней, плавное появление + выезд справа — [story_avatar_row.dart:43](lib/widgets/story_avatar_row.dart#L43)
- нижняя панель: 5 ступеней (4 иконки и кнопка «+»), «выпрыгивание» с увеличением (`ScaleTransition`, `easeOutBack`) — [feed_bottom_bar.dart:30](lib/widgets/feed_bottom_bar.dart#L30)

**Как работает:** один контроллер на всю анимацию. Каждый элемент берёт свой отрезок времени (`Interval`): у элемента с номером `i` он начинается чуть позже, чем у предыдущего. Поэтому элементы появляются по очереди. В сторис шаг 0.1, в нижней панели 0.12; сами эффекты разные.
