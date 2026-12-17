// Icons and the welcome picture, the same drawings as the web app.
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

const _paths = {
  'home': 'M4 11l8-7 8 7v8a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 19zM9.5 20.5v-6h5v6',
  'calendar': 'M5 6h14a1 1 0 0 1 1 1v12a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 19V7a1 1 0 0 1 1-1zM4 10.5h16M8.5 3.5v4M15.5 3.5v4',
  'plus': 'M12 5v14M5 12h14',
  'logout': 'M14 4.5H6.5A1.5 1.5 0 0 0 5 6v12a1.5 1.5 0 0 0 1.5 1.5H14M10 12h10M16.5 8.5L20 12l-3.5 3.5',
  'arrow': 'M7 17L17 7M9 7h8v8',
  'spark': 'M12 3.5l1.9 5.6 5.6 1.9-5.6 1.9L12 18.5l-1.9-5.6L4.500 11l5.6-1.9zM19 16.500v4M17 18.500h4',
  'trash': 'M4.5 7h15M9.5 7V4.5h5V7M6.5 7l.8 12a1.5 1.5 0 0 0 1.5 1.5h6.4a1.5 1.5 0 0 0 1.5-1.5l.8-12M10 11v5.5M14 11v5.5',
  'bulb': 'M9.5 18h5M10.5 21h3M12 3a6 6 0 0 1 3.6 10.8c-.7.6-1.1 1.3-1.1 2.2h-5c0-.9-.4-1.6-1.1-2.2A6 6 0 0 1 12 3z',
  'globe': 'M12 3.5a8.5 8.5 0 1 1 0 17 8.5 8.5 0 0 1 0-17zM3.5 12h17M12 3.5c2.4 2.4 3.4 5.4 3.4 8.5s-1 6.1-3.4 8.5c-2.4-2.4-3.4-5.4-3.4-8.5s1-6.1 3.4-8.5z',
  'flag': 'M6 21V4.5h11.5L15 8.5l2.5 4H6',
  'send': 'M12 19V5.5M6 11.5l6-6 6 6',
  'camera': 'M4.5 8h3l1.5-2.5h6L16.5 8h3A1.5 1.5 0 0 1 21 9.5v8a1.5 1.5 0 0 1-1.5 1.5h-15A1.5 1.5 0 0 1 3 17.5v-8A1.5 1.5 0 0 1 4.5 8zM12 16.5a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7z',
  'check': 'M5 12.5l4.5 4.5L19 7.5',
  'moon': 'M20 14.2A8.3 8.3 0 1 1 9.8 4a6.8 6.8 0 0 0 10.2 10.2z',
  'lock': 'M8 10.5V8a4 4 0 0 1 8 0v2.5M6.5 10.5h11a1 1 0 0 1 1 1V19a1 1 0 0 1-1 1h-11a1 1 0 0 1-1-1v-7.5a1 1 0 0 1 1-1z',
  'bell': 'M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 2h-15zM10 21h4',
  'settings': 'M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06A1.65 1.65 0 0 0 4.68 15a1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06A1.65 1.65 0 0 0 9 4.68a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06A1.65 1.65 0 0 0 19.4 9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z',
  'eye': 'M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z',
  'eyeOff': 'M4 4l16 16M9.9 5.8A8.8 8.8 0 0 1 12 5.5c6 0 9.5 6.5 9.5 6.5a16 16 0 0 1-2.7 3.5M6.3 7.3A15.5 15.5 0 0 0 2.5 12S6 18.5 12 18.5a9 9 0 0 0 4.3-1.1M9.9 9.9a3 3 0 0 0 4.2 4.2',
  'edit': 'M4 20h4L19 9l-4-4L4 16zM13 7l4 4',
  'close': 'M6 6l12 12M18 6L6 18',
  'left': 'M14.5 6l-6 6 6 6',
  'right': 'M9.5 6l6 6-6 6',
  'mic': 'M12 3a3 3 0 0 1 3 3v5a3 3 0 0 1-6 0V6a3 3 0 0 1 3-3zM5 11a7 7 0 0 0 14 0M12 18v3',
};

class AppIcon extends StatelessWidget {
  const AppIcon(this.name, {super.key, this.size = 22, this.color});
  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.string(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000" '
        'stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="${_paths[name]}"/></svg>',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color ?? DefaultTextStyle.of(context).style.color!, BlendMode.srcIn),
      );
}

const sceneSvg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 520 380">
      <ellipse cx="262" cy="346" rx="220" ry="18" fill="#14171f" opacity="0.2" />

      <g>
        <g transform="rotate(9 412 130)">
          <rect x="352" y="72" width="126" height="122" rx="24" fill="#e6f9ab" />
          <path d="M352 106V96a24 24 0 0 1 24-24h78a24 24 0 0 1 24 24v10z" fill="#14171f" />
          <rect x="368" y="122" width="17" height="17" rx="6" fill="#14171f" opacity="0.16"/><rect x="393" y="122" width="17" height="17" rx="6" fill="#14171f" opacity="0.16"/><rect x="418" y="122" width="17" height="17" rx="6" fill="#14171f" opacity="0.16"/><rect x="443" y="122" width="17" height="17" rx="6" fill="#14171f" opacity="0.16"/><rect x="368" y="152" width="17" height="17" rx="6" fill="#14171f" opacity="0.16"/><rect x="393" y="152" width="17" height="17" rx="6" fill="#3366f6" opacity="1"/><rect x="418" y="152" width="17" height="17" rx="6" fill="#14171f" opacity="0.16"/><rect x="443" y="152" width="17" height="17" rx="6" fill="#14171f" opacity="0.16"/>
        </g>
      </g>

      <g>
        <circle cx="92" cy="122" r="46" fill="#fff" />
        <circle cx="92" cy="122" r="35" fill="#14171f" />
        <path d="M92 122V100" stroke="#e6f9ab" stroke-width="6" stroke-linecap="round" />
        <path d="M92 122V96" stroke="#fff" stroke-width="4" stroke-linecap="round" />
        <circle cx="92" cy="122" r="5" fill="#fff" />
      </g>

      <g transform="rotate(-4 250 200)">
        <rect x="156" y="62" width="196" height="268" rx="30" fill="#fff" />
        <rect x="212" y="46" width="84" height="34" rx="17" fill="#14171f" />
        <circle cx="192" cy="118" r="14" fill="#e6f9ab"/><path d="M186 118l5 5 9-10" fill="none" stroke="#14171f" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/><rect x="218" y="107" width="104" height="9" rx="4.5" fill="#14171f" opacity="0.3"/><rect x="218" y="122" width="62" height="7" rx="3.5" fill="#a3aebf" opacity="0.6"/><circle cx="192" cy="164" r="14" fill="#e6f9ab"/><path d="M186 164l5 5 9-10" fill="none" stroke="#14171f" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/><rect x="218" y="153" width="78" height="9" rx="4.5" fill="#14171f" opacity="0.3"/><rect x="218" y="168" width="92" height="7" rx="3.5" fill="#a3aebf" opacity="0.6"/><circle cx="192" cy="210" r="14" fill="#e6f9ab"/><path d="M186 210l5 5 9-10" fill="none" stroke="#14171f" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/><rect x="218" y="199" width="96" height="9" rx="4.5" fill="#14171f" opacity="0.3"/><rect x="218" y="214" width="50" height="7" rx="3.5" fill="#a3aebf" opacity="0.6"/><circle cx="192" cy="256" r="14" fill="#eceff5"/><rect x="218" y="245" width="88" height="9" rx="4.5" fill="#14171f" opacity="0.8"/><rect x="218" y="260" width="70" height="7" rx="3.5" fill="#a3aebf" opacity="0.6"/>
        <rect x="180" y="288" width="148" height="18" rx="9" fill="#eceff5" />
        <rect x="180" y="288" width="111" height="18" rx="9" fill="#3366f6" />
      </g>

      <g>
        <path d="M92 292C60 280 52 244 58 222c24 8 38 36 36 70z" fill="#8fc46b" />
        <path d="M94 292c32-12 42-44 36-72-26 10-40 38-36 72z" fill="#a9d67f" />
        <path d="M93 292c-10-30-6-62 2-84 12 24 14 56-2 84z" fill="#6fae52" />
      </g>
      <path d="M62 288h64l-8 48a12 12 0 0 1-12 10H82a12 12 0 0 1-12-10z" fill="#f2936f" />
      <rect x="56" y="282" width="76" height="16" rx="8" fill="#f7ad8f" />

      <path d="M440 334c40 0 44-42 24-60" fill="none" stroke="#14171f" stroke-width="14" stroke-linecap="round" />
      <path d="M356 346c0-64 18-92 46-92s46 28 46 92z" fill="#14171f" />
      <path d="M371 226l1-36 24 18zM433 226l-1-36-24 18z" fill="#14171f" stroke-linejoin="round" stroke="#14171f" stroke-width="6" />
      <circle cx="402" cy="234" r="37" fill="#14171f" />
      <g><circle cx="388" cy="233" r="6" fill="#e6f9ab" /><circle cx="416" cy="233" r="6" fill="#e6f9ab" /></g>
      <path d="M397 244h10l-5 6z" fill="#f2936f" />
      <path d="M402 250c0 6-8 7-10 3M402 250c0 6 8 7 10 3" fill="none" stroke="#fff" stroke-width="2" stroke-linecap="round" opacity="0.7" />
      <path d="M374 264c16 12 40 12 56 0" fill="none" stroke="#e6f9ab" stroke-width="7" stroke-linecap="round" />
      <ellipse cx="388" cy="343" rx="13" ry="8" fill="#14171f" /><ellipse cx="416" cy="343" rx="13" ry="8" fill="#14171f" />
    </svg>
''';
