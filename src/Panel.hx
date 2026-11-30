package mods.multi_chest_opener;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.events.MouseEvent;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import openfl.text.TextField;
import openfl.text.TextFormatAlign;

/**
 * The chest window, drawn in the game's browns and golds: the amount to open or abandon, the run's
 * progress, and the loot as a grid of the items' own icons. Its words come from `Strings`.
 *
 * The window is a plate of dark wood under a gold rim: a title banner, one row of chips for what the
 * account holds, the amount picked as a large numeral, the cost in a recess, and one gold action. It
 * is laid out dense on purpose: the rows follow each other without a stretch of empty wood.
 */
class Panel {
	static inline final W = 700.0;

	static inline final H = 490.0;

	/** The loot grid: cells of a slot with its icon, and its name under it. */
	static inline final COLS = 4;

	static inline final ROWS = 3;

	static inline final CELL_W = 128.0;

	static inline final CELL_H = 100.0;

	static inline final GAP = 10.0;

	static inline final SLOT = 74.0;

	/** The card shown when the cursor rests on a loot cell. */
	static inline final TIP_W = 280.0;

	// --- the picker's rows, from the top of the window down ---
	static inline final NAME_Y = 66.0;

	static inline final CHIPS_Y = 100.0;

	static inline final CHIP_H = 40.0;

	static inline final CHIP_GAP = 10.0;

	static inline final CHIP_MARGIN = 24.0;

	static inline final AMOUNT_Y = 150.0;

	static inline final AMOUNT_H = 44.0;

	static inline final CAP_Y = 196.0;

	static inline final STEPS_Y = 220.0;

	static inline final SLIDER_Y = 236.0;

	static inline final RAIL_X = 90.0;

	static inline final RAIL_W = 520.0;

	static inline final LABEL_Y = 256.0;

	static inline final COST_Y = 276.0;

	static inline final NOTE_Y = 312.0;

	static inline final CONTROLS_Y = 352.0;

	static inline final FOOT_Y = 412.0;

	public var onOpen:Null<Int->Void>;

	public var onAbandon:Null<Int->Void>;



	public var onClose:Null<Void->Void>;

	public var onStop:Null<Void->Void>;

	public var onGame:Null<Void->Void>;

	public var onLanguage:Null<Void->Void>;

	var holder:Sprite;

	var backdrop:Sprite;

	var window:Sprite;

	var titleBanner:Shape;

	var title:TextField;

	var closeBg:Shape;

	var langBg:Shape;

	var langLabel:TextField;

	var pick:Sprite;

	var busy:Sprite;

	var lootView:Sprite;

	var chestName:TextField;

	var chips:Shape;

	var chip1Title:TextField;

	var chip1Value:TextField;

	var chip2Title:TextField;

	var chip2Value:TextField;

	var chip3Title:TextField;

	var chip3Value:TextField;

	var amount:TextField;

	var amountCaption:TextField;

	var slider:Slider;

	var minusBtn:Btn;

	var plusBtn:Btn;

	var minLabel:TextField;

	var maxLabel:TextField;

	var costBg:Shape;

	var cost:TextField;

	var note:TextField;

	var gameBtn:Btn;



	var cancelBtn:Btn;

	var openBtn:Btn;

	var busyTitle:TextField;

	var busyCount:TextField;

	var busyInfo:TextField;

	var bar:Shape;

	var stopBtn:Btn;

	var lootInfo:TextField;

	var pageLabel:TextField;

	var pageDots:Shape;

	var grid:Sprite;

	var prev:Btn;

	var next:Btn;

	var okBtn:Btn;

	var cells:Array<Sprite> = [];

	var tip:Sprite;

	var loot:Array<Loot> = [];

	var page:Int = 0;

	var pages:Int = 1;

	/** 0 the picker, 1 the run, 2 the loot. */
	var mode:Int = 0;

	var pName:String = "";

	var pColor:Int = 0xFFFFFF;

	var pAvailable:Int = 0;

	var pKeys:Int = 0;

	var pGold:Float = 0;

	var pPrice:Float = 0;

	var pMax:Int = 1;

	var pValue:Int = 1;



	var pAbandon:Bool = false;

	/** Whether this kind of chest is opened with a key: the item boxes are not. */
	var pNeedsKey:Bool = true;

	/** What the account cannot take from this chest, said in red. */
	var pWarning:String = null;

	/** The item the account is one short of to fill a stack. */
	var pHint:String = null;

	var awaitConfirm:Bool = false;

	var confirmSpend:Float = 0;

	var bOpened:Int = 0;

	var bTotal:Int = 0;

	var bKeys:Int = 0;

	var bGold:Float = 0;

	var bAbandon:Bool = false;

	var lOpened:Int = 0;

	var lMessage:String;

	var lOk:Bool = true;

	var lAbandon:Bool = false;

	var scale:Float = 1;

	var viewWidth:Float = 0;

	var viewHeight:Float = 0;

	/** The overlay this panel draws in: its own coordinates are the ones the drawing uses. */
	var overlay:Sprite;

	/** The whole screen, in the overlay's coordinates. */
	var area:Rectangle;

	var shown:Bool = false;

	public function new(overlay:Sprite, width:Float, height:Float) {
		this.overlay = overlay;
		viewWidth = width;
		viewHeight = height;
		refreshArea();
		fitScale();

		holder = new Sprite();
		backdrop = new Sprite();
		drawBackdrop();
		holder.addChild(backdrop);

		window = newWindow();
		buildWindow();

		holder.addEventListener(MouseEvent.MOUSE_DOWN, swallow);
		holder.addEventListener(MouseEvent.CLICK, swallow);
		backdrop.addEventListener(MouseEvent.MOUSE_DOWN, swallow);
		backdrop.addEventListener(MouseEvent.CLICK, swallow);

		overlay.addChild(holder);
		shown = true;
		show(pick);
	}

	/**
	 * The screen in the overlay's own coordinates: the game's 16:9 view. The stage is measured and
	 * clamped to 16:9, so at 16:9 this is the same rectangle as `viewWidth`/`viewHeight`, while at
	 * other window ratios the black bars are left out. The API view is only the fallback.
	 */
	function refreshArea():Void {
		area = null;
		var stage = overlay == null ? null : overlay.stage;
		if (stage != null && stage.stageWidth > 1 && stage.stageHeight > 1) {
			try {
				var topLeft = overlay.globalToLocal(new Point(0, 0));
				var bottomRight = overlay.globalToLocal(new Point(stage.stageWidth, stage.stageHeight));
				var width = bottomRight.x - topLeft.x;
				var height = bottomRight.y - topLeft.y;
				if (width > 1 && height > 1) {
					var x = topLeft.x;
					var y = topLeft.y;
					var target = 16.0 / 9.0;
					if (width / height > target) {
						var clipped = height * target;
						x += (width - clipped) / 2;
						width = clipped;
					} else if (width / height < target) {
						var clipped = width / target;
						y += (height - clipped) / 2;
						height = clipped;
					}
					area = new Rectangle(x, y, width, height);
					viewWidth = width;
					viewHeight = height;
				}
			} catch (error:Dynamic) {}
		}
		if (area == null && viewWidth > 1 && viewHeight > 1)
			area = new Rectangle(0, 0, viewWidth, viewHeight);
		if (area == null)
			area = new Rectangle(0, 0, viewWidth <= 0 ? W : viewWidth, viewHeight <= 0 ? H : viewHeight);
		Log.write("panel area=" + area.width + "x" + area.height + " @" + area.x + "," + area.y);
	}

	/** The window shrinks to fit the screen, never below the smallest size it stays readable at. */
	function fitScale():Void {
		scale = 1.0;
		var fitX = area.width * 0.9 / W;
		var fitY = area.height * 0.88 / H;
		if (fitX < scale)
			scale = fitX;
		if (fitY < scale)
			scale = fitY;
		if (scale < 0.6)
			scale = 0.6;
	}

	/** The dim layer over the whole screen, with a soft pool of shadow under the window. */
	function drawBackdrop():Void {
		var g = backdrop.graphics;
		g.clear();
		g.beginFill(0x000000, 0.62);
		g.drawRect(area.x, area.y, area.width, area.height);
		g.endFill();
		var cx = area.x + area.width / 2;
		var cy = area.y + area.height / 2;
		var w = W * scale;
		var h = H * scale;
		var i = 3;
		while (i >= 1) {
			var grow = i * 22;
			g.beginFill(0x000000, 0.05);
			g.drawRoundRect(cx - w / 2 - grow, cy - h / 2 - grow, w + grow * 2, h + grow * 2, 22 + grow, 22 + grow);
			g.endFill();
			i--;
		}
	}

	/** Re-reads the screen and puts the window back in its middle: the stage may arrive later. */
	function relayout():Void {
		refreshArea();
		fitScale();
		drawBackdrop();
		if (window != null) {
			window.scaleX = window.scaleY = scale;
			window.x = area.x + (area.width - W * scale) / 2;
			window.y = area.y + (area.height - H * scale) / 2;
		}
		hideTip();
	}

	public function isShown():Bool {
		return shown;
	}

	/** The picker: the chest, what the account holds, and where the slider starts. */
	public function ask(name:String, color:Int, available:Int, keys:Int, gold:Float, price:Float, max:Int, value:Int,
			abandon:Bool, needsKey:Bool = true, warning:String = null, hint:String = null):Void {
		pName = name;
		pColor = color;
		pAvailable = available;
		pKeys = keys;
		pGold = gold;
		pPrice = price;
		pMax = max;
		pValue = value;
		pAbandon = abandon;
		pNeedsKey = needsKey;
		pWarning = warning;
		pHint = hint;
		awaitConfirm = false;
		confirmSpend = 0;
		mode = 0;
		relayout();
		show(pick);
		slider.setMax(max);
		slider.setValue(value);
		renderPick();
	}

	/** The picker's numbers, after a change of gold spending and of the range it allows. */
	public function numbers(available:Int, keys:Int, gold:Float, price:Float, max:Int, needsKey:Bool = true,
			warning:String = null, hint:String = null):Void {
		pAvailable = available;
		pKeys = keys;
		pGold = gold;
		pPrice = price;
		pMax = max;
		pNeedsKey = needsKey;
		pWarning = warning;
		pHint = hint;
		awaitConfirm = false;
		confirmSpend = 0;
		if (mode == 0)
			renderPick();
	}

	public function running(amount:Int, abandon:Bool):Void {
		mode = 1;
		bAbandon = abandon;
		awaitConfirm = false;
		bOpened = 0;
		bTotal = amount;
		bKeys = pKeys;
		bGold = pGold;
		show(busy);
		renderBusy();
	}

	public function progress(opened:Int, total:Int, keys:Int, gold:Float):Void {
		bOpened = opened;
		bTotal = total;
		bKeys = keys;
		bGold = gold;
		if (mode == 1)
			renderBusy();
	}

	public function progressAbandon(done:Int, total:Int):Void {
		bOpened = done;
		bTotal = total;
		if (mode == 1)
			renderBusy();
	}

	/** The loot, as a grid of the items' icons; `message` is a `Strings` key, or null. */
	public function result(opened:Int, loot:Array<Loot>, message:String, ok:Bool):Void {
		mode = 2;
		lAbandon = false;
		lOpened = opened;
		lMessage = message;
		lOk = ok;
		this.loot = loot == null ? [] : loot;
		page = 0;
		show(lootView);
		renderLoot();
	}

	/** The chests the run abandoned; no loot grid, just the count and the reason when it stopped. */
	public function abandoned(count:Int, message:String, ok:Bool):Void {
		mode = 2;
		lAbandon = true;
		lOpened = count;
		lMessage = message;
		lOk = ok;
		loot = [];
		page = 0;
		pages = 1;
		show(lootView);
		renderLoot();
	}

	/** Opens or abandons, as the button does; both destructive gold and abandon need a second press. */
	public function confirm():Void {
		if (!shown || !pick.visible || !openBtn.enabled)
			return;
		var wanted = slider.value;
		if (pAbandon) {
			if (!awaitConfirm) {
				awaitConfirm = true;
				renderCost();
				return;
			}
			awaitConfirm = false;
			if (onAbandon != null)
				onAbandon(wanted);
			return;
		}
		var fromKeys = wanted < pKeys ? wanted : pKeys;
		var bought = wanted - fromKeys;
		if (bought > 0 && pPrice > 0 && !awaitConfirm) {
			awaitConfirm = true;
			confirmSpend = bought * pPrice;
			renderCost();
			return;
		}
		awaitConfirm = false;
		if (onOpen != null)
			onOpen(wanted);
	}

	/** Takes the panel away; closing is the caller's business. */
	public function close():Void {
		if (!shown)
			return;
		shown = false;
		hideTip();
		if (slider != null)
			slider.dispose();
		if (holder.parent != null)
			holder.parent.removeChild(holder);
		cells = [];
	}

	/** Redraws the whole window, for the language change: the texts are built from `Strings`. */
	public function rebuild():Void {
		if (!shown)
			return;
		hideTip();
		cells = [];
		if (slider != null)
			slider.dispose();
		if (window.parent != null)
			window.parent.removeChild(window);
		relayout();
		window = newWindow();
		buildWindow();
	}

	function newWindow():Sprite {
		var frame = new Sprite();
		frame.scaleX = frame.scaleY = scale;
		frame.x = area.x + (area.width - W * scale) / 2;
		frame.y = area.y + (area.height - H * scale) / 2;
		return frame;
	}

	function buildWindow():Void {
		holder.addChild(window);
		drawWindow();
		drawHeader();
		buildPages();
		renderMode();
	}

	function renderMode():Void {
		if (mode == 1) {
			show(busy);
			renderBusy();
		} else if (mode == 2) {
			show(lootView);
			renderLoot();
		} else {
			show(pick);
			renderPick();
		}
	}

	// --- the picker ---

	function renderPick():Void {
		Ui.set(title, pAbandon ? Strings.t("abandon_title") : Strings.t("pick_title"));
		Ui.set(chestName, pName == null ? "" : pName.toUpperCase());
		chestName.textColor = Ui.readable(pColor);

		// The chips: what the account holds of this chest, in the order it is looked at.
		var shownChips = chipCount();
		var chipW = (W - CHIP_MARGIN * 2 - CHIP_GAP * (shownChips - 1)) / shownChips;
		var index = 0;
		if (pAbandon) {
			setChip(chip1Title, chip1Value, Strings.t("chips_chests"), Std.string(pAvailable), index++, chipW, Ui.TEXT);
		} else {
			setChip(chip1Title, chip1Value, Strings.t("chips_chests"), Std.string(pAvailable), index++, chipW, Ui.TEXT);
			if (pNeedsKey)
				setChip(chip2Title, chip2Value, Strings.t("chips_keys"), Std.string(pKeys), index++, chipW, Ui.TEXT);
			else
				setChip(chip2Title, chip2Value, Strings.t("chips_keys"), Strings.t("chips_no_key"), index++, chipW, Ui.DIM);
			if (pNeedsKey)
				setChip(chip3Title, chip3Value, Strings.t("chips_gold"), Ui.number(pGold), index++, chipW, Ui.GOLD);
		}
		var i = index;
		while (i < 3) {
			var pair = i == 0 ? chip1Title : (i == 1 ? chip2Title : chip3Title);
			var value = i == 0 ? chip1Value : (i == 1 ? chip2Value : chip3Value);
			pair.visible = false;
			value.visible = false;
			i++;
		}
		drawChips(shownChips, chipW);

		// The gold is spent without asking: a key is bought only for what the keys do not cover.
		gameBtn.setText(pAbandon ? Strings.t("one_by_one") : Strings.t("game_window"));
		gameBtn.root.x = (W - 240) / 2;
		placeGameLabel(240);
		renderNote();

		Ui.set(minLabel, pMax > 0 ? "1" : "");
		Ui.set(maxLabel, Std.string(pMax));
		slider.setMax(pMax);
		slider.setValue(pValue);
		pValue = slider.value;
		openBtn.setEnabled(pMax > 0 && pWarning == null);
		gameBtn.setEnabled(onGame != null);
		renderCost();
	}

	/** How many chips the picker shows now: the chest always, the keys and gold only with a key. */
	function chipCount():Int {
		if (pAbandon)
			return 1;
		if (!pNeedsKey)
			return 2;
		return 3;
	}

	function setChip(titleField:TextField, valueField:TextField, caption:String, value:String, index:Int, width:Float, color:Int):Void {
		var x = CHIP_MARGIN + (width + CHIP_GAP) * index;
		titleField.visible = true;
		valueField.visible = true;
		titleField.x = x + 18;
		titleField.y = CHIPS_Y + 5;
		titleField.width = width - 28;
		valueField.x = x + 18;
		valueField.y = CHIPS_Y + 16;
		valueField.width = width - 28;
		valueField.textColor = color;
		Ui.set(titleField, caption);
		Ui.set(valueField, value);
	}

	/** One recess per chip, in the order they are shown: what is read sits in the wood. */
	function drawChips(count:Int, width:Float):Void {
		var g = chips.graphics;
		g.clear();
		var i = 0;
		while (i < count) {
			var x = CHIP_MARGIN + (width + CHIP_GAP) * i;
			Ui.recess(g, x, CHIPS_Y, width, CHIP_H, 8, Ui.GOLD_DARK);
			Ui.diamond(g, x + 10, CHIPS_Y + CHIP_H / 2, 3, Ui.GOLD_DARK);
			i++;
		}
	}

	/** The line under the cost: the stacks that are full, the item one short, or the plain note. */
	function renderNote():Void {
		if (pWarning != null) {
			Ui.set(note, pWarning);
			note.textColor = Ui.RED;
			return;
		}
		if (pHint != null) {
			Ui.set(note, pHint);
			note.textColor = Ui.GOLD_LIGHT;
			return;
		}
		Ui.set(note, pAbandon ? Strings.t("abandon_note") : Strings.t("note"));
		note.textColor = pAbandon ? Ui.RED : Ui.DIM;
	}

	function renderCost():Void {
		var wanted = slider.value;
		pValue = wanted;
		Ui.set(amount, Std.string(wanted));
		Ui.set(amountCaption, pAbandon ? Strings.t("amount_abandon") : Strings.t("amount_open"));
		drawCostPlate();

		if (pAbandon) {
			var abandonText = wanted == 1 ? Strings.t("abandon_cost_one") : Strings.f("abandon_cost", Std.string(wanted));
			Ui.set(cost, abandonText);
			cost.textColor = Ui.RED;
			if (awaitConfirm)
				openBtn.setText(Strings.f("confirm_abandon", Std.string(wanted)));
			else
				openBtn.setText(wanted == 1 ? Strings.t("abandon_one") : Strings.f("abandon_many", Std.string(wanted)));
			openBtn.setDanger(true);
			renderStepButtons();
			return;
		}
		openBtn.setDanger(false);
		if (wanted < 1) {
			Ui.set(cost, emptyReason());
			cost.textColor = Ui.RED;
			openBtn.setText(Strings.t("open"));
			renderStepButtons();
			return;
		}
		if (!pNeedsKey) {
			// An item box carries no key, but the server still charges its price when it opens.
			if (pPrice <= 0) {
				Ui.set(cost, Strings.t("cost_no_key"));
				cost.textColor = Ui.DIM;
			} else {
				var total = wanted * pPrice;
				Ui.set(cost, Strings.f("cost_each_gold", Ui.number(pPrice), Ui.number(total)));
				cost.textColor = total > pGold ? Ui.RED : Ui.DIM;
			}
			if (awaitConfirm)
				openBtn.setText(Strings.f("confirm_gold", Ui.number(confirmSpend)));
			else
				openBtn.setText(wanted == 1 ? Strings.t("open_one") : Strings.f("open_many", Std.string(wanted)));
			renderStepButtons();
			return;
		}
		var fromKeys = wanted < pKeys ? wanted : pKeys;
		var bought = wanted - fromKeys;
		var spend = bought * pPrice;
		var text:String;
		if (bought <= 0)
			text = wanted == 1 ? Strings.t("cost_one") : Strings.f("cost_keys", Std.string(wanted));
		else
			text = Strings.f("cost_mixed", Std.string(fromKeys), Std.string(bought), Ui.number(spend));
		Ui.set(cost, text);
		cost.textColor = spend > pGold ? Ui.RED : Ui.DIM;
		if (awaitConfirm)
			openBtn.setText(Strings.f("confirm_gold", Ui.number(confirmSpend)));
		else
			openBtn.setText(wanted == 1 ? Strings.t("open_one") : Strings.f("open_many", Std.string(wanted)));
		renderStepButtons();
	}

	function renderStepButtons():Void {
		if (minusBtn == null)
			return;
		var value = slider.value;
		minusBtn.setEnabled(pMax > 1 && value > 1);
		plusBtn.setEnabled(pMax > 1 && value < pMax);
	}

	/** The recess the cost is written in: it sets the line apart from the note under it. */
	function drawCostPlate():Void {
		var g = costBg.graphics;
		g.clear();
		Ui.recess(g, (W - 420) / 2, COST_Y, 420, 30, 8, Ui.BRONZE);
	}

	/** Why there is nothing to open: no keys of this chest, or the gold that would buy them. */
	function emptyReason():String {
		if (!pNeedsKey)
			return Strings.t("no_chests");
		if (pKeys > 0 || pPrice <= 0)
			return Strings.t("no_currency");

		return Strings.t("no_keys_gold_short");
	}

	// --- the run ---

	function renderBusy():Void {
		Ui.set(title, bAbandon ? Strings.t("abandon_busy_title") : Strings.t("busy_title"));
		Ui.set(busyTitle, bAbandon ? Strings.t("abandon_busy_doing") : Strings.t("busy_doing"));
		Ui.set(busyCount, bOpened + " / " + bTotal);
		Ui.set(busyInfo, bAbandon ? Strings.t("abandon_busy_info") : Strings.f("busy_info", Std.string(bKeys), Ui.number(bGold)));
		drawBar(bOpened, bTotal);
	}

	function drawBar(done:Int, total:Int):Void {
		var g = bar.graphics;
		g.clear();
		Ui.recess(g, 0, 0, 400, 24, 12, Ui.GOLD_DARK);
		var ratio = total <= 0 ? 0 : done / total;
		if (ratio > 1)
			ratio = 1;
		var filled = 400 * ratio;
		if (filled > 8) {
			g.beginFill(Ui.GOLD_DARK, 1);
			g.drawRoundRect(3, 3, filled - 6, 18, 9, 9);
			g.endFill();
			g.beginFill(Ui.GOLD, 0.8);
			g.drawRoundRect(4, 4, filled - 8, 7, 4, 4);
			g.endFill();
		}
	}

	// --- the loot ---

	function renderLoot():Void {
		if (lAbandon) {
			Ui.set(title, Strings.t("abandoned_title"));
			if (lMessage == null)
				Ui.set(lootInfo, lOpened == 1 ? Strings.t("abandoned_one") : Strings.f("abandoned", Std.string(lOpened)));
			else
				Ui.set(lootInfo, Strings.f("abandoned_stopped", Strings.t(lMessage), Std.string(lOpened)));
			lootInfo.textColor = lOk ? Ui.GREEN : Ui.RED;
			pages = 1;
			page = 0;
			refreshPage();
			return;
		}
		Ui.set(title, Strings.t("loot_title"));
		if (lMessage == null)
			Ui.set(lootInfo, lOpened == 1 ? Strings.t("loot_opened_one") : Strings.f("loot_opened", Std.string(lOpened)));
		else
			Ui.set(lootInfo, Strings.f("loot_stopped", Strings.t(lMessage), Std.string(lOpened)));
		lootInfo.textColor = lOk ? Ui.GREEN : Ui.RED;
		pages = Math.ceil(loot.length / (COLS * ROWS));
		if (pages < 1)
			pages = 1;
		refreshPage();
	}

	// --- the frame ---

	function drawWindow():Void {
		var g = window.graphics;
		g.beginFill(0x000000, 0.5);
		g.drawRoundRect(4, 7, W, H, 20, 20);
		g.endFill();
		g.beginFill(Ui.PANEL, 0.99);
		g.drawRoundRect(0, 0, W, H, 18, 18);
		g.endFill();
		g.lineStyle(3, Ui.GOLD, 1);
		g.drawRoundRect(1.5, 1.5, W - 3, H - 3, 17, 17);
		g.lineStyle(1, Ui.GOLD_DARK, 0.85);
		g.drawRoundRect(8, 8, W - 16, H - 16, 12, 12);
		// Corner studs, as the game's plaques carry.
		var i = 0;
		while (i < 2) {
			var x = i == 0 ? 16 : W - 16;
			var j = 0;
			while (j < 2) {
				var y = j == 0 ? 16 : H - 16;
				Ui.diamond(g, x, y, 3.5, Ui.GOLD_DARK);
				j++;
			}
			i++;
		}
		title = Ui.text(18, Ui.GOLD, 360, TextFormatAlign.CENTER);
		title.y = 17;
		title.height = 34;
		titleBanner = new Shape();
		window.addChild(titleBanner);
		window.addChild(title);
		drawTitleBanner();
	}

	/** The banner the title sits on: a plate narrower than the header, so it reads as a sign. */
	function drawTitleBanner():Void {
		var g = titleBanner.graphics;
		g.clear();
		var w = 360.0;
		var x = (W - w) / 2;
		Ui.slab(g, x, 12, w, 38, 11, Ui.RECESS, Ui.GOLD, 1, true);
		Ui.diamond(g, x + 18, 31, 4, Ui.GOLD);
		Ui.diamond(g, x + w - 18, 31, 4, Ui.GOLD);
		title.x = (W - 360) / 2;
		title.width = 360;
	}

	/** The EN/ES chip and the close cross: the header's two ends. */
	function drawHeader():Void {
		var button = new Sprite();
		button.x = 16;
		button.y = 14;
		button.buttonMode = true;
		window.addChild(button);

		langBg = new Shape();
		button.addChild(langBg);
		paintLang(false);

		langLabel = Ui.text(12, Ui.GOLD, 52, TextFormatAlign.CENTER);
		langLabel.y = 6;
		langLabel.height = 20;
		button.addChild(langLabel);
		Ui.set(langLabel, Strings.lang == "es" ? "ES" : "EN");

		var hit = new Sprite();
		hit.graphics.beginFill(0x000000, 0.01);
		hit.graphics.drawRect(0, 0, 52, 28);
		hit.graphics.endFill();
		button.addChild(hit);

		hit.addEventListener(MouseEvent.MOUSE_DOWN, swallow);
		hit.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) {
			event.stopImmediatePropagation();
			toggleLanguage();
		});
		hit.addEventListener(MouseEvent.ROLL_OVER, function(event:MouseEvent) paintLang(true));
		hit.addEventListener(MouseEvent.ROLL_OUT, function(event:MouseEvent) paintLang(false));

		// The close cross, where a window's is on every screen.
		var close = new Sprite();
		close.x = W - 16 - 40;
		close.y = 14;
		close.buttonMode = true;
		window.addChild(close);
		closeBg = new Shape();
		close.addChild(closeBg);
		paintClose(false);
		var cross = Ui.text(13, Ui.RED, 40, TextFormatAlign.CENTER);
		cross.y = 7;
		cross.height = 20;
		Ui.set(cross, "X");
		close.addChild(cross);
		var closeHit = new Sprite();
		closeHit.graphics.beginFill(0x000000, 0.01);
		closeHit.graphics.drawRect(0, 0, 40, 28);
		closeHit.graphics.endFill();
		close.addChild(closeHit);
		closeHit.addEventListener(MouseEvent.MOUSE_DOWN, swallow);
		closeHit.addEventListener(MouseEvent.CLICK, function(event:MouseEvent) {
			event.stopImmediatePropagation();
			requestClose();
		});
		closeHit.addEventListener(MouseEvent.ROLL_OVER, function(event:MouseEvent) paintClose(true));
		closeHit.addEventListener(MouseEvent.ROLL_OUT, function(event:MouseEvent) paintClose(false));
	}

	function paintLang(over:Bool):Void {
		var g = langBg.graphics;
		g.clear();
		Ui.slab(g, 0, 0, 52, 28, 7, over ? Ui.PARCHMENT : Ui.RECESS, over ? Ui.GOLD : Ui.GOLD_DARK, 1, true);
	}

	function paintClose(over:Bool):Void {
		var g = closeBg.graphics;
		g.clear();
		Ui.slab(g, 0, 0, 40, 28, 7, over ? Ui.DANGER : Ui.RECESS, over ? Ui.RED : Ui.GOLD_DARK, 1, true);
	}

	function toggleLanguage():Void {
		if (onLanguage != null)
			onLanguage();
	}

	function buildPages():Void {
		pick = new Sprite();
		busy = new Sprite();
		lootView = new Sprite();
		window.addChild(pick);
		window.addChild(busy);
		window.addChild(lootView);

		buildPick();
		buildBusy();
		buildLoot();
	}

	function buildPick():Void {
		chestName = Ui.text(17, Ui.TEXT, W - 120, TextFormatAlign.CENTER, true);
		chestName.x = 60;
		chestName.y = NAME_Y;
		chestName.height = 28;
		pick.addChild(chestName);

		chips = new Shape();
		pick.addChild(chips);

		chip1Title = Ui.text(9, Ui.FAINT, 200, TextFormatAlign.LEFT);
		chip1Value = Ui.text(16, Ui.TEXT, 200, TextFormatAlign.LEFT);
		chip2Title = Ui.text(9, Ui.FAINT, 200, TextFormatAlign.LEFT);
		chip2Value = Ui.text(16, Ui.TEXT, 200, TextFormatAlign.LEFT);
		chip3Title = Ui.text(9, Ui.FAINT, 200, TextFormatAlign.LEFT);
		chip3Value = Ui.text(16, Ui.GOLD, 200, TextFormatAlign.LEFT);
		chip1Title.height = 12;
		chip1Value.height = 18;
		chip2Title.height = 12;
		chip2Value.height = 18;
		chip3Title.height = 12;
		chip3Value.height = 18;
		pick.addChild(chip1Title);
		pick.addChild(chip1Value);
		pick.addChild(chip2Title);
		pick.addChild(chip2Value);
		pick.addChild(chip3Title);
		pick.addChild(chip3Value);

		amount = Ui.text(36, Ui.GOLD_LIGHT, W, TextFormatAlign.CENTER);
		amount.y = AMOUNT_Y;
		amount.height = AMOUNT_H;
		pick.addChild(amount);

		amountCaption = Ui.text(10, Ui.DIM, W, TextFormatAlign.CENTER);
		amountCaption.y = CAP_Y;
		amountCaption.height = 14;
		pick.addChild(amountCaption);

		slider = new Slider(RAIL_X, SLIDER_Y, RAIL_W);
		slider.onChange = function() {
			awaitConfirm = false;
			renderCost();
		};
		pick.addChild(slider.root);

		minusBtn = new Btn("-", 40, 34, false, function() stepValue(-1));
		minusBtn.root.x = RAIL_X - 56;
		minusBtn.root.y = STEPS_Y;
		pick.addChild(minusBtn.root);

		plusBtn = new Btn("+", 40, 34, false, function() stepValue(1));
		plusBtn.root.x = RAIL_X + RAIL_W + 16;
		plusBtn.root.y = STEPS_Y;
		pick.addChild(plusBtn.root);

		minLabel = Ui.text(10, Ui.FAINT, 60, TextFormatAlign.LEFT);
		minLabel.x = RAIL_X;
		minLabel.y = LABEL_Y;
		minLabel.height = 12;
		Ui.set(minLabel, "1");
		pick.addChild(minLabel);

		maxLabel = Ui.text(10, Ui.FAINT, 60, TextFormatAlign.RIGHT);
		maxLabel.x = RAIL_X + RAIL_W - 60;
		maxLabel.y = LABEL_Y;
		maxLabel.height = 12;
		pick.addChild(maxLabel);

		costBg = new Shape();
		pick.addChild(costBg);

		cost = Ui.text(13, Ui.DIM, 400, TextFormatAlign.CENTER);
		cost.x = (W - 400) / 2;
		cost.y = COST_Y + 6;
		cost.height = 18;
		pick.addChild(cost);

		note = Ui.text(11, Ui.FAINT, W - 120, TextFormatAlign.CENTER, true);
		note.x = 60;
		note.y = NOTE_Y;
		note.height = 28;
		Ui.set(note, Strings.t("note"));
		pick.addChild(note);


		gameBtn = new Btn(Strings.t("game_window"), 240, 38, false, requestGame);
		gameBtn.root.y = CONTROLS_Y;
		placeGameLabel(240);
		pick.addChild(gameBtn.root);

		cancelBtn = new Btn(Strings.t("cancel"), 190, 46, false, requestClose);
		cancelBtn.root.x = 60;
		cancelBtn.root.y = FOOT_Y;
		pick.addChild(cancelBtn.root);

		openBtn = new Btn(Strings.t("open"), 260, 46, true, confirm);
		openBtn.root.x = W - 60 - 260;
		openBtn.root.y = FOOT_Y;
		pick.addChild(openBtn.root);
	}

	/** The game window button may sit at either end of its row: its label follows its width. */
	function placeGameLabel(width:Float):Void {
		gameBtn.label.width = width;
		gameBtn.setText(gameBtn.label.text);
	}

	function buildBusy():Void {
		busyTitle = Ui.text(14, Ui.DIM, W - 120, TextFormatAlign.CENTER);
		busyTitle.x = 60;
		busyTitle.y = 84;
		busyTitle.height = 20;
		busy.addChild(busyTitle);

		busyCount = Ui.text(44, Ui.GOLD_LIGHT, W - 120, TextFormatAlign.CENTER);
		busyCount.x = 60;
		busyCount.y = 116;
		busyCount.height = 52;
		busy.addChild(busyCount);

		bar = new Shape();
		bar.x = (W - 400) / 2;
		bar.y = 196;
		busy.addChild(bar);

		busyInfo = Ui.text(13, Ui.FAINT, W - 120, TextFormatAlign.CENTER);
		busyInfo.x = 60;
		busyInfo.y = 232;
		busyInfo.height = 20;
		busy.addChild(busyInfo);

		stopBtn = new Btn(Strings.t("stop"), 200, 44, false, requestStop);
		stopBtn.root.x = (W - 200) / 2;
		stopBtn.root.y = 396;
		busy.addChild(stopBtn.root);
	}

	function buildLoot():Void {
		lootInfo = Ui.text(14, Ui.TEXT, 400, TextFormatAlign.LEFT);
		lootInfo.x = 30;
		lootInfo.y = 68;
		lootInfo.height = 20;
		lootView.addChild(lootInfo);

		pageDots = new Shape();
		lootView.addChild(pageDots);

		pageLabel = Ui.text(11, Ui.GOLD, 110, TextFormatAlign.RIGHT);
		pageLabel.x = W - 30 - 110;
		pageLabel.y = 70;
		pageLabel.height = 14;
		lootView.addChild(pageLabel);

		grid = new Sprite();
		grid.x = (W - (COLS * CELL_W + (COLS - 1) * GAP)) / 2;
		grid.y = 92;
		lootView.addChild(grid);

		prev = new Btn("<", 48, 48, false, previousPage);
		prev.root.x = 10;
		prev.root.y = 250;
		lootView.addChild(prev.root);

		next = new Btn(">", 48, 48, false, nextPage);
		next.root.x = W - 10 - 48;
		next.root.y = 250;
		lootView.addChild(next.root);

		okBtn = new Btn(Strings.t("ok"), 220, 44, true, requestClose);
		okBtn.root.x = (W - 220) / 2;
		okBtn.root.y = 424;
		lootView.addChild(okBtn.root);
	}

	function refreshPage():Void {
		hideTip();
		for (cell in cells)
			if (cell.parent != null)
				cell.parent.removeChild(cell);
		cells = [];
		var size = COLS * ROWS;
		var start = page * size;
		var i = 0;
		while (i < size && start + i < loot.length) {
			var cell = cellFor(loot[start + i]);
			cell.x = (i % COLS) * (CELL_W + GAP);
			cell.y = Std.int(i / COLS) * (CELL_H + GAP);
			grid.addChild(cell);
			cells.push(cell);
			i++;
		}
		Ui.set(pageLabel, pages > 8 ? Strings.f("page", Std.string(page + 1), Std.string(pages)) : "");
		drawDots();
		prev.setEnabled(page > 0);
		next.setEnabled(page < pages - 1);
	}

	/** A dot per page when they are few, so the number of pages reads without counting. */
	function drawDots():Void {
		var g = pageDots.graphics;
		g.clear();
		if (pages <= 1 || pages > 8)
			return;
		var dot = 7.0;
		var gap = 13.0;
		var x = W - 30 - pages * gap + gap / 2;
		var y = 78.0;
		var i = 0;
		while (i < pages) {
			g.lineStyle(1, Ui.GOLD_DARK, 0.9);
			g.beginFill(i == page ? Ui.GOLD : Ui.RECESS, 1);
			g.drawCircle(x + i * gap, y, dot / 2);
			g.endFill();
			i++;
		}
	}

	/** One cell: the item's icon over its slot, its count in a badge, and its name under it. */
	function cellFor(item:Loot):Sprite {
		var cell = new Sprite();
		cell.mouseChildren = false;

		var frame = new Shape();
		cell.addChild(frame);

		var holder = new Sprite();
		holder.x = CELL_W / 2;
		holder.y = SLOT / 2 + 4;
		cell.addChild(holder);
		Icon.load(item.backgroundSwf, item.backgroundIcon, SLOT - 2, holder, true);
		Icon.load(item.swf, item.icon, SLOT - 12, holder);

		if (item.count > 1) {
			var badge = new Shape();
			cell.addChild(badge);
			var bg = badge.graphics;
			Ui.slab(bg, CELL_W - 50, SLOT - 12, 42, 19, 6, Ui.INK, Ui.GOLD_DARK, 0.95, true);
			var count = Ui.text(11, Ui.GOLD, 40, TextFormatAlign.CENTER);
			count.x = CELL_W - 49;
			count.y = SLOT - 10;
			count.height = 16;
			Ui.set(count, "x" + item.count);
			cell.addChild(count);
		}

		var label = Ui.text(9, Ui.readable(item.color), CELL_W - 6, TextFormatAlign.CENTER, true);
		label.x = 3;
		label.y = SLOT + 8;
		label.height = CELL_H - SLOT - 6;
		Ui.set(label, item.name == null ? "" : item.name.toUpperCase());
		cell.addChild(label);

		paintCell(frame, false, item.color);
		cell.addEventListener(MouseEvent.ROLL_OVER, function(event:MouseEvent) {
			paintCell(frame, true, item.color);
			showTip(item, cell);
		});
		cell.addEventListener(MouseEvent.ROLL_OUT, function(event:MouseEvent) {
			paintCell(frame, false, item.color);
			hideTip();
		});
		return cell;
	}

	/** The slot the icon sits in: a recess that takes the item's own colour on hover. */
	function paintCell(frame:Shape, over:Bool, color:Int):Void {
		var g = frame.graphics;
		g.clear();
		Ui.recess(g, 0, 0, CELL_W, SLOT + 4, 8, over ? Ui.readable(color) : Ui.GOLD_DARK, over ? 0x2E1C0C : 0x221407);
	}

	/**
	 * The card shown over a loot cell. A weapon gets the game's own reading of one: its name in its
	 * rarity colour, the icons of its abilities, its power in a red banner and the level it asks for.
	 * Anything else only says what it is, since there is nothing more to tell about a potion.
	 */
	function showTip(item:Loot, cell:Sprite):Void {
		if (item == null || !lootView.visible)
			return;
		hideTip();

		var weapon = item.kind == "kind_weapon";
		var icons = weapon ? item.modIcons : [];
		var iconCount = icons.length > 4 ? 4 : icons.length;
		var iconSize = 42.0;
		var iconGap = 8.0;
		var pad = 12.0;
		var width = TIP_W;
		var inner = width - pad * 2;

		var head = Ui.text(12, Ui.readable(item.color), inner, TextFormatAlign.CENTER, true);
		head.x = pad;
		Ui.set(head, item.name == null ? "" : item.name.toUpperCase());
		var titleH = head.textHeight > 2 ? head.textHeight + 4 : 20;
		if (titleH < 20)
			titleH = 20;

		var iconsH = iconCount > 0 ? iconSize + 10 : 0;
		var powerH = weapon ? 30.0 : 0;
		var levelH = weapon ? 18.0 : 0;
		var kindH = weapon ? 0.0 : 16.0;
		var total = pad + titleH + iconsH + powerH + levelH + kindH + pad - 4;

		tip = new Sprite();
		var frame = new Shape();
		tip.addChild(frame);
		var g = frame.graphics;
		g.beginFill(0x000000, 0.45);
		g.drawRoundRect(3, 4, width, total, 12, 12);
		g.endFill();
		g.beginFill(0x1A0F06, 0.99);
		g.drawRoundRect(0, 0, width, total, 12, 12);
		g.endFill();
		g.lineStyle(2, Ui.GOLD, 1);
		g.drawRoundRect(0, 0, width, total, 12, 12);
		window.addChild(tip);

		head.y = pad;
		head.height = titleH;
		tip.addChild(head);

		var y = pad + titleH;
		if (iconCount > 0) {
			// The abilities, one square each, as the game's tooltip lays them out.
			var rowW = iconCount * iconSize + (iconCount - 1) * iconGap;
			var x0 = (width - rowW) / 2;
			var i = 0;
			while (i < iconCount) {
				var slot = new Shape();
				Ui.recess(slot.graphics, x0 + i * (iconSize + iconGap), y, iconSize, iconSize, 8, Ui.GOLD_DARK, 0x2A1A0E);
				tip.addChild(slot);
				var holder = new Sprite();
				holder.x = x0 + i * (iconSize + iconGap) + iconSize / 2;
				holder.y = y + iconSize / 2;
				tip.addChild(holder);
				Icon.load(item.modSwf, icons[i], iconSize - 10, holder);
				i++;
			}
			y += iconSize + 10;
		}

		if (weapon) {
			// The power, in the game's red banner.
			var bw = width - pad * 2;
			var banner = new Shape();
			var bg = banner.graphics;
			bg.beginFill(0x000000, 0.4);
			bg.drawRoundRect(pad + 2, y + 3, bw, powerH, 8, 8);
			bg.endFill();
			bg.beginFill(0xA8241A, 1);
			bg.drawRoundRect(pad, y, bw, powerH, 8, 8);
			bg.endFill();
			bg.beginFill(0xFFFFFF, 0.12);
			bg.drawRoundRect(pad + 2, y + 1.5, bw - 4, 1.5, 1, 1);
			bg.endFill();
			bg.lineStyle(2, Ui.GOLD, 1);
			bg.drawRoundRect(pad, y, bw, powerH, 8, 8);
			tip.addChild(banner);

			var label = Ui.text(11, Ui.GOLD_LIGHT, 90, TextFormatAlign.LEFT);
			label.x = pad + 12;
			label.y = y + 7;
			label.height = 16;
			Ui.set(label, Strings.t("power_label"));
			tip.addChild(label);

			var value = Ui.text(18, Ui.TEXT, 120, TextFormatAlign.RIGHT);
			value.x = pad + bw - 12 - 120;
			value.y = y + 3;
			value.height = 24;
			Ui.set(value, Std.string(item.power));
			tip.addChild(value);
			y += powerH;

			var level = Ui.text(11, Ui.DIM, width - pad * 2, TextFormatAlign.CENTER);
			level.x = pad;
			level.y = y + 3;
			level.height = 15;
			Ui.set(level, Strings.f("level", Std.string(item.level)));
			tip.addChild(level);
		} else {
			var kind = Ui.text(10, Ui.FAINT, width - pad * 2, TextFormatAlign.CENTER);
			kind.x = pad;
			kind.y = y + 2;
			kind.height = 14;
			Ui.set(kind, Strings.t(item.kind));
			tip.addChild(kind);
		}

		var cellX = grid.x + cell.x + CELL_W / 2;
		var x = cellX - width / 2;
		if (x < 8)
			x = 8;
		if (x > W - width - 8)
			x = W - width - 8;
		var above = grid.y + cell.y - total - 6;
		if (above < 56)
			above = grid.y + cell.y + CELL_H + 6;
		if (above + total > H - 8)
			above = H - 8 - total;
		tip.x = x;
		tip.y = above;
		tip.mouseChildren = false;
		tip.mouseEnabled = false;
	}

	function hideTip():Void {
		if (tip != null) {
			if (tip.parent != null)
				tip.parent.removeChild(tip);
			tip = null;
		}
	}

	function previousPage():Void {
		if (page <= 0)
			return;
		page--;
		refreshPage();
	}

	function nextPage():Void {
		if (page >= pages - 1)
			return;
		page++;
		refreshPage();
	}

	function show(group:Sprite):Void {
		pick.visible = group == pick;
		busy.visible = group == busy;
		lootView.visible = group == lootView;
	}

	function stepValue(delta:Int):Void {
		awaitConfirm = false;
		slider.setValue(slider.value + delta);
	}



	function requestClose():Void {
		awaitConfirm = false;
		if (onClose != null)
			onClose();
	}

	function requestStop():Void {
		if (onStop != null)
			onStop();
	}

	function requestGame():Void {
		if (onGame != null)
			onGame();
	}

	static function swallow(event:MouseEvent):Void {
		event.stopImmediatePropagation();
	}
}






