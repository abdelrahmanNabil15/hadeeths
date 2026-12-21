import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The Ramadan bag, drawn as a vector: a green bag with gold straps and a clasp, and a Quran,
/// a lantern, prayer beads and a red scroll resting in its mouth. Original artwork, no photo.
class BagArt extends StatelessWidget {
  const BagArt({super.key, this.height = 200});

  final double height;

  /// The aspect of the drawing.
  static const aspect = 300 / 230;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: AspectRatio(aspectRatio: aspect, child: SvgPicture.string(_svg)),
      ),
    );
  }
}

const _svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 230">
  <defs>
    <linearGradient id="body" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#1F7A5A"/>
      <stop offset="1" stop-color="#0A3B2F"/>
    </linearGradient>
    <linearGradient id="gold" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#F2D88B"/>
      <stop offset="1" stop-color="#C8962F"/>
    </linearGradient>
    <linearGradient id="book" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#1D7557"/>
      <stop offset="1" stop-color="#0C4535"/>
    </linearGradient>
    <radialGradient id="glow" cx="0.5" cy="0.5" r="0.5">
      <stop offset="0" stop-color="#F6DE9B" stop-opacity="0.75"/>
      <stop offset="1" stop-color="#F6DE9B" stop-opacity="0"/>
    </radialGradient>
    <clipPath id="clipBody">
      <path d="M52 112 L248 112 L262 196 Q262 208 248 208 L52 208 Q38 208 38 196 Z"/>
    </clipPath>
  </defs>

  <ellipse cx="150" cy="216" rx="116" ry="8" fill="#000" opacity="0.14"/>

  <!-- glow behind the things in the bag -->
  <circle cx="150" cy="78" r="70" fill="url(#glow)"/>
  <circle cx="214" cy="58" r="17" fill="#F6E4B0" opacity="0.9"/>
  <path d="M219 48 a12 12 0 1 0 0 20 a9.5 9.5 0 1 1 0 -20 z" fill="url(#gold)"/>

  <!-- things in the bag -->
  <g transform="rotate(-12 112 82)">
    <rect x="86" y="30" width="58" height="76" rx="7" fill="url(#book)" stroke="#D2A53A" stroke-width="2"/>
    <rect x="92" y="36" width="46" height="64" rx="4" fill="none" stroke="#D2A53A" stroke-width="1" opacity="0.8"/>
    <path d="M115 52 l12 14 l-12 14 l-12 -14 z" fill="none" stroke="#E9C96F" stroke-width="2"/>
    <circle cx="115" cy="66" r="3.4" fill="#E9C96F"/>
  </g>
  <g>
    <rect x="150" y="26" width="3" height="12" fill="#C8962F"/>
    <path d="M137 48 L166 48 L172 58 L172 92 L131 92 L131 58 Z" fill="url(#gold)"/>
    <path d="M141 48 L141 92 M150 48 L150 92 M159 48 L159 92" stroke="#8A5E0D" stroke-width="1.2" opacity="0.55"/>
    <path d="M137 48 L150 36 L166 48 Z" fill="#B9791B"/>
    <rect x="130" y="90" width="43" height="5" rx="2" fill="#B9791B"/>
  </g>
  <g transform="rotate(14 184 78)">
    <rect x="174" y="40" width="22" height="66" rx="5" fill="#B6463B"/>
    <rect x="174" y="52" width="22" height="5" fill="#EAC970"/>
    <rect x="174" y="68" width="22" height="5" fill="#EAC970"/>
    <rect x="174" y="84" width="22" height="5" fill="#EAC970"/>
    <ellipse cx="185" cy="40" rx="11" ry="4" fill="#D56A5E"/>
  </g>

  <!-- the bag -->
  <path d="M52 112 L248 112 L262 196 Q262 208 248 208 L52 208 Q38 208 38 196 Z" fill="url(#body)"/>
  <g clip-path="url(#clipBody)" stroke="#E9C96F" stroke-width="1" opacity="0.28" fill="none">
    <path d="M30 124 L90 164 L30 204 M90 124 L150 164 L90 204 M150 124 L210 164 L150 204 M210 124 L270 164 L210 204"/>
    <path d="M90 124 L30 164 L90 204 M150 124 L90 164 L150 204 M210 124 L150 164 L210 204 M270 124 L210 164 L270 204"/>
    <circle cx="60" cy="164" r="9"/><circle cx="120" cy="164" r="9"/><circle cx="180" cy="164" r="9"/><circle cx="240" cy="164" r="9"/>
  </g>
  <ellipse cx="150" cy="112" rx="98" ry="14" fill="#06241D"/>
  <path d="M52 112 Q150 138 248 112" fill="none" stroke="url(#gold)" stroke-width="4" stroke-linecap="round"/>

  <!-- straps and clasp -->
  <rect x="88" y="118" width="14" height="90" fill="url(#gold)" opacity="0.95"/>
  <rect x="198" y="118" width="14" height="90" fill="url(#gold)" opacity="0.95"/>
  <path d="M91 118 L91 208 M99 118 L99 208 M201 118 L201 208 M209 118 L209 208" stroke="#8A5E0D" stroke-width="0.8" stroke-dasharray="3 3" opacity="0.6"/>
  <path d="M42 150 L258 150 L260 172 L40 172 Z" fill="url(#gold)"/>
  <path d="M43 154 L257 154 M43 168 L257 168" stroke="#8A5E0D" stroke-width="0.9" stroke-dasharray="4 3" opacity="0.55"/>
  <rect x="132" y="141" width="36" height="40" rx="10" fill="#0B3F33" stroke="#F2D88B" stroke-width="3.5"/>
  <rect x="146" y="150" width="8" height="22" rx="4" fill="#F2D88B"/>

  <!-- prayer beads draped over the bag -->
  <path d="M104 100 Q112 138 128 146" fill="none" stroke="#E9C96F" stroke-width="2" opacity="0.5"/>
  <g fill="#F2D88B" stroke="#B9791B" stroke-width="0.6">
    <circle cx="104" cy="98" r="3.6"/><circle cx="105" cy="108" r="3.6"/><circle cx="108" cy="118" r="3.6"/>
    <circle cx="112" cy="127" r="3.6"/><circle cx="118" cy="135" r="3.6"/><circle cx="125" cy="142" r="3.6"/>
    <circle cx="132" cy="146" r="4.6"/>
  </g>
</svg>
''';
