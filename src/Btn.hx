package mods.multi_chest_opener;

import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/**
 * A button of the window: a raised plate that sinks when pressed, so the whole window reads as wood
 * and metal. It swallows its click so nothing under it fires.
 */
class Btn {
	public var root(default, null):Sprite;

	public var label(default, null):TextField;

	public var enabled:Bool = true;

	/** A destructive action: red instead of gold. */
	public var danger:Bool = false;

	var action:Null<Void->Void>;

	var width:Float;

	var height:Float;

	var accent:Bool;

	var over:Bool = false;

	var down:Bool = false;

	public function new(text:String, width:Float, height:Float, accent:Bool, action:Void->Void) {
		this.width = width;
		this.height = height;
		this.accent = accent;
		this.action = action;
		root = new Sprite();
		root.buttonMode = true;
		label = Ui.text(accent ? 18 : 15, Ui.TEXT, width, TextFormatAlign.CENTER);
		root.addChild(label);
		root.addEventListener(MouseEvent.MOUSE_DOWN, press);
		root.addEventListener(MouseEvent.CLICK, click);
		root.addEventListener(MouseEvent.ROLL_OVER, enter);
		root.addEventListener(MouseEvent.ROLL_OUT, leave);
		setText(text);
		layoutLabel();
		paint();
	}

	static function swallow(event:MouseEvent):Void {
		event.stopImmediatePropagation();
	}

	function press(event:MouseEvent):Void {
		swallow(event);
		down = true;
		paint();
	}

	function enter(event:MouseEvent):Void {
		over = true;
		paint();
	}

	function leave(event:MouseEvent):Void {
		over = false;
		down = false;
		paint();
	}

	function click(event:MouseEvent):Void {
		swallow(event);
		down = false;
		paint();
		if (enabled && action != null)
			action();
	}

	public function setText(value:String):Void {
		Ui.set(label, value);
		layoutLabel();
	}

	public function setEnabled(value:Bool):Void {
		if (enabled == value)
			return;
		enabled = value;
		root.buttonMode = value;
		label.textColor = labelColor();
		paint();
	}

	public function setDanger(value:Bool):Void {
		if (danger == value)
			return;
		danger = value;
		label.textColor = labelColor();
		paint();
	}

	/** The label sits on the plate's middle, a breath lower when the button is held down. */
	function layoutLabel():Void {
		label.y = (height - label.height) / 2 + (down ? 2 : 0);
	}

	function labelColor():Int {
		if (!enabled)
			return Ui.FAINT;
		return Ui.TEXT;
	}

	function paint():Void {
		var g = root.graphics;
		g.clear();
		if (!enabled) {
			// Flat and quiet: nothing to press.
			g.beginFill(Ui.DISABLED, 1);
			g.drawRoundRect(0, 0, width, height, Ui.RADIUS, Ui.RADIUS);
			g.endFill();
			g.lineStyle(2, Ui.BRONZE, 0.55);
			g.drawRoundRect(0, 0, width, height, Ui.RADIUS, Ui.RADIUS);
			return;
		}
		var fill = fill();
		var top = down ? 1 : 0;
		if (!down) {
			Ui.slab(g, 0, 0, width, height, Ui.RADIUS, fill, border());
			return;
		}
		// Held: the plate goes in, its light band moves to the bottom.
		g.beginFill(fill, 1);
		g.drawRoundRect(0, top + 2, width, height - 2, Ui.RADIUS, Ui.RADIUS);
		g.endFill();
		g.lineStyle(2, border(), 1);
		g.drawRoundRect(0, top + 2, width, height - 2, Ui.RADIUS, Ui.RADIUS);
	}

	function border():Int {
		if (danger)
			return Ui.INK;
		if (accent)
			return Ui.GOLD_LIGHT;
		return over ? Ui.GOLD : Ui.GOLD_DARK;
	}

	function fill():Int {
		if (danger)
			return over ? Ui.DANGER_OVER : Ui.DANGER;
		if (accent)
			return over ? Ui.ACCENT_OVER : Ui.ACCENT;
		return over ? 0x3E2814 : Ui.PARCHMENT;
	}
}

