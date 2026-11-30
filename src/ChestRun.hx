package mods.multi_chest_opener;

import account.DBInventoryInfo;
import account.KeyInfo;
import account.StoreServices;
import facade.DBFacade;
import gameMasterDictionary.GMOffer;
import haxe.Timer;

/**
 * Opens chests of one kind, one request at a time, so the account the server answers is read whole
 * between two. A key comes from the keys owned, and from gold for the chests those keys do not cover.
 * A chest the server is still busy with is retried once; a full storage stops the run before opening.
 *
 * The item boxes open without a key, as the game opens them: their key is not a thing the shop
 * sells, so buying it is refused by the server. A purchase the server refuses is tried again a
 * few times before the run gives up.
 *
 * A fail callback carries no reason, so the account is read again when one comes: a chest that gives
 * weapons stops as soon as the weapon storage has no free slot, while a box of stackables keeps
 * going while any of its drops still fits. With the Full Inventory mod running only the stacks are
 * checked, since that mod is there to take weapons past the limit.
 */
@:privateAccess
class ChestRun {
	/** Seconds a request may take before the run gives up. */
	static inline final TIMEOUT = 20.0;

	/** Seconds to wait before retrying the chests the server was still busy with. */
	static inline final RETRY_DELAY = 1.2;

	/** Seconds to wait before buying the key again after the server refused the purchase. */
	static inline final BUY_RETRY_DELAY = 1.5;

	/** How many times a refused purchase is tried again before the run gives up. */
	static inline final BUY_RETRIES = 3;

	/** The small item box: the game opens it without a key. */
	public static inline final SMALL_BOX = 60005;

	/** The royal item box: the game opens it without a key. */
	public static inline final ROYAL_BOX = 60006;

	/** How many consecutive -537 refusals (a full stack) are retried before the run stops. */
	static inline final STACK_REFUSALS = 5;

	/** How many are to be opened, and how many were. */
	public var total:Int = 0;

	public var opened:Int = 0;

	public var loot:Array<Loot> = [];

	/** Why the run stopped before its end: null while it goes and when it went through. */
	public var failed:String;

	public var busy(default, null):Bool = false;

	public var stoppedByPlayer(default, null):Bool = false;

	var facade:DBFacade;

	var gmId:Int;

	var fullInventory:Bool;

	/** What the server charges in gold for opening one chest of the kind: a key's price, or a box's. */
	var charge:Float;

	/** The chest rows left to open, by database id. */
	var rows:Array<UInt> = [];

	/** Rows the game already had a request in flight for, kept for one retry. */
	var pendingRows:Array<UInt> = [];

	var retried:Bool = false;

	var retryAt:Float = -1;

	var waitingSince:Float = 0;

	/** How many keys were bought for this run, so a key that never arrives cannot be bought twice. */
	var bought:Int = 0;

	/** How many times the purchase of a key was refused, and when it is tried again. */
	var buyTries:Int = 0;

	var buyRetryAt:Float = -1;

	/** The hero the game opens them for: the one picked in the inventory. */
	var heroId:UInt = 0;

	var heroSkin:UInt = 0;

	var finished:Bool = false;

	var onDone:Void->Void;

	var wrappedInfo:DBInventoryInfo;

	var originalParseError:Dynamic;

	var wrapping:Bool = false;

	var capturingError:Bool = false;

	var lastErrorCode:Int = 0;

	var lastErrorMessage:String = "";

	var lastErrorStack:Bool = false;

	var lastErrorCaptured:Bool = false;

	var stackRefusals:Int = 0;

	public function new(facade:DBFacade, gmId:Int, fullInventory:Bool, charge:Float, onDone:Void->Void) {
		this.facade = facade;
		this.gmId = gmId;
		this.fullInventory = fullInventory;
		this.charge = charge;
		this.onDone = onDone;
	}

	/** How many chests of the kind the account holds, the dungeon summary's left out. */
	public static function count(info:DBInventoryInfo, gmId:Int):Int {
		var found = 0;
		var chests = info.chests;
		var i = 0;
		while (i < chests.length) {
			var chest = chests[i];
			if (chest != null && Std.int(chest.gmId) == gmId && !chest.isFromDungeonSummary())
				found += Std.int(chest.count);
			i++;
		}
		return found;
	}

	/** Every chest row of the kind, the dungeon summary's left out, in the order the account sends them. */
	public static function rowsOf(info:DBInventoryInfo, gmId:Int):Array<UInt> {
		var out:Array<UInt> = [];
		var chests = info.chests;
		var i = 0;
		while (i < chests.length) {
			var chest = chests[i];
			if (chest != null && Std.int(chest.gmId) == gmId && !chest.isFromDungeonSummary()) {
				var ids = chest.databaseIds;
				var j = 0;
				while (j < ids.length) {
					out.push(ids[j]);
					j++;
				}
			}
			i++;
		}
		return out;
	}

	public function start(amount:Int, heroId:UInt, heroSkin:UInt):Void {
		this.heroId = heroId;
		this.heroSkin = heroSkin;
		rows = rowsOf(facade.dbAccountInfo.inventoryInfo, gmId);
		total = amount < rows.length ? amount : rows.length;
		if (total < 0)
			total = 0;
		wrapParseError();
		step();
	}

	public function stop():Void {
		if (finished)
			return;
		stoppedByPlayer = true;
		buyRetryAt = 0;
		if (busy)
			return;
		retryAt = 0;
		finish();
	}

	public function update():Void {
		if (finished)
			return;
		var now = Timer.stamp();
		if (retryAt > 0) {
			if (!busy && now >= retryAt) {
				retryAt = 0;
				next();
			}
			return;
		}
		if (buyRetryAt > 0) {
			if (!busy && now >= buyRetryAt) {
				buyRetryAt = 0;
				next();
			}
			return;
		}
		if (!busy)
			return;
		if (now - waitingSince > TIMEOUT) {
			busy = false;
			failed = "TIMEOUT";
			finish();
		}
	}

	public function keysLeft():Int {
		var key = keyOf();
		return key == null ? 0 : Std.int(key.count);
	}

	public function goldLeft():Float {
		return facade.dbAccountInfo.basicCurrency;
	}

	/** What stopped the run, in the panel's words; null when it went through. */
	public function message():String {
		if (stoppedByPlayer)
			return "run_stopped";
		if (failed == null)
			return null;
		if (failed == "NO_KEYS")
			return "run_no_keys";
		if (failed == "BUY_FAILED")
			return "run_buy_failed";
		if (failed == "REJECTED")
			return "run_refused";
		if (failed == "TIMEOUT")
			return "run_timeout";
		if (failed == "BUSY")
			return "run_busy";
		if (failed == "STORAGE")
			return "run_storage_full";
		if (failed == "STACKS")
			return "run_stacks_full";
		if (failed == "GOLD")
			return "run_gold_short";
		if (failed == "PARTIAL")
			return "run_partial";
		return "run_stopped";
	}

	/**
	 * Whether a kind of chest needs a key to be opened. The item boxes do not: the game opens them
	 * without one, and their key is not a thing the shop sells.
	 */
	public static function needsKeyFor(gmId:Int):Bool {
		return gmId != SMALL_BOX && gmId != ROYAL_BOX;
	}

	/**
	 * Whether this kind of chest can give a weapon. The rarity chests can, and the item boxes only
	 * give stackables, so they never need room in the weapon storage.
	 */
	public static function givesWeapons(gmId:Int):Bool {
		return gmId != SMALL_BOX && gmId != ROYAL_BOX;
	}

	/** Whether the account has an empty slot for a weapon: `unequippedWeaponCount < storageLimitWeapon`. */
public static function weaponRoom(facade:DBFacade):Bool {
    var info = facade == null || facade.dbAccountInfo == null ? null : facade.dbAccountInfo.inventoryInfo;
    if (info == null)
        return true;

    try {
        var result:Bool = info.isThereEmptySpaceInWeaponStorage();

        var current:Int = info.unequippedWeaponCount;
        var max:Int = info.storageLimitWeapon;

        Log.write("[weaponRoom] Weapons: " + current + "/" + max + " | Remaining: " + (max - current) + " | Can receive: " + result);

        return result;
    } catch (error:Dynamic) {
        return true;
    }
}

	/**
	 * Whether opening this kind of chest still has something to give the account.
	 *
	 * A chest that gives weapons needs a free weapon slot: without one the server refuses the drop
	 * and the key or the gold spent on it is lost, so it stops there even if its stackables would
	 * still fit. A box of stackables keeps going while any of its drops fits.
	 *
	 * With the Full Inventory mod running the weapon storage is not a wall: that mod is there to
	 * take weapons past the limit, so only the stacks are checked.
	 */
	public static function canReceive(facade:DBFacade, gmId:Int, fullInventory:Bool):Bool {
		if (!fullInventory && !storageAllows(facade, gmId))
			return false;
		return givesWeapons(gmId) || LootTable.hasRoom(facade, gmId);
	}

	/**
	 * Whether the game itself would let a chest of this kind open now: its weapon-storage rule,
	 * which applies to every chest, the item boxes included.
	 */
	public static function storageAllows(facade:DBFacade, gmId:Int):Bool {
		var info = facade == null || facade.dbAccountInfo == null ? null : facade.dbAccountInfo.inventoryInfo;
		if (info == null)
			return true;
		try {
			return info.hasRoomToOpenChest(gmId);
		} catch (error:Dynamic) {
			return true;
		}
	}

	/** Why it cannot receive: the weapon storage or the stacks. Null when it can. */
	public static function blockedCode(facade:DBFacade, gmId:Int, fullInventory:Bool):String {
		if (canReceive(facade, gmId, fullInventory))
			return null;
		if (!fullInventory && !storageAllows(facade, gmId))
			return "STORAGE";
		return "STACKS";
	}

	/** Whether this kind of chest needs a key. */
	function needsKey():Bool {
		return needsKeyFor(gmId);
	}

	/**
	 * Whether the key of this kind of chest can be paid with gold: only the offers the shop sells
	 * can be bought, and the server refuses the others.
	 */
	function keyIsForSale():Bool {
		var offer = keyOffer();
		return offer != null && offer.Location == "STORE" && offer.CurrencyType == GMOffer.BASIC_CURRENCY && offer.Price > 0;
	}

	/**
	 * Whether the account can still take something this chest can give. A stackable the account
	 * holds to the top cannot be given again, and the server refuses the chest when that happens.
	 */
	function roomForLoot():Bool {
		return LootTable.hasRoom(facade, gmId);
	}

	/** Whether opening this chest would still give the account something. */
	function canStillReceive():Bool {
		return canReceive(facade, gmId, fullInventory);
	}

	function step():Void {
		if (finished)
			return;
		if (stoppedByPlayer || opened >= total) {
			finish();
			return;
		}
		// No rows left but some were busy: let openNext schedule the retry or close the run.
		if (rows.length == 0 && pendingRows.length > 0 && retryAt < 0) {
			openNext();
			return;
		}
		// Nothing this chest can give would fit the account: opening it would be refused, and the
		// key paid for it would be gold spent for nothing. A weapon chest needs a free weapon slot;
		// a box of stackables keeps going while any of its drops still fits.
		if (!canStillReceive()) {
			failed = blockedCode(facade, gmId, fullInventory);
			Log.write("no room: " + failed);
			finish();
			return;
		}
		if (needsKey() && keysLeft() <= 0) {
			if (bought < total && keyIsForSale() && goldLeft() >= price()) {
				buyKey();
				return;
			}
			failed = "NO_KEYS";
			finish();
			return;
		}
		// A chest the server charges gold for, the item boxes among them: with nothing to pay it
		// would be refused, and the run stops before it is even asked for.
		if (charge > 0 && goldLeft() < charge) {
			Log.write("no gold: " + Std.int(goldLeft()) + " < " + Std.int(charge));
			failed = "GOLD";
			finish();
			return;
		}
		openNext();
	}

	/** One open, whatever the key list says: it is the server that has the last word. */
	function openNext():Void {
		if (finished)
			return;
		var info = facade.dbAccountInfo.inventoryInfo;
		while (rows.length > 0) {
			if (opened >= total || stoppedByPlayer || failed != null) {
				finish();
				return;
			}
			var row:UInt = rows.shift();
			// The game's own open returns without calling back while that row has a request in
			// flight, which would leave the run waiting for its timeout: keep it for one retry.
			if (isPending(info, row)) {
				pendingRows.push(row);
				Log.write("busy row " + row);
				continue;
			}
			// The player or another mod may have opened it while this run was going.
			if (!rowExists(info, row)) {
				Log.write("row gone " + row);
				continue;
			}
			if (!canStillReceive()) {
				failed = blockedCode(facade, gmId, fullInventory);
				finish();
				return;
			}
			lastErrorCaptured = false;
			lastErrorStack = false;
			lastErrorCode = 0;
			lastErrorMessage = "";
			capturingError = true;
			busy = true;
			waitingSince = Timer.stamp();
			try {
				var done:Dynamic = onOpened;
				var failedCallback:Dynamic = function() {
					onOpenFailed(row);
				};
				info.openChest(row, heroId, heroSkin, done, failedCallback);
			} catch (error:Dynamic) {
				busy = false;
				failed = "REJECTED";
				finish();
			}
			return;
		}
		if (opened == 0 && pendingRows.length > 0) {
			failed = "BUSY";
			finish();
			return;
		}
		if (!retried && pendingRows.length > 0 && opened < total && !stoppedByPlayer && failed == null) {
			retried = true;
			var retryRows = pendingRows;
			pendingRows = [];
			rows = retryRows;
			retryAt = Timer.stamp() + RETRY_DELAY;
			Log.write("retry rows " + rows.length);
			return;
		}
		if (opened < total && failed == null)
			failed = "PARTIAL";
		finish();
	}

	static function isPending(info:DBInventoryInfo, row:UInt):Bool {
		try {
			return info.isChestRequestPending(row);
		} catch (error:Dynamic) {
			return false;
		}
	}

	/** Whether the account still holds that chest row. */
	static function rowExists(info:DBInventoryInfo, row:UInt):Bool {
		var chests = info.chests;
		var i = 0;
		while (i < chests.length) {
			var chest = chests[i];
			if (chest != null && chest.containsDatabaseId(row))
				return true;
			i++;
		}
		return false;
	}

	function buyKey():Void {
		var offer = keyOffer();
		if (offer == null || !keyIsForSale()) {
			Log.write("buy: no key offer for sale");
			failed = "NO_KEYS";
			finish();
			return;
		}
		Log.write("buy: offer=" + offer.Id + " price=" + offer.Price + " currency=" + offer.CurrencyType + " gold=" + Std.int(goldLeft())
			+ " keys=" + keysLeft() + " try=" + buyTries);
		busy = true;
		waitingSince = Timer.stamp();
		try {
			var accepted:Dynamic = onBought;
			var refused:Dynamic = onBuyFailed;
			StoreServices.purchaseOffer(facade, offer.Id, accepted, refused, 0, false);
		} catch (error:Dynamic) {
			Log.write("buy threw: " + Std.string(error));
			busy = false;
			failed = "BUY_FAILED";
			finish();
		}
	}

	/** The server accepted an open: its answer is already read into the account, so the next one goes. */
	function onOpened(row:Dynamic, details:Dynamic):Void {
		capturingError = false;
		stackRefusals = 0;
		busy = false;
		opened++;
		try {
			add(Loot.of(facade, details));
			facade.dbAccountInfo.inventoryInfo.removeChestRow(cast Std.int(row));
		} catch (error:Dynamic) {}
		next();
	}

	function onOpenFailed(row:UInt):Void {
		busy = false;
		capturingError = false;
		var captured = lastErrorCaptured;
		var stack = lastErrorStack;
		lastErrorCaptured = false;

		if (captured) {
			if (stack) {
				if (stackRefusals < STACK_REFUSALS) {
					stackRefusals++;
					rows.unshift(row);
					retryAt = Timer.stamp() + RETRY_DELAY;
					Log.write("open failed: -537 retry " + stackRefusals + "/" + STACK_REFUSALS + " row " + row);
					return;
				}
				failed = "STACKS";
				Log.write("open failed: -537 limit reached");
				finish();
				return;
			}
			failed = "REJECTED";
			Log.write("open failed: " + lastErrorCode + " " + lastErrorMessage);
			finish();
			return;
		}

		// No parse error captured (unexpected): use the account state as a fallback.
		if (!canStillReceive()) {
			failed = blockedCode(facade, gmId, fullInventory);
			Log.write("open failed: " + failed);
			finish();
			return;
		}
		if (givesWeapons(gmId) && !roomForLoot()) {
			failed = "STACKS";
			Log.write("open failed: stacks, weapon chest");
			finish();
			return;
		}
		failed = "REJECTED";
		Log.write("open failed: refused");
		finish();
	}

	/**
	 * The purchase was accepted. The game opens the chest right after buying its key without reading
	 * the key list again, and so does this: some offers, the item boxes among them, do not carry their
	 * key back in the account answer.
	 */
	function onBought(details:Dynamic):Void {
		busy = false;
		bought++;
		buyTries = 0;
		buyRetryAt = 0;
		var keys = keysLeft();
		Log.write("bought: keys=" + keys + " opened=" + opened + " bought=" + bought);
		if (keys > 0)
			next();
		else
			openNext();
	}

	/** A step from a server answer: a throw there would reach the game's own callback. */
	function next():Void {
		try {
			step();
		} catch (error:Dynamic) {
			busy = false;
			failed = "REJECTED";
			finish();
		}
	}

	/**
	 * The purchase failed: the RPC hands the fault over, as its error callback. The server may be
	 * busy for a moment, so the purchase is tried again a few times before the run gives up.
	 */
	function onBuyFailed(fault:Dynamic):Void {
		busy = false;
		var text = "?";
		try {
			text = Std.string(fault);
		} catch (error:Dynamic) {}
		Log.write("buy failed (" + buyTries + "): " + text);
		if (buyTries < BUY_RETRIES && !stoppedByPlayer) {
			buyTries++;
			buyRetryAt = Timer.stamp() + BUY_RETRY_DELAY;
			return;
		}
		failed = "BUY_FAILED";
		finish();
	}

	function add(item:Loot):Void {
		if (item == null || item.name == null)
			return;
		var i = 0;
		while (i < loot.length) {
			var existing = loot[i];
			if (existing.name == item.name) {
				existing.count = existing.count + 1;
				return;
			}
			i++;
		}
		loot.push(item);
	}

	/** Wraps the inventory's parse-error callback for the run, so the reason of a refusal is known. */
	function wrapParseError():Void {
		if (wrapping)
			return;
		wrappedInfo = facade.dbAccountInfo.inventoryInfo;
		if (wrappedInfo == null)
			return;
		originalParseError = wrappedInfo.mParseErrorCallback;
		if (originalParseError == null)
			return;
		wrappedInfo.mParseErrorCallback = function(error:Dynamic) {
			var code = 0;
			var message = "";
			try {
				code = Std.int(Reflect.field(error, "errorID"));
			} catch (e:Dynamic) {}
			try {
				message = Std.string(Reflect.field(error, "message"));
			} catch (e:Dynamic) {}
			var stack = code == -537 || StringTools.startsWith(message, "Open chest did not award anything for offer:");
			if (capturingError) {
				lastErrorCode = code;
				lastErrorMessage = message;
				lastErrorStack = stack;
				lastErrorCaptured = true;
			}
			// A -537 this run handles is not passed on: no "Error getting account info." popup.
			if (!stack || !capturingError) {
				if (originalParseError != null)
					originalParseError(error);
			}
		};
		wrapping = true;
	}

	function restoreParseError():Void {
		capturingError = false;
		if (!wrapping)
			return;
		if (wrappedInfo != null && originalParseError != null)
			wrappedInfo.mParseErrorCallback = originalParseError;
		wrapping = false;
		wrappedInfo = null;
		originalParseError = null;
	}

	function finish():Void {
		if (finished)
			return;
		finished = true;
		busy = false;
		retryAt = 0;
		buyRetryAt = 0;
		restoreParseError();
		Log.flush();
		if (onDone != null)
			onDone();
	}

	public function spendableGold():Float {
		return facade.dbAccountInfo.basicCurrency;
	}

	/** The key that opens this kind of chest, null when the account has none of its kind. */
	function keyOf():KeyInfo {
		var keys = facade.dbAccountInfo.inventoryInfo.keys;
		var i = 0;
		while (i < keys.length) {
			var key = keys[i];
			if (key != null && key.gmKey != null && Std.int(key.gmKey.ChestId) == gmId)
				return key;
			i++;
		}
		return null;
	}

	function keyOffer():GMOffer {
		var key = keyOf();
		return key == null ? null : key.gmKeyOffer;
	}

	function price():Float {
		var offer = keyOffer();
		return offer == null ? 0 : offer.Price;
	}
}