"""Generates original custom SVG icons, brand marks, vector illustrations,
app launcher/adaptive icons, splash assets, web favicons, and docs catalogs.
Zero emojis, zero external stock assets.
"""

from __future__ import annotations

import os
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
DS_ASSETS = ROOT / "packages" / "hostelmate_design_system" / "assets"
ICONS_DIR = DS_ASSETS / "icons"
LOGOS_DIR = DS_ASSETS / "logos"
ILLUST_DIR = DS_ASSETS / "illustrations"
EXPORT_DIR = DS_ASSETS / "generated_pngs"

for d in (ICONS_DIR, LOGOS_DIR, ILLUST_DIR, EXPORT_DIR):
    d.mkdir(parents=True, exist_ok=True)


def svg_wrap(body: str, size: int = 24, viewbox: str = "0 0 24 24") -> str:
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" '
        f'viewBox="{viewbox}" fill="none">\n{body}\n</svg>\n'
    )


# ---------------------------------------------------------------------------
# 1. Brand Marks (H-Building Mark matching Board 01 / 08)
# ---------------------------------------------------------------------------
HOSTELMATE_MARK_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48" fill="none">
  <path d="M24 4L6 15.5V41C6 42.1046 6.89543 43 8 43H17.5V28.5H30.5V43H40C41.1046 43 42 42.1046 42 41V15.5L24 4Z" fill="#00665B"/>
  <rect x="17.5" y="16" width="13" height="6.5" rx="1" fill="#FFFFFF"/>
  <rect x="10.5" y="19" width="3" height="3" rx="0.6" fill="#FFFFFF"/>
  <rect x="10.5" y="25" width="3" height="3" rx="0.6" fill="#FFFFFF"/>
  <rect x="10.5" y="31" width="3" height="3" rx="0.6" fill="#FFFFFF"/>
  <rect x="34.5" y="19" width="3" height="3" rx="0.6" fill="#FFFFFF"/>
  <rect x="34.5" y="25" width="3" height="3" rx="0.6" fill="#FFFFFF"/>
  <rect x="34.5" y="31" width="3" height="3" rx="0.6" fill="#FFFFFF"/>
</svg>
"""

HOSTELMATE_MARK_INVERSE_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48" fill="none">
  <path d="M24 4L6 15.5V41C6 42.1046 6.89543 43 8 43H17.5V28.5H30.5V43H40C41.1046 43 42 42.1046 42 41V15.5L24 4Z" fill="#FFFFFF"/>
  <rect x="17.5" y="16" width="13" height="6.5" rx="1" fill="#00665B"/>
  <rect x="10.5" y="19" width="3" height="3" rx="0.6" fill="#00665B"/>
  <rect x="10.5" y="25" width="3" height="3" rx="0.6" fill="#00665B"/>
  <rect x="10.5" y="31" width="3" height="3" rx="0.6" fill="#00665B"/>
  <rect x="34.5" y="19" width="3" height="3" rx="0.6" fill="#00665B"/>
  <rect x="34.5" y="25" width="3" height="3" rx="0.6" fill="#00665B"/>
  <rect x="34.5" y="31" width="3" height="3" rx="0.6" fill="#00665B"/>
</svg>
"""


# ---------------------------------------------------------------------------
# 2. Custom Line-Art & Empty-State Vector Illustrations
# ---------------------------------------------------------------------------
HOSTEL_LINE_ART_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="220" height="120" viewBox="0 0 220 120" fill="none">
  <g stroke="#FFFFFF" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round" opacity="0.88">
    <path d="M10 112H210"/>
    <rect x="52" y="28" width="68" height="84" rx="2"/>
    <path d="M52 28L86 14L120 28"/>
    <rect x="120" y="42" width="54" height="70" rx="2"/>
    <path d="M120 42L147 32L174 42"/>
    <rect x="64" y="40" width="10" height="12" rx="1"/>
    <rect x="81" y="40" width="10" height="12" rx="1"/>
    <rect x="98" y="40" width="10" height="12" rx="1"/>
    <rect x="64" y="60" width="10" height="12" rx="1"/>
    <rect x="81" y="60" width="10" height="12" rx="1"/>
    <rect x="98" y="60" width="10" height="12" rx="1"/>
    <rect x="64" y="80" width="10" height="12" rx="1"/>
    <rect x="98" y="80" width="10" height="12" rx="1"/>
    <path d="M80 112V94H92V112"/>
    <rect x="130" y="54" width="9" height="10" rx="1"/>
    <rect x="145" y="54" width="9" height="10" rx="1"/>
    <rect x="159" y="54" width="9" height="10" rx="1"/>
    <rect x="130" y="72" width="9" height="10" rx="1"/>
    <rect x="145" y="72" width="9" height="10" rx="1"/>
    <rect x="159" y="72" width="9" height="10" rx="1"/>
    <rect x="130" y="90" width="9" height="10" rx="1"/>
    <rect x="159" y="90" width="9" height="10" rx="1"/>
    <circle cx="30" cy="78" r="14"/>
    <path d="M30 92V112"/>
    <circle cx="192" cy="84" r="11"/>
    <path d="M192 95V112"/>
  </g>
</svg>
"""

COMMUNITY_LINE_ART_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="180" height="110" viewBox="0 0 180 110" fill="none">
  <g stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" opacity="0.9">
    <circle cx="54" cy="38" r="11"/>
    <path d="M34 86C34 71 43 62 54 62C65 62 74 71 74 86"/>
    <circle cx="94" cy="30" r="12"/>
    <path d="M72 86C72 69 82 58 94 58C106 58 116 69 116 86"/>
    <circle cx="134" cy="40" r="11"/>
    <path d="M114 86C114 71 123 62 134 62C145 62 154 71 154 86"/>
    <rect x="74" y="72" width="40" height="24" rx="3" fill="#00665B"/>
    <path d="M62 96H126"/>
  </g>
</svg>
"""

LAUNDRY_LINE_ART_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="88" height="88" viewBox="0 0 88 88" fill="none">
  <g stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round">
    <rect x="14" y="10" width="60" height="68" rx="8"/>
    <path d="M14 26H74"/>
    <circle cx="26" cy="18" r="2.2" fill="#FFFFFF"/>
    <circle cx="35" cy="18" r="2.2" fill="#FFFFFF"/>
    <path d="M52 18H64"/>
    <circle cx="44" cy="51" r="17"/>
    <path d="M30 51C34 46 39 46 44 51C49 56 54 56 58 51"/>
  </g>
</svg>
"""

EXPENSES_LINE_ART_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="96" height="72" viewBox="0 0 96 72" fill="none">
  <g stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" opacity="0.92">
    <path d="M46 10H82V62L76 57L70 62L64 57L58 62L52 57L46 62V10Z"/>
    <path d="M56 22H72M56 31H72M58 42H68M58 47H66M63 42C66 42 66 47 63 47L68 53"/>
    <ellipse cx="22" cy="48" rx="12" ry="5"/>
    <path d="M10 48V56C10 58.76 15.37 61 22 61C28.63 61 34 58.76 34 56V48"/>
    <path d="M10 40V48"/>
    <path d="M34 40V48"/>
    <ellipse cx="22" cy="40" rx="12" ry="5"/>
  </g>
</svg>
"""

VISITOR_BADGE_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96" fill="none">
  <circle cx="48" cy="48" r="44" fill="#E6F5F1"/>
  <rect x="24" y="30" width="48" height="38" rx="6" fill="#FFFFFF" stroke="#00665B" stroke-width="2.4"/>
  <path d="M42 22H54V30H42V22Z" fill="#E6F5F1" stroke="#00665B" stroke-width="2.2" stroke-linejoin="round"/>
  <circle cx="38" cy="46" r="5" stroke="#00665B" stroke-width="2.2"/>
  <path d="M30 60C30 55.5 33.6 53 38 53C42.4 53 46 55.5 46 60" stroke="#00665B" stroke-width="2.2" stroke-linecap="round"/>
  <path d="M52 44H64M52 51H64M52 58H60" stroke="#00665B" stroke-width="2.2" stroke-linecap="round"/>
</svg>
"""

EMPTY_LIST_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="112" height="112" viewBox="0 0 112 112" fill="none">
  <circle cx="56" cy="56" r="46" fill="#E6F5F1"/>
  <rect x="30" y="34" width="52" height="44" rx="8" fill="#FFFFFF" stroke="#00665B" stroke-width="2.2"/>
  <path d="M30 48H45L49 54H63L67 48H82" stroke="#00665B" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M44 26L48 30M68 26L64 30M56 22V28" stroke="#00665B" stroke-width="2" stroke-linecap="round"/>
</svg>
"""

EMPTY_INBOX_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="112" height="112" viewBox="0 0 112 112" fill="none">
  <circle cx="56" cy="56" r="46" fill="#E6F5F1"/>
  <rect x="28" y="36" width="56" height="40" rx="7" fill="#FFFFFF" stroke="#00665B" stroke-width="2.2"/>
  <path d="M29 40L56 59L83 40" stroke="#00665B" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
"""

EMPTY_MEAL_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="80" height="80" viewBox="0 0 80 80" fill="none">
  <rect width="80" height="80" rx="12" fill="#E6F5F1"/>
  <path d="M26 22V38C26 41.3 28.7 44 32 44V58M32 22V36M38 22V38C38 41.3 35.3 44 32 44" stroke="#00665B" stroke-width="2.2" stroke-linecap="round"/>
  <path d="M52 22V58M52 22C56.5 22 59 27 59 33C59 37.5 56 41 52 41" stroke="#00665B" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
"""

EMPTY_REPAIR_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="80" height="80" viewBox="0 0 80 80" fill="none">
  <rect width="80" height="80" rx="12" fill="#E6F5F1"/>
  <path d="M47 25C43 25 39.5 27.5 38.4 31.2L26 43.6C24.5 45.1 24.5 47.6 26 49.1L30.9 54C32.4 55.5 34.9 55.5 36.4 54L48.8 41.6C52.5 40.5 55 37 55 33C55 31.5 54.6 30.1 54 28.9L48.6 34.3L44.7 30.4L50.1 25C49.1 25 48.1 25 47 25Z" stroke="#00665B" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
"""

AVATAR_SILHOUETTE_SVG = """<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96" fill="none">
  <circle cx="48" cy="48" r="48" fill="#E6F5F1"/>
  <circle cx="48" cy="36" r="14" stroke="#00665B" stroke-width="2.8"/>
  <path d="M22 78C24.5 64 34.5 56 48 56C61.5 56 71.5 64 74 78" stroke="#00665B" stroke-width="2.8" stroke-linecap="round"/>
</svg>
"""

ILLUSTRATIONS = {
    "hostel_line_art.svg": HOSTEL_LINE_ART_SVG,
    "community_line_art.svg": COMMUNITY_LINE_ART_SVG,
    "laundry_line_art.svg": LAUNDRY_LINE_ART_SVG,
    "expenses_line_art.svg": EXPENSES_LINE_ART_SVG,
    "visitor_badge.svg": VISITOR_BADGE_SVG,
    "empty_list.svg": EMPTY_LIST_SVG,
    "empty_inbox.svg": EMPTY_INBOX_SVG,
    "empty_meal.svg": EMPTY_MEAL_SVG,
    "empty_repair.svg": EMPTY_REPAIR_SVG,
    "avatar_silhouette.svg": AVATAR_SILHOUETTE_SVG,
}


# ---------------------------------------------------------------------------
# 3. Complete Custom SVG Icon Registry (24x24, 1.75 stroke, rounded joins)
# ---------------------------------------------------------------------------
S = 'stroke="#00665B" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"'
F = 'fill="#00665B"'

ICONS: dict[str, str] = {
    # Navigation tabs (outline + active)
    "home": f'<path d="M3 10.5L12 3.5L21 10.5V20C21 20.55 20.55 21 20 21H15V14.5H9V21H4C3.45 21 3 20.55 3 20V10.5Z" {S}/>',
    "home_active": f'<path d="M3 10.5L12 3.5L21 10.5V20C21 20.55 20.55 21 20 21H15V14.5H9V21H4C3.45 21 3 20.55 3 20V10.5Z" {F}/>',
    "services": f'<rect x="3.5" y="3.5" width="7" height="7" rx="1.5" {S}/><rect x="13.5" y="3.5" width="7" height="7" rx="1.5" {S}/><rect x="3.5" y="13.5" width="7" height="7" rx="1.5" {S}/><rect x="13.5" y="13.5" width="7" height="7" rx="1.5" {S}/>',
    "services_active": f'<rect x="3.5" y="3.5" width="7" height="7" rx="1.5" {F}/><rect x="13.5" y="3.5" width="7" height="7" rx="1.5" {F}/><rect x="3.5" y="13.5" width="7" height="7" rx="1.5" {F}/><rect x="13.5" y="13.5" width="7" height="7" rx="1.5" {F}/>',
    "inbox": f'<rect x="3" y="5" width="18" height="14" rx="2.5" {S}/><path d="M4 7L12 13L20 7" {S}/>',
    "inbox_active": f'<path d="M5.5 5H18.5C19.88 5 21 6.12 21 7.5V16.5C21 17.88 19.88 19 18.5 19H5.5C4.12 19 3 17.88 3 16.5V7.5C3 6.12 4.12 5 5.5 5Z" {F}/><path d="M4.5 7.2L12 12.6L19.5 7.2" stroke="#FFFFFF" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round"/>',
    "profile": f'<circle cx="12" cy="8" r="3.5" {S}/><path d="M5 20C5.8 16.2 8.6 14 12 14C15.4 14 18.2 16.2 19 20" {S}/>',
    "profile_active": f'<circle cx="12" cy="8" r="3.8" {F}/><path d="M4.5 20.5C5.4 16.2 8.4 13.8 12 13.8C15.6 13.8 18.6 16.2 19.5 20.5H4.5Z" {F}/>',
    # Auth & input icons
    "mail": f'<rect x="3" y="5" width="18" height="14" rx="2.5" {S}/><path d="M4 7L12 13L20 7" {S}/>',
    "lock": f'<rect x="5" y="11" width="14" height="9.5" rx="2" {S}/><path d="M8 11V7.5C8 5.29 9.79 3.5 12 3.5C14.21 3.5 16 5.29 16 7.5V11" {S}/>',
    "eye": f'<path d="M2.5 12C4.6 7.8 8 5.8 12 5.8C16 5.8 19.4 7.8 21.5 12C19.4 16.2 16 18.2 12 18.2C8 18.2 4.6 16.2 2.5 12Z" {S}/><circle cx="12" cy="12" r="2.6" {S}/>',
    "eye_off": f'<path d="M3 3L21 21" {S}/><path d="M10.6 6C11.06 5.87 11.53 5.8 12 5.8C16 5.8 19.4 7.8 21.5 12C20.6 13.8 19.3 15.2 17.8 16.2M6.2 7.8C4.6 8.9 3.4 10.3 2.5 12C4.6 16.2 8 18.2 12 18.2C13.5 18.2 14.9 17.9 16.2 17.3" {S}/>',
    "qr_code": f'<rect x="3.5" y="3.5" width="6.5" height="6.5" rx="1" {S}/><rect x="14" y="3.5" width="6.5" height="6.5" rx="1" {S}/><rect x="3.5" y="14" width="6.5" height="6.5" rx="1" {S}/><path d="M14 14H17V17M17 20.5H20.5V17M14 20.5H14.5M20.5 14H20" {S}/>',
    "sign_out": f'<path d="M10 4H5.5C4.4 4 3.5 4.9 3.5 6V18C3.5 19.1 4.4 20 5.5 20H10" {S}/><path d="M15 8L19.5 12L15 16M9 12H19.5" {S}/>',
    # Core hostel services
    "leave": f'<rect x="3.5" y="5" width="17" height="15.5" rx="2" {S}/><path d="M7.5 3V6.5M16.5 3V6.5M3.5 9.5H20.5M9.5 14L11.5 16L15 12.5" {S}/>',
    "repair": f'<path d="M14.7 6.3a4.5 4.5 0 0 0-5.4 5.4L4.2 16.8a1.5 1.5 0 0 0 2.1 2.1l5.1-5.1a4.5 4.5 0 0 0 5.4-5.4l-2.6 2.6-2.1-2.1 2.6-2.6Z" {S}/>',
    "mess": f'<path d="M7 3.5V10.5C7 11.88 8.12 13 9.5 13V20.5M9.5 3.5V10M12 3.5V10.5C12 11.88 10.88 13 9.5 13" {S}/><path d="M16.5 3.5V20.5M16.5 3.5C18.5 3.5 19.5 5.8 19.5 8.5C19.5 10.7 18.2 12.2 16.5 12.2" {S}/>',
    "laundry": f'<rect x="4" y="3" width="16" height="18" rx="2.5" {S}/><path d="M4 7.5H20" {S}/><circle cx="12" cy="14" r="4.2" {S}/><path d="M8.5 14C9.7 12.8 11 12.8 12 14C13 15.2 14.3 15.2 15.5 14" {S}/>',
    "bed": f'<path d="M3 7V19M3 15H21V19M21 15V12C21 10.6 19.9 9.5 18.5 9.5H10.5V15" {S}/><circle cx="7" cy="11.5" r="1.75" {S}/>',
    "fees": f'<path d="M7 5H17M7 9.5H17M9.5 5C12.5 5 14 6.5 14 9C14 11.5 12.2 13 9.2 13H8L14.5 19.5" {S}/>',
    "visitor": f'<rect x="3" y="5" width="18" height="14" rx="2.5" {S}/><circle cx="8.5" cy="11" r="2" {S}/><path d="M5.5 16C6 14.4 7.1 13.8 8.5 13.8C9.9 13.8 11 14.4 11.5 16M13.5 10.5H18M13.5 14H17" {S}/>',
    "digital_id": f'<rect x="3" y="5" width="18" height="14" rx="2.5" {S}/><circle cx="8.5" cy="11" r="2" {S}/><path d="M5.5 16C6 14.4 7.1 13.8 8.5 13.8C9.9 13.8 11 14.4 11.5 16M13.5 10H18M13.5 13.5H18" {S}/>',
    "notice": f'<path d="M18 5.5V16.5L10 13.5H6C4.9 13.5 4 12.6 4 11.5V10.5C4 9.4 4.9 8.5 6 8.5H10L18 5.5Z" {S}/><path d="M7.5 13.5L9 19H11.5L10.5 13.5M20 9.5V12.5" {S}/>',
    "support": f'<path d="M4.5 12.5V11C4.5 6.86 7.86 3.5 12 3.5C16.14 3.5 19.5 6.86 19.5 11V12.5" {S}/><rect x="3.5" y="12" width="3.5" height="5.5" rx="1.5" {S}/><rect x="17" y="12" width="3.5" height="5.5" rx="1.5" {S}/><path d="M17 17.5C17 19.2 15.6 20.5 13.8 20.5H11.5" {S}/>',
    # Community icons
    "marketplace": f'<path d="M3.5 4.5H6L8.2 14.5H18.2L20.5 7.5H7" {S}/><circle cx="9.2" cy="18.2" r="1.3" {S}/><circle cx="17.2" cy="18.2" r="1.3" {S}/>',
    "lost_found": f'<circle cx="10.8" cy="10.8" r="6.3" {S}/><path d="M15.5 15.5L20 20" {S}/>',
    "expenses": f'<path d="M7 5H17M7 9.5H17M9.5 5C12.5 5 14 6.5 14 9C14 11.5 12.2 13 9.2 13H8L14.5 19.5" {S}/>',
    "posts": f'<path d="M4 5.5H20V16.5H8.5L4 20V5.5Z" {S}/>',
    "users": f'<circle cx="9" cy="8.5" r="3" {S}/><path d="M3.5 19C4.2 15.8 6.4 14 9 14C11.6 14 13.8 15.8 14.5 19" {S}/><circle cx="16.5" cy="9.5" r="2.3" {S}/><path d="M15.5 14.5C17.8 14.9 19.6 16.4 20.3 19" {S}/>',
    "polls": f'<path d="M5 19V12M12 19V5M19 19V9" {S}/>',
    "split_arrows": f'<path d="M6 5V10.5C6 12.2 7.3 13.5 9 13.5H15C16.7 13.5 18 12.2 18 10.5V5M12 13.5V20M9 17.5L12 20.5L15 17.5" {S}/>',
    # Repair issue categories
    "plumbing": f'<path d="M4 13.5H14C16.2 13.5 18 15.3 18 17.5V19H14V17.5C14 17 13.6 16.5 13 16.5H4V13.5Z" {S}/><path d="M9 13.5V9.5M6 9.5H12M16 7.5C16 7.5 18.5 10.3 18.5 11.8C18.5 13.2 17.4 14.2 16 14.2C14.6 14.2 13.5 13.2 13.5 11.8C13.5 10.3 16 7.5 16 7.5Z" {S}/>',
    "electrical": f'<path d="M13 3L5.5 13H12L11 21L18.5 11H12L13 3Z" {S}/>',
    "ac": f'<rect x="3" y="5" width="18" height="8.5" rx="2" {S}/><path d="M6 10.5H18M7.5 16.5C7.5 18 6.5 19 6.5 20M12 16.5C12 18 11 19 11 20M16.5 16.5C16.5 18 15.5 19 15.5 20" {S}/>',
    "fan": f'<circle cx="12" cy="12" r="2.2" {S}/><path d="M12 9.8C10.5 6.5 12 3.5 14.5 4.2C16.5 4.8 15.2 8.5 13.8 10.4M14.2 12C17.5 10.5 20.5 12 19.8 14.5C19.2 16.5 15.5 15.2 13.6 13.8M12 14.2C13.5 17.5 12 20.5 9.5 19.8C7.5 19.2 8.8 15.5 10.2 13.6M9.8 12C6.5 13.5 3.5 12 4.2 9.5C4.8 7.5 8.5 8.8 10.4 10.2" {S}/>',
    "furniture": f'<path d="M5.5 12V6.5C5.5 5.4 6.4 4.5 7.5 4.5H16.5C17.6 4.5 18.5 5.4 18.5 6.5V12M4 12H20V15.5H4V12ZM6 15.5V19.5M18 15.5V19.5" {S}/>',
    "more_dots": f'<circle cx="6" cy="12" r="1.4" {F}/><circle cx="12" cy="12" r="1.4" {F}/><circle cx="18" cy="12" r="1.4" {F}/>',
    # Kitchen & stock (NO food emoji!)
    "kitchen_hat": f'<path d="M7 16.5V19.5H17V16.5M6.5 16.5C4.6 16.1 3.5 14.3 4 12.2C4.4 10.6 5.8 9.5 7.4 9.5C8 6.8 9.9 5 12 5C14.1 5 16 6.8 16.6 9.5C18.2 9.5 19.6 10.6 20 12.2C20.5 14.3 19.4 16.1 17.5 16.5H6.5Z" {S}/>',
    "stock": f'<path d="M12 3.5L20 7.8V16.2L12 20.5L4 16.2V7.8L12 3.5Z" {S}/><path d="M4 7.8L12 12L20 7.8M12 12V20.5" {S}/>',
    "waste": f'<path d="M4.5 6.5H19.5M9.5 4H14.5M7 6.5L8 19.5H16L17 6.5M10.5 10.5V16M13.5 10.5V16" {S}/>',
    "grain": f'<path d="M12 20V5M12 8C9 8 7.5 6.5 7.5 4.5C9.5 4.5 11.5 6 12 8ZM12 12C9 12 7.5 10.5 7.5 8.5C9.5 8.5 11.5 10 12 12ZM12 8C15 8 16.5 6.5 16.5 4.5C14.5 4.5 12.5 6 12 8ZM12 12C15 12 16.5 10.5 16.5 8.5C14.5 8.5 12.5 10 12 12Z" {S}/>',
    "dairy": f'<path d="M9.5 3.5H14.5V6.5L16.5 9.5V19.5C16.5 20.1 16 20.5 15.5 20.5H8.5C8 20.5 7.5 20.1 7.5 19.5V9.5L9.5 6.5V3.5Z" {S}/><path d="M8 13.5H16" {S}/>',
    "produce": f'<path d="M12 7.5C9 7.5 6.5 9.8 6.5 13C6.5 17 9.5 20 12 20C14.5 20 17.5 17 17.5 13C17.5 9.8 15 7.5 12 7.5Z" {S}/><path d="M12 7.5C12 5.5 13.5 4 15.5 4" {S}/>',
    "oil": f'<path d="M10 3.5H14V6L16.5 8.5V19.5C16.5 20.1 16.1 20.5 15.5 20.5H8.5C7.9 20.5 7.5 20.1 7.5 19.5V8.5L10 6V3.5Z" {S}/><path d="M12 12.5C12 12.5 14 14.7 14 16C14 17.1 13.1 18 12 18C10.9 18 10 17.1 10 16C10 14.7 12 12.5 12 12.5Z" {S}/>',
    # Staff / Admin / General controls
    "building": f'<path d="M4.5 20.5V5.5C4.5 4.67 5.17 4 6 4H13C13.83 4 14.5 4.67 14.5 5.5V20.5M14.5 10H18.5C19.33 10 20 10.67 20 11.5V20.5M3 20.5H21M7.5 8H11.5M7.5 11.5H11.5M7.5 15H11.5" {S}/>',
    "shield": f'<path d="M12 3.5L19 6.5V11.8C19 16.2 16 19.4 12 20.8C8 19.4 5 16.2 5 11.8V6.5L12 3.5Z" {S}/><path d="M9.5 12L11.2 13.7L14.8 10" {S}/>',
    "settings": f'<circle cx="12" cy="12" r="3" {S}/><path d="M12 3.5V5.5M12 18.5V20.5M4.8 7.5L6.5 8.5M17.5 15.5L19.2 16.5M3.5 12H5.5M18.5 12H20.5M4.8 16.5L6.5 15.5M17.5 8.5L19.2 7.5" {S}/>',
    "bell": f'<path d="M6.5 16.5V10.5C6.5 7.46 8.96 5 12 5C15.04 5 17.5 7.46 17.5 10.5V16.5L19.5 18.5H4.5L6.5 16.5Z" {S}/><path d="M10.2 18.5C10.5 19.6 11.2 20.3 12 20.3C12.8 20.3 13.5 19.6 13.8 18.5" {S}/>',
    "phone": f'<path d="M6.5 4.5H9.5L11 8.5L8.8 10C9.8 12 12 14.2 14 15.2L15.5 13L19.5 14.5V17.5C19.5 18.6 18.6 19.5 17.5 19.5C10.6 19.1 4.9 13.4 4.5 6.5C4.5 5.4 5.4 4.5 6.5 4.5Z" {S}/>',
    "calendar": f'<rect x="3.5" y="5" width="17" height="15.5" rx="2" {S}/><path d="M7.5 3V6.5M16.5 3V6.5M3.5 9.5H20.5" {S}/>',
    "clock": f'<circle cx="12" cy="12" r="8.5" {S}/><path d="M12 7.5V12L15 14" {S}/>',
    "location": f'<path d="M12 20.5C12 20.5 18 14.8 18 10C18 6.69 15.31 4 12 4C8.69 4 6 6.69 6 10C6 14.8 12 20.5 12 20.5Z" {S}/><circle cx="12" cy="10" r="2.2" {S}/>',
    "camera": f'<path d="M4 8.5H7.2L8.8 6H15.2L16.8 8.5H20V18.5H4V8.5Z" {S}/><circle cx="12" cy="13.5" r="3" {S}/>',
    "plus": f'<path d="M12 5V19M5 12H19" {S}/>',
    "search": f'<circle cx="10.8" cy="10.8" r="6.3" {S}/><path d="M15.5 15.5L20 20" {S}/>',
    "filter": f'<path d="M4.5 7H19.5M7.5 12H16.5M10.5 17H13.5" {S}/>',
    "trash": f'<path d="M4.5 6.5H19.5M9.5 4H14.5M7 6.5L8 19.5H16L17 6.5" {S}/>',
    "edit": f'<path d="M15.5 4.5L19.5 8.5L8.5 19.5H4.5V15.5L15.5 4.5Z" {S}/>',
    "check_circle": f'<circle cx="12" cy="12" r="8.5" {S}/><path d="M8.5 12.2L10.8 14.5L15.5 9.8" {S}/>',
    "alert_triangle": f'<path d="M12 4L20.5 19H3.5L12 4Z" {S}/><path d="M12 10V13.8M12 16.5H12.01" {S}/>',
    "alert_circle": f'<circle cx="12" cy="12" r="8.5" {S}/><path d="M12 8.5V12.5M12 15.5H12.01" {S}/>',
    "info_circle": f'<circle cx="12" cy="12" r="8.5" {S}/><path d="M12 11V16M12 8.2H12.01" {S}/>',
    "emergency_siren": f'<path d="M7.5 17V12.5C7.5 10 9.5 8 12 8C14.5 8 16.5 10 16.5 12.5V17M5 17H19M4.5 20H19.5M12 3.5V5.5M5.5 6.5L7 8M18.5 6.5L17 8" {S}/>',
    "arrow_left": f'<path d="M19 12H5M11 6L5 12L11 18" {S}/>',
    "arrow_right": f'<path d="M5 12H19M13 6L19 12L13 18" {S}/>',
    "chevron_right": f'<path d="M9.5 6.5L15 12L9.5 17.5" {S}/>',
    "chevron_down": f'<path d="M6.5 9.5L12 15L17.5 9.5" {S}/>',
    "download": f'<path d="M12 4.5V15M7.5 10.5L12 15L16.5 10.5M5 19H19" {S}/>',
    "send": f'<path d="M20 4L10.5 13.5M20 4L14 20L10.5 13.5L4 10L20 4Z" {S}/>',
    "play": f'<path d="M7.5 5.5L18.5 12L7.5 18.5V5.5Z" {S}/>',
    "star": f'<path d="M12 3.8L14.5 8.9L20.1 9.7L16 13.7L17 19.3L12 16.7L7 19.3L8 13.7L3.9 9.7L9.5 8.9L12 3.8Z" {S}/>',
    "star_filled": f'<path d="M12 3.8L14.5 8.9L20.1 9.7L16 13.7L17 19.3L12 16.7L7 19.3L8 13.7L3.9 9.7L9.5 8.9L12 3.8Z" {F}/>',
    "heart": f'<path d="M12 19.5C12 19.5 4.5 14.5 4.5 9.2C4.5 6.8 6.4 5 8.7 5C10.2 5 11.4 5.8 12 7C12.6 5.8 13.8 5 15.3 5C17.6 5 19.5 6.8 19.5 9.2C19.5 14.5 12 19.5 12 19.5Z" {S}/>',
    "heart_filled": f'<path d="M12 19.5C12 19.5 4.5 14.5 4.5 9.2C4.5 6.8 6.4 5 8.7 5C10.2 5 11.4 5.8 12 7C12.6 5.8 13.8 5 15.3 5C17.6 5 19.5 6.8 19.5 9.2C19.5 14.5 12 19.5 12 19.5Z" {F}/>',
    "document": f'<path d="M6.5 3.5H14L18.5 8V20.5H6.5V3.5Z" {S}/><path d="M14 3.5V8H18.5M9.5 12H15.5M9.5 15.5H15.5" {S}/>',
    "history": f'<path d="M4.5 12A7.5 7.5 0 1 0 7 6.5M4.5 4.5V8H8M12 8V12L15 13.8" {S}/>',
    "close": f'<path d="M6 6L18 18M18 6L6 18" {S}/>',
    "check": f'<path d="M5 12.5L9.5 17L19 7.5" {S}/>',
}

for name, body in ICONS.items():
    (ICONS_DIR / f"{name}.svg").write_text(svg_wrap(body), encoding="utf-8")

(LOGOS_DIR / "hostelmate_mark.svg").write_text(HOSTELMATE_MARK_SVG, encoding="utf-8")
(LOGOS_DIR / "hostelmate_mark_inverse.svg").write_text(HOSTELMATE_MARK_INVERSE_SVG, encoding="utf-8")

for name, content in ILLUSTRATIONS.items():
    (ILLUST_DIR / name).write_text(content, encoding="utf-8")


# ---------------------------------------------------------------------------
# 4. Generate App Launcher, Adaptive Icons, Splash & Web Favicons (Pillow)
# ---------------------------------------------------------------------------
def draw_mark_png(size: int, bg_color: tuple[int, int, int, int], fg_color: tuple[int, int, int], win_color: tuple[int, int, int], padding_ratio: float = 0.16) -> Image.Image:
    scale = 4
    s = size * scale
    img = Image.new("RGBA", (s, s), bg_color)
    draw = ImageDraw.Draw(img)

    pad = s * padding_ratio
    w = s - 2 * pad
    # Map 48x48 coordinates into [pad, pad + w]
    def p(x: float, y: float) -> tuple[float, float]:
        return (pad + (x / 48.0) * w, pad + (y / 48.0) * w)

    # Outer house polygon (with H cutout bottom gap)
    poly = [
        p(24, 4),
        p(6, 15.5),
        p(6, 43),
        p(17.5, 43),
        p(17.5, 28.5),
        p(30.5, 28.5),
        p(30.5, 43),
        p(42, 43),
        p(42, 15.5),
    ]
    draw.polygon(poly, fill=fg_color)

    # H crossbar cutout above arch
    x1, y1 = p(17.5, 16)
    x2, y2 = p(30.5, 22.5)
    draw.rectangle([x1, y1, x2, y2], fill=win_color)

    # Windows on left & right wings
    for wx in (10.5, 34.5):
        for wy in (19, 25, 31):
            a1, b1 = p(wx, wy)
            a2, b2 = p(wx + 3, wy + 3)
            draw.rectangle([a1, b1, a2, b2], fill=win_color)

    return img.resize((size, size), Image.Resampling.LANCZOS)


TEAL = (0, 102, 91)
WHITE = (255, 255, 255)
WARM_BG = (250, 250, 250, 255)
TRANSPARENT = (0, 0, 0, 0)

# Web & PWA icons
draw_mark_png(32, WARM_BG, TEAL, WHITE, 0.08).save(EXPORT_DIR / "favicon.png")
draw_mark_png(192, WARM_BG, TEAL, WHITE, 0.14).save(EXPORT_DIR / "Icon-192.png")
draw_mark_png(512, WARM_BG, TEAL, WHITE, 0.14).save(EXPORT_DIR / "Icon-512.png")
draw_mark_png(192, (*TEAL, 255), WHITE, TEAL, 0.22).save(EXPORT_DIR / "Icon-maskable-192.png")
draw_mark_png(512, (*TEAL, 255), WHITE, TEAL, 0.22).save(EXPORT_DIR / "Icon-maskable-512.png")

# Android adaptive foreground (transparent) & launcher mipmap sizes
draw_mark_png(432, TRANSPARENT, TEAL, WHITE, 0.22).save(EXPORT_DIR / "ic_launcher_foreground.png")
draw_mark_png(48, WARM_BG, TEAL, WHITE, 0.14).save(EXPORT_DIR / "ic_launcher_mdpi.png")
draw_mark_png(72, WARM_BG, TEAL, WHITE, 0.14).save(EXPORT_DIR / "ic_launcher_hdpi.png")
draw_mark_png(96, WARM_BG, TEAL, WHITE, 0.14).save(EXPORT_DIR / "ic_launcher_xhdpi.png")
draw_mark_png(144, WARM_BG, TEAL, WHITE, 0.14).save(EXPORT_DIR / "ic_launcher_xxhdpi.png")
draw_mark_png(192, WARM_BG, TEAL, WHITE, 0.14).save(EXPORT_DIR / "ic_launcher_xxxhdpi.png")
draw_mark_png(512, TRANSPARENT, TEAL, WHITE, 0.16).save(EXPORT_DIR / "splash_logo.png")

# ---------------------------------------------------------------------------
# 5. Docs: Asset Catalog & License Inventory
# ---------------------------------------------------------------------------
asset_catalog = [
    "# HostelMate Visual Asset Catalog",
    "",
    "All icons, brand marks, vector line art, empty-state illustrations, launcher icons, and web favicons were generated specifically for HostelMate with zero stock photo placeholders, zero screenshot crops, and zero emojis.",
    "",
    "## Brand Logos",
    "- `packages/hostelmate_design_system/assets/logos/hostelmate_mark.svg` — Primary `#00665B` H-building icon",
    "- `packages/hostelmate_design_system/assets/logos/hostelmate_mark_inverse.svg` — White H-building icon for dark teal surfaces",
    "",
    "## Custom Illustrations",
    "- `packages/hostelmate_design_system/assets/illustrations/campus_welcome.jpg` — Original sunlit campus hostel architectural illustration (no embedded text)",
    *[f"- `packages/hostelmate_design_system/assets/illustrations/{name}`" for name in sorted(ILLUSTRATIONS)],
    "",
    f"## Custom Editable SVG Icons ({len(ICONS)} icons, 24x24 viewBox, 1.75px rounded strokes)",
    *[f"- `packages/hostelmate_design_system/assets/icons/{name}.svg`" for name in sorted(ICONS)],
    "",
    "## Generated Launcher, Adaptive, Splash & Web Icons",
    *[f"- `packages/hostelmate_design_system/assets/generated_pngs/{p.name}`" for p in sorted(EXPORT_DIR.glob("*.png"))],
    "",
]
(ROOT / "docs" / "asset-catalog.md").write_text("\n".join(asset_catalog), encoding="utf-8")

license_inv = """# HostelMate Third-Party Font & Asset License Inventory

| Asset / Font | Source | License | Bundled Path |
|---|---|---|---|
| Inter v4.0 Static Fonts (Regular 400, Medium 500, SemiBold 600, Bold 700) | rsms/inter v4.0 official release | SIL Open Font License 1.1 (`LICENSE.txt`) | `packages/hostelmate_design_system/assets/fonts/` |
| Campus Welcome Illustration (`campus_welcome.jpg`) | Original generated architectural artwork for HostelMate | Project-owned / MIT-compatible | `packages/hostelmate_design_system/assets/illustrations/campus_welcome.jpg` |
| Custom SVG Icon Registry (73 SVGs) | Original generated SVG paths (`tool/generate_assets.py`) | Project-owned | `packages/hostelmate_design_system/assets/icons/` |
| HostelMate Logos, Vector Line Art & Launcher PNGs | Original generated vector/raster assets (`tool/generate_assets.py`) | Project-owned | `packages/hostelmate_design_system/assets/{logos,illustrations,generated_pngs}/` |
"""
(ROOT / "docs" / "license-inventory.md").write_text(license_inv, encoding="utf-8")
print(f"Generated {len(ICONS)} SVG icons, {len(ILLUSTRATIONS)} illustrations, 2 logos, and PNG launcher/web icons.")
