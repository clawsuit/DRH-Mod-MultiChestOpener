# Multi Chest Opener

Open or abandon many chests at once from the town's inventory.

<!-- drh:show -->
Press **UNLOCK** on a chest in the town's storage and pick how many to open: from 1 to what your keys and gold allow, with the cost shown before you confirm. Press **ABANDON** instead and the same window discards the number you pick, with a second confirmation because it cannot be undone.

- Drag the slider or use **+** and **-** to pick the amount.
- **GAME WINDOW** hands the chest back to the game's own window, so you can buy keys with gems or see the normal reveal. In discard mode it is **ONE BY ONE**, the game's single-chest abandon prompt.
- If there is nothing to pay with, the game's own window opens directly.
- The keys you own go first. Past them the gold buys the rest, and spending gold always asks for a second press.
- The small and royal item boxes need no key, but the server charges their own price in gold when they open: the window shows it per chest and in total.
- With a full weapon storage the open run stops before opening anything and leaves the chests to you. This is the game's own storage check (`hasRoomToOpenChest`), applied to every chest, the item boxes included: when it fails, the window warns and disables OPEN, as it does for a Legendary chest.
- A purchase the server refuses is tried again a few times before the run gives up.
- Before a chest is opened the mod checks that the account can still take what it gives: a stack already at x99 cannot be filled again, and the server refuses such a chest. When nothing fits, the run stops without spending anything.
- The server's reason is read from the account error callback, not guessed. A `-537` (the chosen stack is full) is retried up to five times in a row, so a box of stackables keeps going while another of its drops fits and one stack at x99 does not end the run. Any other error stops the run.
- A weapon chest whose storage has no free slot stops at once, before another key or more gold is spent. A weapon chest that still has a weapon slot but whose stackables are all full stops as well.
- If the server refuses a chest for another reason, the run stops and says so.
- Chests the server is still busy with are retried once.

The loot comes as a grid with the icon of everything that dropped, its name in its rarity colour and its count. Rest the cursor on a weapon to read it as the game does: the icons of its abilities, its power in a red banner and the level it asks for. English and Spanish, switched by the **EN/ES** button and remembered by the mod.

It adds **no rows** to the game's settings menu.
<!-- /drh:show -->

## How to use

### Open
1. Open your inventory in town and pick a chest on the **LOOT** tab.
2. Press **UNLOCK** on the chest's card.
3. Pick the amount, press **OPEN**, and press again when the run spends gold.
4. The loot appears at the end as a grid of icons; more than 12 goes on another page.

The slider's maximum is what your keys and gold allow right now:

- the **keys** of that chest's kind;
- the keys you can **buy with gold**, while **PAY KEYS WITH GOLD** is on;
- and never more than the chests you own of that kind.

Small and royal item boxes need no key. The mod opens them the way the game does,
without buying a key: their key is not sold in the shop. The server charges their
own price in gold when they open, so the window shows that price per chest and in
total, and the run needs enough gold for it. If the account cannot pay for even
one, the game's own window opens instead.

### Abandon
1. Press **ABANDON** on the chest's card.
2. Pick how many to discard.
3. Press **ABANDON N CHESTS** and then **CONFIRM ABANDON N**. The second press is mandatory.

Only the town inventory's chests are affected. The dungeon summary's KEEP / DROP and UNLOCK stay native.

## Details

- Chests are handled one at a time against the server, waiting for each answer, so the inventory, keys and gold update as if you did it by hand.
- The window is centred on the game's 16:9 view. At 16:9 this is the same rectangle as `context.viewWidth` and `viewHeight`; at other window ratios the stage is clamped to 16:9, so the black bars are left out.
- The panel follows the game's look: a plate of dark wood under a gold rim, the title on a sign with its diamonds, the account's numbers as chips, the amount as a large numeral, and one gold action. Depth is made of flat layers, since a gradient fill would not compile in the batch the mods ship in.
- The per-chest reveal window is not shown when opening in bulk; the loot is shown at the end. Use **GAME WINDOW** for the normal reveal.
- Every visit starts at **1** chest; the amount is not remembered.
- The mod keeps only the panel language in `data/multi_chest_opener/settings.json`. It adds **no rows** to the game's settings menu.
- If something fails, it leaves a log in `data/multi_chest_opener/last.log`.

### The stacks

A stackable the account already holds to the top (99 of them, the limit of almost every stack) cannot be given again, and the server refuses the chest when the loot does not fit. The mod reads the game's own table of drops and checks the room before it opens anything:

- When something still fits, the run goes on. The window says which item would fill a stack exactly, the one the account is one short of.
- When nothing fits, the window says so in red and the **OPEN** button is disabled: no chest is opened and no gold is spent.
- A refused chest is reported as a refused chest, not as a full stack, when the stacks still have room.

## Requirements

- DRH 18 or 19 and the `api` mod 1.5 or a compatible later 1.x.
- It is an `extends` mod: it uses the game's own classes, so a big DRH update may break it.
- **Full Inventory** is optional. When it is loaded, the open run lets the server decide about a full storage, as that mod shows chests past the standard limit.