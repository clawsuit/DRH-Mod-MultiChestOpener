package mods.multi_chest_opener;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.geom.Point;

/**
 * A slider from 1 to `max`: dragging the knob or clicking the bar picks a value. The travelled part
 * of the rail is filled in gold, so the amount picked reads at a glance.
 */
class Slider {
	static inline final HEIGHT = 14.0;

	static inline final KNOB = 26.0;

	public var root(default, null):Sprite;

	public var value:Int = 1;

	public var max:Int = 1;

	public var onChange:Null<Void->Void>;

	var width:Float;

	var rail:Shape;

	var fill:Shape;

	var knob:Shape;

	var hit:Sprite;

	var dragging:Bool = false;

	public function new(x:Float, y:Float, width:Float) {
		this.width = width;
		root = new Sprite();
		root.x = x;
		root.y = y;

		rail = new Shape();
		root.addChild(rail);

		fill = new Shape();
		root.addChild(fill);

		knob = new Shape();
		root.addChild(knob);

		hit = new Sprite();
		hit.graphics.beginFill(0x000000, 0.01);
		hit.graphics.drawRect(-14, -14, width + 28, HEIGHT + 28);
		hit.graphics.endFill();
		root.addChild(hit);
		hit.addEventListener(MouseEvent.MOUSE_DOWN, begin);

		draw();
	}

	public function setMax(limit:Int):Void {
		max = limit < 0 ? 0 : limit;
		if (max < 1)
			value = 0;
		else if (value < 1)
			value = 1;
		else if (value > max)
			value = max;
		draw();
	}

	public function setValue(amount:Int):Void {
		var wanted = amount;
		if (max < 1)
			wanted = 0;
		else if (wanted < 1)
			wanted = 1;
		else if (wanted > max)
			wanted = max;
		if (wanted == value)
			return;
		value = wanted;
		draw();
		if (onChange != null)
			onChange();
	}

	function begin(event:MouseEvent):Void {
		event.stopImmediatePropagation();
		if (max < 1)
			return;
		var stage = root.stage;
		dragging = true;
		if (stage != null) {
			stage.addEventListener(MouseEvent.MOUSE_MOVE, move);
			stage.addEventListener(MouseEvent.MOUSE_UP, end);
		}
		pick(event.stageX, event.stageY);
	}

	function move(event:MouseEvent):Void {
		if (dragging)
			pick(event.stageX, event.stageY);
	}

	function end(event:MouseEvent):Void {
		dragging = false;
		var stage = root.stage;
		if (stage != null) {
			stage.removeEventListener(MouseEvent.MOUSE_MOVE, move);
			stage.removeEventListener(MouseEvent.MOUSE_UP, end);
		}
	}

	/** The panel is closing while the knob may still be held: stop listening on the stage. */
	public function dispose():Void {
		if (dragging && root != null && root.stage != null) {
			root.stage.removeEventListener(MouseEvent.MOUSE_MOVE, move);
			root.stage.removeEventListener(MouseEvent.MOUSE_UP, end);
		}
		dragging = false;
		onChange = null;
	}

	function pick(stageX:Float, stageY:Float):Void {
		var stage = root.stage;
		if (stage == null)
			return;
		var point = root.globalToLocal(new Point(stageX, stageY));
		var ratio = point.x / width;
		if (ratio < 0)
			ratio = 0;
		if (ratio > 1)
			ratio = 1;
		var wanted = max <= 1 ? 1 : 1 + Std.int(Math.round(ratio * (max - 1)));
		if (wanted == value)
			return;
		value = wanted;
		draw();
		if (onChange != null)
			onChange();
	}

	function draw():Void {
		var off = max < 1;

		// The rail: a groove cut into the plate.
		var g = rail.graphics;
		g.clear();
		Ui.recess(g, -HEIGHT / 2, 0, width + HEIGHT, HEIGHT, HEIGHT / 2, off ? Ui.BRONZE : Ui.GOLD_DARK);

		var ratio = off ? 0 : (value - 1) / (max - 1 > 0 ? max - 1 : 1);
		if (max < 1)
			ratio = 0;
		var knobX = width * ratio;

		// The travelled part, in gold, with the same light band as every other plate.
		var f = fill.graphics;
		f.clear();
		if (!off && knobX > 1) {
			var w = knobX;
			f.beginFill(Ui.GOLD_DARK, 1);
			f.drawRoundRect(-HEIGHT / 2 + 2, 2, w, HEIGHT - 4, (HEIGHT - 4) / 2, (HEIGHT - 4) / 2);
			f.endFill();
			f.beginFill(Ui.GOLD, 0.55);
			f.drawRoundRect(-HEIGHT / 2 + 3, 3, w, (HEIGHT - 4) * 0.45, (HEIGHT - 4) / 2, (HEIGHT - 4) / 2);
			f.endFill();
		}

		// The knob: a gold disc in a dark ring, with a small hole in its middle.
		var k = knob.graphics;
		k.clear();
		k.lineStyle(2, Ui.INK, 0.9);
		k.beginFill(off ? Ui.DISABLED : Ui.GOLD_LIGHT, 1);
		k.drawCircle(0, HEIGHT / 2, KNOB / 2);
		k.endFill();
		k.lineStyle(2, off ? Ui.BRONZE : Ui.GOLD_DARK, 1);
		k.drawCircle(0, HEIGHT / 2, KNOB / 2 - 2);
		k.beginFill(off ? Ui.BRONZE : Ui.GOLD_DARK, 1);
		k.drawCircle(0, HEIGHT / 2, 2.5);
		k.endFill();
		knob.x = knobX;
	}
}