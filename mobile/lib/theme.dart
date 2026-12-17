// Colours and shared controls, taken from the web app's stylesheet.
import 'package:flutter/material.dart';

import 'art.dart';

const blue = Color(0xFF3366F6);
const lime = Color(0xFFE6F9AB);
const night = Color(0xFF14171F);
const grey = Color(0xFFA3AEBF);

class Palette {
  const Palette._(this.dark);
  factory Palette.of(BuildContext context) => Palette._(Theme.of(context).brightness == Brightness.dark);
  final bool dark;

  Color _pick(int light, int darkValue) => Color(dark ? darkValue : light);
  Color get ink => _pick(0xFF14171F, 0xFFEEF2FA);
  Color get muted => _pick(0xFF4D5566, 0xFFA9B4C8);
  Color get paper => _pick(0xFFFFFFFF, 0xFF1A2130);
  Color get mist => _pick(0xFFF1F3F7, 0xFF262F41);
  Color get line => _pick(0xFFE3E7EF, 0xFF3A465D);
  Color get glass => _pick(0x9EFFFFFF, 0x9928344C);
  Color get edge => _pick(0xD9FFFFFF, 0x1AFFFFFF);
  Color get link => _pick(0xFF2554DC, 0xFF93B4FF);
  Color get danger => _pick(0xFFB4321C, 0xFFFF917A);
  Color get solid => _pick(0xFF14171F, 0xFFEEF2FA);
  Color get onSolid => _pick(0xFFFFFFFF, 0xFF14171F);
  Color get skyTop => _pick(0xFF9FD8F8, 0xFF16294A);
  Color get skyEnd => _pick(0xFFF0FAFF, 0xFF0A0F1A);
  Color get field => _pick(0xFF14171F, 0xFF04070D);
  Color get calendar => _pick(0xD1E6F9AB, 0x8C465624);
}

Color priorityDot(String p) => Color(switch (p) { 'high' => 0xFFF0805C, 'medium' => 0xFFF2B632, _ => 0xFF5B8CFF });
Color priorityInk(String p, Palette c) => Color(switch (p) {
      'high' => c.dark ? 0xFFFFB09A : 0xFF96290F,
      'medium' => c.dark ? 0xFFF5D08A : 0xFF6F4700,
      _ => c.dark ? 0xFFADC5FF : 0xFF2345A8,
    });

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final ink = Color(dark ? 0xFFEEF2FA : 0xFF14171F);
  final paper = Color(dark ? 0xFF1A2130 : 0xFFFFFFFF);
  final mist = Color(dark ? 0xFF262F41 : 0xFFF1F3F7);
  OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: 1.5),
      );
  return ThemeData(
    brightness: brightness,
    fontFamily: 'Figtree',
    colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: brightness)
        .copyWith(primary: blue, onPrimary: Colors.white, surface: paper, onSurface: ink),
    scaffoldBackgroundColor: Colors.transparent,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: mist,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      enabledBorder: border(Colors.transparent),
      border: border(Colors.transparent),
      focusedBorder: border(blue),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: paper, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// The soft sky behind every signed-in screen.
class Sky extends StatelessWidget {
  const Sky({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [c.skyTop, c.skyEnd]),
      ),
      child: child,
    );
  }
}

/// A frosted card.
class Glass extends StatelessWidget {
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.radius = 28, this.color, this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Material(
      color: color ?? c.glass,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: BorderSide(color: c.edge)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

/// A rounded button, optionally with an icon.
class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.onTap, this.color, this.textColor, this.icon, this.height = 46, this.wide = false});
  final String label;
  final VoidCallback? onTap;
  final Color? color;
  final Color? textColor;
  final String? icon;
  final double height;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final background = color ?? c.mist;
    final foreground = textColor ?? (color == lime ? night : color == blue ? Colors.white : c.ink);
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: background,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: height,
            width: wide ? double.infinity : null,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[AppIcon(icon!, size: 18, color: foreground), const SizedBox(width: 8)],
                Text(label, style: TextStyle(color: foreground, fontWeight: FontWeight.w600, fontSize: 15)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A round button that holds one icon.
class RoundButton extends StatelessWidget {
  const RoundButton(this.icon, {super.key, required this.label, this.onTap, this.color, this.iconColor, this.size = 46});
  final String icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;
  final Color? iconColor;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        child: Material(
          color: color ?? Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Center(child: AppIcon(icon, color: iconColor ?? (color == lime ? night : color == blue ? Colors.white : null))),
            ),
          ),
        ),
      );
}

/// A labelled form field.
class Labelled extends StatelessWidget {
  const Labelled(this.label, this.child, {super.key, this.action});
  final String label;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14))),
            ?action,
          ]),
          const SizedBox(height: 6),
          child,
          const SizedBox(height: 14),
        ],
      );
}

/// A bottom sheet with a close button, used for every pop-up panel.
Future<T?> showPanel<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(22, 18, 22, 26), child: child),
      ),
    );

class PanelTitle extends StatelessWidget {
  const PanelTitle(this.title, {super.key, this.small});
  final String title;
  final String? small;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (small != null) Text(small!, style: TextStyle(fontSize: 13, color: Palette.of(context).muted)),
                Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, height: 1.2)),
              ]),
            ),
            RoundButton('close', label: 'Close', onTap: () => Navigator.pop(context)),
          ],
        ),
      );
}

Future<bool> confirm(BuildContext context, String title, String text, String action) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title, textAlign: TextAlign.center),
        content: Text(text, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          Pill('Cancel', onTap: () => Navigator.pop(context, false)),
          Pill(action, color: const Color(0xFFB4321C), textColor: Colors.white, onTap: () => Navigator.pop(context, true)),
        ],
      ),
    ) ==
    true;
