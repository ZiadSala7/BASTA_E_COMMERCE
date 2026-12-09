// Every main screen on several phone sizes, in the light and dark themes and
// with a larger font, scrolled from top to bottom:
//  - nothing may overflow (the yellow/black "OVERFLOWED" stripes);
//  - in dark mode every text and icon must be readable on what is behind it
//    (contrast >= 3:1, the WCAG minimum for large text and icons), so no dark
//    blue text or icons on the dark background.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_api.dart';
import '../helpers/fixtures.dart';
import '../helpers/test_app.dart';
import 'screens_resilience_test.dart' show screens;

const sizes = <String, Size>{
  'small phone 320x568': Size(320, 568),
  'phone 360x780': Size(360, 780),
  'large phone 412x915': Size(412, 915),
  'tablet 800x1280': Size(800, 1280),
};

void routeLiveData(FakeApi api) {
  api.routes({
    'GET api/banners': FakeReply.json(200, bannersBody()),
    'GET api/categories': FakeReply.json(200, categoriesBody()),
    'GET api/stores': FakeReply.json(200, storesBody()),
    'GET api/products/p1/reviews': FakeReply.json(200, reviewsBody()),
    'GET api/products/': FakeReply.json(200, productDetailBody()),
    'GET api/products': FakeReply.json(200, productsBody()),
    'GET api/carts': FakeReply.json(200, cartBody()),
    'GET api/favorites': FakeReply.json(200, emptyListBody()),
    'GET api/orders/me': FakeReply.json(200, ordersBody()),
    'GET api/orders/order-1': FakeReply.json(200, {
      'status': 'success',
      'data': ordersBody()['data'][0],
    }),
    'GET api/notifications/unread-count': FakeReply.json(200, {
      'status': 'success',
      'data': {'unreadCount': 1},
    }),
    'GET api/notifications': FakeReply.json(200, notificationsBody()),
    'GET api/coupons/my-coupons': FakeReply.json(200, emptyListBody()),
    'GET api/users/me': FakeReply.json(200, userBody()),
    'POST api/shipping/calculate': FakeReply.json(200, {
      'status': 'success',
      'data': {'city': 'Amman', 'shippingFee': 3.5},
    }),
  }, fallback: FakeReply.json(200, emptyListBody()));
}

// ---- contrast ---------------------------------------------------------------

double _channel(double c) =>
    c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color c) =>
    0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

double contrast(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

Color _over(Color top, Color bottom) => Color.alphaBlend(top, bottom);

/// The colour painted behind [element]: the nearest backgrounds, composited
/// until an opaque one (or the scaffold) is reached.
Color backgroundOf(Element element, Color fallback) {
  final layers = <Color>[];
  element.visitAncestorElements((ancestor) {
    final widget = ancestor.widget;
    Color? color;
    if (widget is Material && widget.type != MaterialType.transparency) {
      final theme = Theme.of(ancestor);
      color =
          widget.color ??
          (widget.type == MaterialType.card
              ? theme.cardColor
              : theme.canvasColor);
    } else if (widget is DecoratedBox) {
      final d = widget.decoration;
      if (d is BoxDecoration) {
        color = d.color ?? d.gradient?.colors.first;
      } else if (d is ShapeDecoration) {
        color = d.color ?? d.gradient?.colors.first;
      }
    } else if (widget is ColoredBox) {
      color = widget.color;
    } else if (widget is Ink) {
      final d = widget.decoration;
      if (d is BoxDecoration) color = d.color ?? d.gradient?.colors.first;
    }
    if (color != null && color.a > 0) {
      layers.add(color);
      if (color.a >= 0.95) return false;
    }
    return true;
  });
  var result = fallback;
  for (final layer in layers.reversed) {
    result = _over(layer, result);
  }
  return result;
}

final _framework = RegExp(
  r'^_(Focus|Actions|Selection|Effective|Gesture|Inherited|Scroll|Ink|Material|Render|Default|Pointer|Semantics|Overlay|Theater|Modal|Hero|Animated|Shortcuts|Localizations|Media|Router|Navigator|Raw|Button|Icon|Text|Tooltip|Widget|Keep|Sliver|Viewport|Positioned|Paint|Layout|Implicit|Single|Flex|Lazy|Build|Popup|Route|Restoration|Mouse|Listener|Stretch|Glow|Clamping|Bottom|App|Page|Card|Chip|List|Tab|Indexed|Expanded|Notification|Overscroll|Draggable|Elevation|Shape|Fade|Slide|Scale|Banner|Status|Decorated|Clip|Aligned|Opacity|Image|Constrained|Fitted|Center|Padding|Stack|Wrap|Container|Sized|Column|Row)',
);

/// The nearest widget names above [element], framework ones left out.
String _chain(Element element) {
  final names = <String>[];
  element.visitAncestorElements((a) {
    final n = a.widget.runtimeType.toString();
    if (!_framework.hasMatch(n) &&
        !const {
          'Padding',
          'Row',
          'Column',
          'Expanded',
          'Flexible',
          'SizedBox',
          'Container',
          'Align',
          'Center',
          'DecoratedBox',
          'ConstrainedBox',
          'Semantics',
          'MetaData',
          'Builder',
          'KeyedSubtree',
          'RepaintBoundary',
          'Listener',
          'MouseRegion',
          'GestureDetector',
          'InkWell',
          'Material',
          'AnimatedContainer',
          'Stack',
          'Positioned',
          'ClipRRect',
          'DefaultTextStyle',
          'IconTheme',
          'Flex',
          'SafeArea',
          'MediaQuery',
          'LimitedBox',
          'Offstage',
          'TickerMode',
          'NotificationListener',
          'Scrollable',
          'Viewport',
          'IgnorePointer',
          'AbsorbPointer',
          'RawGestureDetector',
          'CustomPaint',
          'PhysicalModel',
          'AnimatedDefaultTextStyle',
          'AnimatedPhysicalModel',
          'Ink',
          'InkResponse',
          'Actions',
          'Focus',
          'Shortcuts',
          'ListView',
          'SingleChildScrollView',
          'PrimaryScrollController',
          'Scaffold',
          'Opacity',
          'FractionalTranslation',
          'Transform',
        }.contains(n)) {
      names.add(n);
    }
    return names.length < 4;
  });
  return names.join(' < ');
}

bool _hidden(Element element) {
  var hidden = false;
  element.visitAncestorElements((a) {
    final w = a.widget;
    // Drawn over map tiles (light images), not over the dark background.
    if (w.runtimeType.toString() == 'FlutterMap') {
      hidden = true;
      return false;
    }
    if ((w is Opacity && w.opacity < 0.05) ||
        (w is Offstage && w.offstage) ||
        (w is Visibility && !w.visible)) {
      hidden = true;
      return false;
    }
    return true;
  });
  return hidden;
}

void collectLowContrast(WidgetTester tester, Set<String> out) {
  for (final element in find.byType(RichText).evaluate()) {
    if (_hidden(element)) continue;
    final rich = element.widget as RichText;
    final theme = Theme.of(element);
    final bg = backgroundOf(element, theme.scaffoldBackgroundColor);
    void check(InlineSpan span, Color? inherited) {
      if (span is! TextSpan) return;
      final color = span.style?.color ?? inherited;
      final text = span.text?.trim() ?? '';
      // Colours under 40% opacity are decorative or disabled on purpose
      // (WCAG exempts both), so only solid text and icons are checked.
      if (color != null && text.isNotEmpty && color.a >= 0.4) {
        final fg = _over(color, bg);
        final ratio = contrast(fg, bg);
        if (ratio < 3.0) {
          final isIcon =
              span.style?.fontFamily?.contains('Icons') == true ||
              (text.runes.length == 1 && text.runes.first > 0xE000);
          final label = isIcon
              ? 'icon U+${text.runes.first.toRadixString(16)}'
              : '"${text.length > 40 ? '${text.substring(0, 40)}…' : text}"';
          out.add(
            '$label color #${color.toARGB32().toRadixString(16)} on '
            '#${bg.toARGB32().toRadixString(16)} = ${ratio.toStringAsFixed(2)}'
            ' @ ${_chain(element)}',
          );
        }
      }
      span.children?.forEach((c) => check(c, color));
    }

    check(rich.text, null);
  }
}

/// Rows/columns whose children are larger than they are, with where they are.
void collectOverflowingFlex(WidgetTester tester, Set<String> out) {
  for (final flex in tester.allRenderObjects.whereType<RenderFlex>()) {
    if (!flex.hasSize) continue;
    var used = 0.0;
    var count = 0;
    var child = flex.firstChild;
    while (child != null) {
      if (child.hasSize) {
        used += flex.direction == Axis.horizontal
            ? child.size.width
            : child.size.height;
      }
      count++;
      child = flex.childAfter(child);
    }
    used += flex.spacing * math.max(0, count - 1);
    final available = flex.direction == Axis.horizontal
        ? flex.size.width
        : flex.size.height;
    if (used > available + 0.5) {
      final creator = flex.debugCreator;
      final where = creator is DebugCreator ? _chain(creator.element) : '?';
      out.add(
        '${flex.direction.name} overflow ${(used - available).toStringAsFixed(1)}px @ $where',
      );
    }
  }
}

// ---- scrolling ---------------------------------------------------------------

/// Scrolls every vertical scrollable to its end step by step, running
/// [onStep] after each frame so lazily built rows are laid out and checked.
Future<void> scrollThrough(WidgetTester tester, void Function() onStep) async {
  onStep();
  for (var step = 0; step < 40; step++) {
    var moved = false;
    for (final element in find.byType(Scrollable).evaluate()) {
      final state = (element as StatefulElement).state as ScrollableState;
      final position = state.position;
      if (position.axis != Axis.vertical || !position.hasContentDimensions) {
        continue;
      }
      if (position.pixels < position.maxScrollExtent - 1) {
        position.jumpTo(
          math.min(
            position.pixels + position.viewportDimension * 0.8,
            position.maxScrollExtent,
          ),
        );
        moved = true;
      }
    }
    if (!moved) break;
    await tester.pump(const Duration(milliseconds: 100));
    onStep();
  }
}

// ---- tests -------------------------------------------------------------------

Future<void> runCase(
  WidgetTester tester,
  Widget page, {
  required Size size,
  required ThemeMode mode,
  double textScale = 1.0,
}) async {
  final overflows = <String>{};
  final lowContrast = <String>{};
  final overflowAt = <String>{};
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    final message = details.exceptionAsString();
    if (message.contains('overflowed')) {
      final detail = details.toString();
      // The widget that overflowed and the app widgets that contain it.
      final creator = RegExp(r'creator: ([^\n]+)').firstMatch(detail)?.group(1);
      final appWidgets = (creator ?? '')
          .split('←')
          .map((n) => n.trim().split(RegExp(r'[\s(-]')).first)
          .where((n) => n.startsWith('_') && !_framework.hasMatch(n))
          .take(3)
          .join(' < ');
      overflows.add('${message.split('\n').first} @ $appWidgets');
    } else {
      previous?.call(details);
    }
  };
  try {
    await ignoringFontErrors(() async {
      final api = await setUpTestApp();
      routeLiveData(api);
      await pumpPage(
        tester,
        page,
        screen: size,
        themeMode: mode,
        textScale: textScale,
      );
      await settle(tester);
      await scrollThrough(tester, () {
        if (mode == ThemeMode.dark) collectLowContrast(tester, lowContrast);
        collectOverflowingFlex(tester, overflowAt);
      });
      await unmount(tester);
    });
  } finally {
    FlutterError.onError = previous;
  }
  expect(
    overflows,
    isEmpty,
    reason: 'overflow:\n${overflows.join('\n')}\n${overflowAt.join('\n')}',
  );
  expect(
    lowContrast,
    isEmpty,
    reason: 'unreadable in dark mode:\n${lowContrast.join('\n')}',
  );
}

void main() {
  setUpAll(loadRealFonts);

  for (final screen in screens.entries) {
    group('${screen.key} layout', () {
      for (final size in sizes.entries) {
        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          testWidgets('${size.key}, ${mode.name}', (tester) async {
            await runCase(tester, screen.value(), size: size.value, mode: mode);
          });
        }
      }
      testWidgets('phone 360x780, dark, font 130%', (tester) async {
        await runCase(
          tester,
          screen.value(),
          size: const Size(360, 780),
          mode: ThemeMode.dark,
          textScale: 1.3,
        );
      });
    });
  }
}
