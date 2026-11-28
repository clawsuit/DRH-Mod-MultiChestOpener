package mods.multi_chest_opener;

import openfl.display.Graphics;
import openfl.filters.GlowFilter;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;

/**
 * The colours, the shapes and the labels the panel is drawn with.
 *
 * The palette is the game's own: dark wood for the body, bronze for the rim and gold for what is
 * looked at. Depth is made of flat layers, since a gradient fill would not compile in the batch this
 * mod ships in: a shadow under a raised plate, a hairline of light along its top, and a recess for
 * what is read rather than pressed.
 */
class Ui {
	// --- gold: borders, titles, the primary action ---
	public static inline final GOLD = 0xF3C64E;

	public static inline final GOLD_LIGHT = 0xFFE7A8;

	public static inline final GOLD_DARK = 0x8A6624;

	// --- wood: the plates the window is built from ---
	public static inline final PANEL = 0x1E1309;

	public static inline final PARCHMENT = 0x33200F;

	public static inline final RECESS = 0x140C06;

	public static inline final BRONZE = 0x5A3D18;

	public static inline final INK = 0x0B0703;

	/** What an unavailable control shows. */
	public static inline final DISABLED = 0x24170D;

	// --- text ---
	public static inline final TEXT = 0xFFF3D6;

	public static inline final DIM = 0xC8AC84;

	public static inline final FAINT = 0x8A7358;

	// --- state ---
	public static inline final GREEN = 0x8CE05E;

	public static inline final RED = 0xE8604A;

	public static inline final DANGER = 0xA83224;

	public static inline final DANGER_OVER = 0xD9583A;

	public static inline final ACCENT = 0xE8B23B;

	public static inline final ACCENT_OVER = 0xFFDC8C;

	/** The radius every plate shares, so the whole window reads as one piece. */
	public static inline final RADIUS = 10.0;

	/** One filter for every label: a new GlowFilter per field costs a render pass each. */
	static var glow:GlowFilter = null;

	static function inkGlow():GlowFilter {
		if (glow == null)
			glow = new GlowFilter(INK, 1, 4, 4, 4);
		return glow;
	}

	/** A label in a bold font, outlined as the game's texts are. */
	public static function text(size:Int, color:Int, width:Float, align:TextFormatAlign, wrap:Bool = false):TextField {
		var field = new TextField();
		field.width = width;
		field.height = size * (wrap ? 3.0 : 2.0);
		field.selectable = false;
		field.mouseEnabled = false;
		field.multiline = wrap;
		field.wordWrap = wrap;
		field.defaultTextFormat = new TextFormat("_sans", size, color, true, null, null, null, null, align);
		field.filters = [inkGlow()];
		return field;
	}

	public static function set(field:TextField, value:String):Void {
		if (field != null && field.text != value)
			field.text = value;
	}

	/**
	 * A raised plate: the shadow under it, the body, a hairline of light along its top edge and its
	 * border. `rim` draws the border, as a control that state has no use for a coloured one.
	 */
	public static function slab(g:Graphics, x:Float, y:Float, width:Float, height:Float, radius:Float, fill:Int, border:Int = -1,
			alpha:Float = 1, rim:Bool = true):Void {
		if (alpha > 0) {
			g.beginFill(INK, 0.45 * alpha);
			g.drawRoundRect(x + 1, y + 3, width, height, radius, radius);
			g.endFill();
			g.beginFill(fill, alpha);
			g.drawRoundRect(x, y, width, height, radius, radius);
			g.endFill();
			// One hairline of light along the top: a plate lit from above, without a gradient.
			g.beginFill(0xF7E3B8, 0.16 * alpha);
			g.drawRoundRect(x + 2, y + 1.5, width - 4, 1.5, 1, 1);
			g.endFill();
		}
		if (rim && border >= 0) {
			g.lineStyle(2, border, 1);
			g.drawRoundRect(x, y, width, height, radius, radius);
		}
	}

	/**
	 * A recess: what is read, not pressed. A flat dark plate inside its border, with nothing drawn
	 * over it: an inner band would read as a second box inside the first one.
	 */
	public static function recess(g:Graphics, x:Float, y:Float, width:Float, height:Float, radius:Float, border:Int = -1, fill:Int = 0x140C06):Void {
		g.beginFill(fill, 1);
		g.drawRoundRect(x, y, width, height, radius, radius);
		g.endFill();
		if (border >= 0) {
			g.lineStyle(2, border, 0.95);
			g.drawRoundRect(x, y, width, height, radius, radius);
		}
	}

	/** A small diamond, the ornament the game puts at the ends of a title. */
	public static function diamond(g:Graphics, x:Float, y:Float, size:Float, color:Int):Void {
		g.beginFill(color, 1);
		g.moveTo(x, y - size);
		g.lineTo(x + size, y);
		g.lineTo(x, y + size);
		g.lineTo(x - size, y);
		g.lineTo(x, y - size);
		g.endFill();
	}

	/** A rarity colour, or a pale one when it is too dark to read over the panel. */
	public static function readable(color:Int):Int {
		var red = (color >> 16) & 0xFF;
		var green = (color >> 8) & 0xFF;
		var blue = color & 0xFF;
		if (red + green + blue < 0x180)
			return TEXT;
		return color;
	}

	/** 12345 as "12.345". */
	public static function number(value:Float):String {
		var whole = Std.string(Std.int(value));
		var negative = whole.charAt(0) == "-";
		if (negative)
			whole = whole.substr(1);
		var out = "";
		var digits = 0;
		var i = whole.length - 1;
		while (i >= 0) {
			out = whole.charAt(i) + out;
			digits++;
			if (digits == 3 && i > 0) {
				out = "." + out;
				digits = 0;
			}
			i--;
		}
		return (negative ? "-" : "") + out;
	}
}
