package mods.multi_chest_opener;

/**
 * One thing a chest of a kind can give: the stackable it is, how many of it the chest gives at
 * once, and how full the account's stack of it is right now.
 */
class Drop {
	/** The offer that carries this drop. */
	public var offerId:Int = 0;

	/** The stackable the drop is made of. */
	public var stackableId:Int = 0;

	/** How many of it the chest gives at once. */
	public var count:Int = 1;

	/** How likely it is, in the game's own table of drops. */
	public var probability:Float = 0;

	/** The stackable's name, as the game writes it. */
	public var name:String = "";

	/** How many of it a stack holds: 99 for nearly all of them. */
	public var limit:Int = 99;

	/** How many of it the account holds now. */
	public var have:Int = 0;

	public function new(offerId:Int, stackableId:Int, count:Int, name:String, limit:Int) {
		this.offerId = offerId;
		this.stackableId = stackableId;
		this.count = count;
		this.name = name;
		this.limit = limit;
	}

	/** Whether the account can still take that many of it. */
	public function fits():Bool {
		return have + count <= limit;
	}

	/** Whether that many of it would fill the stack to the top: the one it is short of. */
	public function completes():Bool {
		return have + count == limit;
	}
}
