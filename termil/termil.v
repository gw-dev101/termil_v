module termil
import os

// =========================================
// Constants
// =========================================

const esc = '\x1b['

// Named RGB palette
const named_colors = {
    'red':    RGB{255, 0, 0}
    'green':  RGB{0, 255, 0}
    'blue':   RGB{0, 0, 255}
    'yellow': RGB{255, 255, 0}
    'cyan':   RGB{0, 255, 255}
    'magenta':RGB{255, 0, 255}
    'white':  RGB{255, 255, 255}
    'black':  RGB{0, 0, 0}
    'gray':   RGB{128, 128, 128}
}

// =========================================
// RGB
// =========================================

pub struct RGB {
    r int
    g int
    b int
}

fn normalize_color(c RGB) RGB {
    return RGB{c.r, c.g, c.b}
}

// For named colors
fn color_from_name(name string) RGB {
    lower := name.to_lower()
    if lower in termil.named_colors {
        return termil.named_colors[lower]
    }
    return RGB{255, 255, 255}
}

// =========================================
// Style
// =========================================

pub struct Style {
    fg        ?RGB
    bg        ?RGB
    bold      bool
    italic    bool
    underline bool
}

pub const default_style = Style{}

// --- Style modifiers ---
type CorS = RGB | string
pub fn (s Style) with_fg(c CorS) Style {
    rgb := match c {
        string { color_from_name(c) }
        RGB    { normalize_color(c) }
    }
    return Style{fg: rgb, bg: s.bg, bold: s.bold, italic: s.italic, underline: s.underline}
}

pub fn (s Style) with_bg(c CorS) Style {
    rgb := match c {
        string { color_from_name(c) }
        RGB    { normalize_color(c) }
    }
    return Style{fg: s.fg, bg: rgb, bold: s.bold, italic: s.italic, underline: s.underline}
}

pub fn (s Style) with_bold(v bool) Style {
    return Style{fg: s.fg, bg: s.bg, bold: v, italic: s.italic, underline: s.underline}
}

pub fn (s Style) with_italic(v bool) Style {
    return Style{fg: s.fg, bg: s.bg, bold: s.bold, italic: v, underline: s.underline}
}

pub fn (s Style) with_underline(v bool) Style {
    return Style{fg: s.fg, bg: s.bg, bold: s.bold, italic: s.italic, underline: v}
}

fn (s Style) is_default() bool {
    return !s.bold && !s.italic && !s.underline && s.fg == none && s.bg == none
}

// Build SGR code without wrapping
pub fn (s Style) to_sgr() string {
    mut parts := []string{}

    if s.bold { parts << '1' }
    if s.italic { parts << '3' }
    if s.underline { parts << '4' }

    if fg := s.fg {
        parts << '38;2;${fg.r};${fg.g};${fg.b}'
    }
    if bg := s.bg {
        parts << '48;2;${bg.r};${bg.g};${bg.b}'
    }

    return parts.join(';')
}

pub fn (s Style) apply(text string, reset_after bool) string {
    sgr := s.to_sgr()
    if sgr.len == 0 {
        return text
    }
    if reset_after {
        return '${esc}${sgr}m${text}${esc}0m'
    }
    return '${esc}${sgr}m${text}'
}

// =========================================
// Functional compatibility (Python-like)
// =========================================

pub fn color(text string, c CorS) string {
    return default_style.with_fg(c).apply(text, true)
}

pub fn bg(text string, c CorS) string {
    return default_style.with_bg(c).apply(text, true)
}

pub fn bold(text string) string {
    return default_style.with_bold(true).apply(text, true)
}

pub fn italic(text string) string {
    return default_style.with_italic(true).apply(text, true)
}

pub fn underline(text string) string {
    return default_style.with_underline(true).apply(text, true)
}

pub fn reset() string {
    return '${esc}0m'
}

// =========================================
// Cursor and screen control
// =========================================

pub fn move(x int, y int) string {
    return '${esc}${y};${x}H'
}

pub fn up(n int) string    { return '${esc}${n}A' }
pub fn down(n int) string  { return '${esc}${n}B' }
pub fn right(n int) string { return '${esc}${n}C' }
pub fn left(n int) string  { return '${esc}${n}D' }

pub fn clear(full bool) string {
    if full {
        return '${esc}2J${esc}H'
    }
    return '${esc}K'
}

pub fn hide_cursor() string { return '${esc}?25l' }
pub fn show_cursor() string { return '${esc}?25h' }

// ==============
// Terminal Size
// ==============
fn get_env_int(var string) int {
	val := os.getenv_opt(var) or { '' }
	if val != '' {
		return val.int()
	}
	return 0
}
// Get terminal size (cols, rows)
pub fn get_terminal_size() (int, int) {
    // 1. Try environment variables
    cols := get_env_int('COLUMNS')
    rows := get_env_int('LINES')

    if cols > 0 && rows > 0 {
        return cols, rows
    }

    // 2. Try ioctl via stty
    result := os.execute('stty size 2>/dev/null')
    if result.exit_code == 0 && result.output.trim_space().contains(' ') {
        parts := result.output.trim_space().split(' ')
        if parts.len == 2 {
            return parts[1].int(), parts[0].int()
        }
    }
    // 3. Fallback
    return 80, 24
}

// =========================================
// Print helpers
// =========================================

pub fn printc(text string) {
    print(text)
}

pub fn printd(text string) {
    println(text)
}

// =========================================
// Demo
// =========================================

pub fn demo() {
    print(clear(true))
    print(move(10, 5))
    logo := default_style.with_fg(RGB{0, 200, 255}).with_bold(true)
    println(logo.apply('Termil+ (V version)', true))

    subtitle := default_style.with_bg('gray').with_italic(true)
    println(subtitle.apply(' Lightweight terminal tools ', true))

    println(color('Hello from termil.v!', 'green'))
}
pub fn main() {
	print(clear(true))
	print(move(10, 5))
	logo_style := default_style.with_fg(RGB{0, 200, 255}).with_bold(true)
	printc(logo_style.apply(" Termil+ (V version) ", true) + "\n\n")
 
	subtitle_style := default_style.with_bg("gray").with_italic(true)
	printc(subtitle_style.apply(" Lightweight terminal tools ",true) + "\n\n")

	printc(color(" Hello from termil.v! ", "green"))
}
