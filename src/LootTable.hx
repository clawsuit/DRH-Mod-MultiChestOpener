package mods.multi_chest_opener;

import facade.DBFacade;
import facade.GameMasterLocale;
import gameMasterDictionary.GMOffer;
import gameMasterDictionary.GMOfferDetail;
import gameMasterDictionary.GMStackable;
import openfl.Vector;

/**
 * What the chests of the game can give the account, and how much room it has left for it.
 *
 * The table of drops is the game's own, read from its data; the counts are the account's, read
 * live. A stackable the account already holds to the top cannot be given again, and the server
 * refuses the chest when that happens, so the room is checked before a chest is opened and
 * before a key is paid for.
 *
 * When the table cannot be read the mod behaves as it did before: everything is assumed to fit.
 */
class LootTable {
	/** The offers that give a stackable: the only drops that can fill a stack. */
	static var stackableOffers:Array<Drop> = null;

	/** The drops of each kind of chest, already read from the table. */
	static var byChest:Map<Int, Array<Drop>> = new Map();

	/** The stackables a chest of that kind can give, and how many of each. */
	public static function dropsOf(facade:DBFacade, chestId:Int):Array<Drop> {
		if (byChest.exists(chestId))
			return byChest.get(chestId);
		var out:Array<Drop> = [];
		try {
			var entry = dropEntry(facade, chestId);
			if (entry != null) {
				var list = allStackables(facade);
				var i = 0;
				while (i < list.length) {
					var drop = list[i];
					// The table writes the chance of each drop as a number of its own.
					var chance:Float = cast Reflect.field(entry, "id_" + drop.offerId);
					if (chance > 0) {
						var copy = new Drop(drop.offerId, drop.stackableId, drop.count, drop.name, drop.limit);
						copy.probability = chance;
						out.push(copy);
					}
					i++;
				}
			}
		} catch (error:Dynamic) {
			out = [];
		}
		byChest.set(chestId, out);
		return out;
	}

	/** The drops of that chest, with the account's counts of them. */
	public static function withCounts(facade:DBFacade, chestId:Int):Array<Drop> {
		var drops = dropsOf(facade, chestId);
		var info = facade == null || facade.dbAccountInfo == null ? null : facade.dbAccountInfo.inventoryInfo;
		var i = 0;
		while (i < drops.length) {
			var drop = drops[i];
			drop.have = info == null ? 0 : Std.int(info.getStackCount(drop.stackableId));
			i++;
		}
		return drops;
	}

	/** Whether the account can still take something that chest can give. */
	public static function hasRoom(facade:DBFacade, chestId:Int):Bool {
		var drops = withCounts(facade, chestId);
		if (drops.length == 0)
			return true;
		var i = 0;
		while (i < drops.length) {
			if (drops[i].fits())
				return true;
			i++;
		}
		return false;
	}

	/** The drops the account can no longer take: their stacks are already to the top. */
	public static function blocked(facade:DBFacade, chestId:Int):Array<Drop> {
		var out:Array<Drop> = [];
		var drops = withCounts(facade, chestId);
		var i = 0;
		while (i < drops.length) {
			if (!drops[i].fits())
				out.push(drops[i]);
			i++;
		}
		return out;
	}

	/** The drops that would fill a stack exactly: the ones the account is one short of. */
	public static function completing(facade:DBFacade, chestId:Int):Array<Drop> {
		var out:Array<Drop> = [];
		var drops = withCounts(facade, chestId);
		var i = 0;
		while (i < drops.length) {
			if (drops[i].fits() && drops[i].completes())
				out.push(drops[i]);
			i++;
		}
		return out;
	}

	/** The game's own row of the table of drops for that kind of chest. */
	static function dropEntry(facade:DBFacade, chestId:Int):Dynamic {
		var json = facade.gameMasterJson;
		if (json == null)
			return null;
		var rates:Array<Dynamic> = cast Reflect.field(json, "ChestDropRates");
		if (rates == null)
			return null;
		var i = 0;
		while (i < rates.length) {
			var entry = rates[i];
			if (entry != null && Std.int(Reflect.field(entry, "Id")) == chestId)
				return entry;
			i++;
		}
		return null;
	}

	/** Every offer that gives a stackable: the only drops that can fill one. */
	static function allStackables(facade:DBFacade):Array<Drop> {
		if (stackableOffers != null)
			return stackableOffers;
		var out:Array<Drop> = [];
		try {
			var offers = facade.gameMaster.Offers;
			var i = 0;
			while (i < offers.length) {
				var offer:GMOffer = offers[i];
				var details = offer.Details;
				var j = 0;
				while (details != null && j < details.length) {
					var detail:GMOfferDetail = details[j];
					if (detail.StackableId != 0) {
						out.push(dropOf(facade, offer, detail));
						break;
					}
					j++;
				}
				i++;
			}
		} catch (error:Dynamic) {}
		stackableOffers = out;
		return out;
	}

	/** One drop: the stackable of the offer, how many of it, and how many a stack holds. */
	static function dropOf(facade:DBFacade, offer:GMOffer, detail:GMOfferDetail):Drop {
		var stackable:GMStackable = cast facade.gameMaster.stackableById.itemFor(detail.StackableId);
		var limit = 99;
		var name = "";
		if (stackable != null) {
			limit = Std.int(stackable.StackLimit);
			if (limit < 1)
				limit = 99;
			try {
				var text = GameMasterLocale.getGameMasterSubString("STACKABLE_NAME", stackable.Constant);
				if (text != null)
					name = text.toUpperCase();
			} catch (error:Dynamic) {}
		}
		var count = Std.int(detail.StackableCount);
		if (count < 1)
			count = 1;
		return new Drop(Std.int(offer.Id), Std.int(detail.StackableId), count, name, limit);
	}
}
