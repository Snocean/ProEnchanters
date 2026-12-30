# ProEnchanters

Enchanting Assistance Add-On for players running enchanting services for other players.

If you find any issues feel free to join https://discord.gg/9CMhszeJfu and send a message in support.

## Update 15.2.9
- **Fixed** On clients in other languages (French, German, Spanish, Portuguese, Russian, Korean, Chinese), /peadvert and the PE Advert macro looked for the English channel names, so "trade" and the advert cycle found nothing (Trade is "Commerce" on a French client). Enchanting profession links shown in your language ("[Enchantement]") are now recognised too.
- **Fixed** A custom channel named "world" (or "WORLD") wasn't counted as World: channel names are now compared without case, and the English name works on every client next to your client's own ("world" and "Monde" on a French client). This is for the World channel in Settings > Invites, the advert cycle and /peadvert.

## Update 15.2.8
- **New** Customer Ratings: a "Rate" button on each work order (left of Minimize) opens a Rate pop up where you give the customer 1 to 5 stars and a note. It starts on 5 stars, so Save gives a good rating right away; click a star to give fewer. The button is coloured by their average rating, from red (1) to green (5) in half star steps, and its tooltip shows their rating, how many times you rated them and your newest note. Ratings are kept for all your characters.
- **New** Right-click menu: "Rate Player" opens the Rate pop up for that player. On by default; it can be unticked in Settings > General > Context Menu.
- **New** VIPs: Shift+click a work order's Rate button to make its customer a VIP (again to undo). A VIP's button says "VIP" in gold.
- **New** Settings > Invites > Customer Ratings: "Warn when a customer has a rating lower than:" (a number like 4 or 4.5; empty is off) warns you when such a customer whispers you, is invited, gets a work order or opens a trade with you (once every 5 minutes per player), with a line in chat and/or a sound. "Automatically PE Ignore players who I gave a 1 star rating" puts them on your Ignored Players list. "Notify when dealing with a VIP" does the same for your VIPs.
- **New** Settings > Sounds: "Low Rating Warning Sound" and "VIP Sound".
- **New** Data Center: "< Enchants Done >" in the bottom bar switches views. "< Customer Ratings >" lists everyone you rated (and your VIPs) with their average rating, how many ratings and your newest note, with a search box for a name. Click a customer for every rating you gave them, with the date and note, and the gold they traded you; click a rating to delete it, or "Clear Ratings" (click twice to confirm) to delete them all.
- **New** Data Center: "< Customer History >" lists your work orders, newest first, 50 a page (< Prev / Next >), with the customer, enchants done, the gold and which enchants. "Show: All" / "Show: With Enchants" hides the work orders where nothing was enchanted, and the search finds any text in a work order: a customer's name, an enchant like "fiery weapon", a mat or something said in chat. Click a work order to read every line of it, oldest first, to check what was traded and charged. The work orders are read in the background when the view opens (it says how far it got), so even a very long history doesn't freeze the game, and what was read is dropped again when the Data Center closes.
- **New** /perate <name> opens the Rate pop up for anyone, /pevip <name> turns VIP on or off.
- **New** Settings > Trades & Enchants > Trade window: "Turn off 'Use All Mats' after every trade". The trade window's "Use all mats?" turns itself off when the trade is done, and when a trade opens with someone other than the customer you ticked it for, so your own mats are only used for that one trade.
- **Fixed** Return Mats (and Give Items) didn't find mats kept in your reagent bag, so extra mats there (like Strange Dust) weren't handed back.
- **Changed** Work orders: the Minimize / Maximize button now says "Min" / "Max", and Req Mats sits next to the X, to make room for Rate. A long customer name in the title is cut short with "..." before the Rate button (hover it for the whole name).
- **Changed** The mats cost in enchant tooltips (15.2.7) turns itself on once when Auctionator or TSM is installed: Auctionator's when you have Auctionator (also when you have both), otherwise TSM's. If you already ticked one, nothing changes, and unticking it afterwards stays unticked.

## Update 15.2.7
- **New** A one time question for players who have "Filter requests for enchants I have not learned" off (it is on by default only for installs since 14.4.13): a small window asks whether to turn it on, after What's New is closed or when the main window opens. "Turn it on (recommended)" or "No thanks"; either way it is not asked again, and the setting stays in Settings > Invites > Triggers and Filters.
- **Fixed** Ignored Players (and Global Ignore List, when used) could still be invited when they were put on the list while their request was waiting: during the second or so a LayerCake relayed request is checked for reachability, or during your invite delay. Every automatic invite and pop up now checks the list again right before it happens, and a relayed line from an ignored player is skipped before the hidden reachability whisper is sent. Inviting them yourself (a click) still works.
- **New** Enchant tooltips can show what the enchant's mats cost, from Auctionator, TSM or both: Settings > Trades & Enchants > Enchant list, "Show the mats cost from Auctionator in enchant tooltips" and "Show the mats cost from TSM in enchant tooltips" (both off by default). Hovering an enchant button in the main window or the trade window then shows "Mats cost (Auctionator):" and/or "Mats cost (TSM):", each mat's price times how many the enchant needs (Auctionator: the last scanned auction price; TSM: DBMarket, its market value). Bind on Pickup mats are left out, and a line says when some mats have no price yet.
- **New** A "Prof Link" button at the top left of the Enchants window (hidden in crafting mode) sends your profession link to the focused customer, the way Shift+Click on an enchant sends a line: to your party or raid when they are in your group, otherwise as a whisper. Its message is the new "Prof Link Msg" in Settings > Messages (default "PROFLINK"), so it can be something like "Hey CUSTOMER, here are my recipes: PROFLINK".
- **New** Right-click menu: "Prof Link Msg" sends the player you right-clicked your Prof Link Msg, the same way (party or raid when they are in your group, otherwise a whisper). On by default; it can be unticked in Settings > General > Context Menu, where the entries now take two rows.
- **Changed** Settings: the Other Services tab now always shows. With experimental features off, clicking it opens the General tab scrolled to the bottom, where "Enable experimental features" is, with a note saying "Enable experimental features to enable Other Services".

## Update 15.2.6
- **Changed** What's New: the window still opens on a random tip, and Next Tip now goes through the tips in order (back to the first after the last), so you can read them all one after another.
- **Fixed** An error ("bad argument #1") in the trade window right after a /reload, when the game had not loaded the mats yet (opening a trade, or adding an enchant to their work order there). The mats now show by the names in the enchant list until the game has loaded them, and Announce Mats no longer errors in that moment either.
- **Changed** Question Triggers: the "Invite players who ask about an enchant I have learned" tooltip now reminds you to take "whisper inv to get started" (or a line like it) out of the answers when you turn it on.
- **Changed** The trade window's "Enchant price:" line uses each enchant's own Question Triggers price, the same way as the standard price: the enchant on their item; before that the enchants requested on their work order (with more than one, the total and each); with none requested, your standard price. Enchants marked free, or priced with something that is not an amount of gold, show no line.
- **Fixed** The "Enchant price:" line now follows changes while the trade is open, as each happens: an enchant added to or taken off their work order (right-click or the main window), an enchant put on their item, their gold and your prices in Question Triggers.
- **New** The trade window's Work Order / Materials button (Advanced trade window): right-click toggles the work orders' History: Show / Hide, Shift+Right-click their Details: All / Key, the same as those buttons on the main window.
- **New** When a Question Triggers answer adds the enchant to their work order or invites them, their line goes on the work order as "Ench detected msg: ...", like the "Invited from message:" line of the invite triggers (kept by Details: Key too).
- **Fixed** The trade window's Expense field (and its background) is drawn above the panel's text, so a long work order scrolls under it instead of over it.
- **New** The trade window's "Search enchants..." box also finds the short slot names of the compact buttons (CHST, BRCR, WPN, GLV, ...) and "1h" for the one-handed weapon enchants.
- **Changed** The Price button's message (Question Triggers, "Trade window Price button:") is now "Price for ENCHANT: COST" by default. If yours was still 15.2.5's "Price: ENCHANT COST", it changes to the new one; a message you wrote yourself stays.
- **Fixed** Compact trade window buttons: the text is centred again, with room on both sides for the casts-left number of BoP mat enchants (bottom left) and the high value coin (bottom right), so "20 Holy Dmg" is no longer drawn under the number.
- **Fixed** The generated filters and triggers missed requests with the number written after the stat, like "LF enchant spell power +30 on 1 hand" or "lf stamina 9 bracers": without the enchant learned they were let through by a trigger word like "ench" instead of filtered. The number is now also read before the stat ("30 spell power 1h").
- **New** Context Menu section in Settings > General (under Sounds). "Disable right click context menu?" moved here, and now takes effect straight away both ways, no reload.
- **New** "Context Menu Entries:" has a checkbox for each Pro Enchanters entry in the right-click menu; untick one to take it out. Invite Customer, Create Work Order, Focus Player and Temp Ignore are ticked by default.
- **New** Two more entries for the right-click menu, unticked by default: Auto Invite Msg whispers them your Auto Invite Msg without inviting, so you can invite them yourself after. No Enchant Found Msg whispers them Question Triggers' "No enchant found" message (the standard cost one when you have a standard cost). Hover their checkboxes to see the message they would send.
- **New** (Experimental) Give Items: with "Advanced trade window" on, the Return Mats button under the trade window becomes Give Items for a customer you have water, food or a crafted item for from Other Services. Each click puts in a stack of their water and of their food (the rank on their Mage Services row, or a lower one you have), the items you crafted for them, and the extra mats you are holding for them (Shift+Click: all of their mats). What is not in your bags, or does not fit, is listed in chat.
- **New** (Experimental) A craft is done once a trade gives them the crafted item: a "Crafted and given" line goes on their work order, and the mats it took come off what you hold for them. Until then those mats are not counted as extras by Return Mats.

## Update 15.2.5
- **New** Trade window (Settings > Trades & Enchants): "Put the enchant buttons on the left side of the trade window", for when the trade window is at the right edge of your screen. The convert buttons go with them.
- **New** Trade window: "Compact enchant buttons", two lines instead of three ("2H - Lesser Spirit" over "5 Spirit"), only as wide as the longest one, the text on the side next to the trade window. With an item in the trade every button is for that item, so the slot is left out ("Lesser Spirit").
- **New** Trade window: "Hide inactive suggested enchant buttons unless searched for" shows only the suggested enchants that are ready to cast; a search shows them all. The customer's requested enchants always show.
- **New** Trade window: "Enchant buttons shown", 3 to 15 (now 8 by default, was 10). While searching at least 8 show, so "stamina" with a chest in the trade lists every chest stamina enchant.
- **New** Trade window: "Disable convert buttons" hides the Convert essence buttons.
- **New** Trade window: "Advanced trade window" (off by default) puts Work Order, Return Mats and Price buttons next to a shorter Announce Mats button under the trade window.
- **New** Work Order button: the panel under the trade window shows the customer's work order instead of the mats (click Materials to go back). The view you pick stays for your next trades.
- **New** Return Mats button: click it to put the extra mats you are holding for the customer (more than their requested enchants need) from your bags back into the trade, so you can give back what they overpaid while you enchant their item. Shift+Click puts back all of their mats, to cancel.
- **New** Price button: whispers the customer the price (from Question Triggers) of the enchant on their item, or one line for each of their requested enchants that has a price. Its line is the new "Trade window Price button:" message in Question Triggers (default "Price: ENCHANT COST"; empty turns the button off).
- **New** The mats panel under the trade window starts with "Enchant price:" once a priced enchant is on their item (or your standard price before that). It is red until the gold they put in the trade covers it, then green. A price that is not an amount of gold ("tips welcome") shows no line.
- **Fixed** The information panel under the trade window scrolls (mouse wheel) when its text is longer than the panel; it used to be cut off.

## Update 15.2.4
- **New** Question Triggers: when a question names an enchant that comes in ranks but not which one ("need stam on bracer", "whats mats for superior stamina", "+9 stam"), the answer lists the versions you have learned, highest first, with their stats and price: the new "Not sure which rank (VERSIONS):" message ("Which one do you need? VERSIONS").
- **New** Question Triggers: a rank the item does not have is read as the highest one it does have below it: "major stamina boots" and "superior stamina boots" are Greater Stamina boots, "major int bracer" is Superior Intellect.
- **Changed** Question Triggers: when a message asks for two enchants and only one has a price ("+9 agi wrist and +4 stats"), the one with the price is answered, so they know what it costs.
- **Fixed** Your own Enchant Specific Triggers no longer win over a message that names another enchant more fully: with "stam bracer" set for Greater Stamina, "+9 stam bracer", "superior stam bracer" and "whats mats for superior stamina" are no longer answered (or invited) as Greater Stamina.
- **Fixed** "need 4 stats" and "how much 4 stats" are now read as +4 stats (Greater Stats chest); the 4 was read as "for".
- **Fixed** Spelling and grammar in the addon's text: windows, tooltips, instructions, chat messages and /pehelp ("Gold traded to you by players", "Thanks for using", "Mats Missing", "Left-click" and more). The default !help, !info and !addon replies are corrected too, unless you changed them. The language packs follow the new text.
- **Fixed** Language packs: the Gold Log window, the crafting button's tooltip and the expense box's tooltip are now translated too (they stayed in English).

## Update 15.2.3
- **New** Settings > Messages: "Send the plain text enchant names in their short form" (off by default, below the lowercase option). With plain text enchants on, "Hey I can do Enchant 2H Weapon - Mighty Healing Power" becomes "Hey I can do Mighty Healing Power".
- **New** Settings > Messages: "Solo Ench Msg", the line Shift+Click on an enchant sends (main window or work order), is now yours to edit. ENCHPLAIN is the enchant's name as text, ENCHSTATS its stats, ENCHANT the enchant as a link, MATS the mats it needs; CUSTOMER, PROFLINK, LOCATION and MAPPIN work too. The default sends the same line as before: "ENCHPLAIN ENCHSTATS Mats Required: MATS".
- **New** Bot Counter: a new button in the settings window (between Data Center and What's New, or /pebots) lists every player who called you a bot in whispers, party or raid chat ("you're a bot", "stop botting", "is this an auto reply?", "are you a real person?"), with their message. Kept for good, across all your characters. Right-click a line to remove it.
- **Changed** Triggers and Filters, "Filter requests that are likely from other cities" (enchanting): a city's short name anywhere in the message now counts as where the player is, so "lf ench crusader tb", "tb lf ench crusader" and "lf ench crusader @ tb" are filtered when you are in another city. A portal destination is not counted ("lf ench crusader and a port uc to tb", "-> tb", "tb port"), and "if" (Ironforge) still only counts in forms like "in if" or "at if".
- **Changed** (Experimental) One whisper for several services: when a message asks for more than one service (a portal and water, say), the invite whisper is now one whisper for all of them ("Invite sent! Portal to Thunder Bluff: 1g, water and food: 1g"). Edit it as "Reply, more than one service" on the Other Services page. A whispered welcome is one whisper too. Enchanting's whispers are unchanged.
- **Changed** (Experimental) Other Services now follow the Triggers and Filters options "Filter requests that are likely from other cities" and "Filter profession links". A message with a profession link is not answered by any service, and with other cities filtered, water and food, lockpicking and crafting are not answered for a player who names another city ("lf 55 mage water/food. TB" while you are in Undercity). Portals keep their own city rules, since a city there is usually where they want to go.
- **Fixed** The plain text settings now cover the messages that were written without links: Shift+Click on an enchant ("Enchant 2H Weapon - Spellblasting (+65 Spell Power) Mats Required: ..."), Mat's Missing, All Enchants Req, the !command replies and "not available" suggestions, and a mat the game has not loaded yet (Blood of Heroes stayed capitalized). Enchanting profession links get the short form too.
- **Fixed** Req Mats on a work order gave an error when one of the mats was not loaded by the game yet.
- **Fixed** A !command for an enchant you have not learned gave an error when its name is one word ("!enchant weapon - crusader").

## Update 15.2.2
- **New** Work orders: hover a customer's name on their work order for a quick view: their requested enchants in short form ("1H - Fiery Weapon, GLV - Healing Power") and the mats received / needed for them, like the trade window shows.
- **Changed** Work orders: the click help tooltip over a work order's text is gone. The clicks still work the same (click: focus the work order, Shift+click an enchant: link its mats, Ctrl+click: remove it).
- **New** Settings > General: "Enable experimental features", off by default. Features that are still being tested only work with it on.
- **Fixed** Gold per hour: an expense entered in the trade window now counts. Only the gold above the expense is a tip (20g in with a 13g expense is a 7g tip), for Gold/Hr, Last Tip, Session Tips, the time since the last tip, customers that tipped and the thank you message. A trade that only pays back the expense is not a tip, and an expense bigger than the gold comes off Gold/Hr like a manual expense. The expense is in the gold log too.
- **New** Settings > General: a short description of the current experimental features under "Enable experimental features", so you know what they are before turning them on.
- **New** (Experimental) The Portal Customers window is now the Mage Services window. A customer asking for water or food gets a row with Conjure Water and Conjure Food buttons (their spell icons, with the level the food or water needs beside them) for the highest they can use at their level. < > go a level down or up; each button stops at your highest rank of it. The buttons can always be clicked. A customer asking for a portal and water/food gets two rows.
- **New** (Experimental) Water and food price (gold and silver, 0 for free) on the Other Services page: one price for a customer's water and food, shown on their row, which lights up once they have traded you at least that much. A trade pays what they owe in the order asked (2g pays a 1g portal and 1g of water).
- **Changed** (Experimental) The Mage Services window opens by itself when a portal, water or food customer joins your group, and closes again once the last one is done (left your group, their work order closed, or taken off the list). Opened by hand with nobody on it, it stays open.
- **New** (Experimental) /pesvc level Name 54: test a customer's level for the water and food they can use (/pesvc mage opens the window).
- **Changed** Other Services (15.2.0) is an experimental feature: turn on "Enable experimental features" to get its Settings tab, and with it off it does nothing. Feedback on it is very welcome in the Discord.

## Update 15.2.1
- **Fixed** (Experimental) Portal Customers window: an error when a portal customer was added ("Cannot anchor protected frames to regions"), which left their portal button not working.

## Update 15.2.0
- **Note** Other Services is Experimental: it is still being tested with players, so expect changes. Everything in it is off until you turn it on, and your enchanting triggers, filters and messages are not changed by it.
- **New** (Experimental) Settings > Other Services: offer services besides enchanting. A mage gets "Mage Services: Portals | Water | Food", a rogue gets "Rogue Services: Lockpicking", and every character gets a Crafting line for their other profession (Blacksmithing, Alchemy, Leatherworking...). The class lines only show on that class.
- **New** (Experimental) Each service has its own built-in trigger words, your own trigger and filter words (with the same symbols as your enchanting words, like [tb*uc]), and its own reply, on the new Other Services settings page (button on the Other Services tab). A service's filters only stop that service. It reads the same chats as enchanting.
- **New** (Experimental) A player asking for a service is invited and whispered the service's reply instead of your Auto Invite Msg, and the request goes on their work order as a "Service:" line. A message asking for an enchant and a service gets one invite, the Auto Invite Msg then the service reply, and both on the work order.
- **New** (Experimental) Portals: the city is read from the message ("lf port to tb"). Requests from a city you are not in ("from uc", "uc - org", "in uc", or two cities one after the other when you are in neither: "tb=uc", "thunder ~ under"), for the city you are in, or for a portal you have not learned are filtered. A default price (gold and silver, 0 for free) and a price for each city.
- **New** (Experimental) Portal Customers window: opens when a portal customer joins your group, with a portal button for each. The button lights up once they have traded you at least the price (and they get a "paid" whisper); left click casts it once paid, Shift+left click casts it any time, right click takes them off the list. They leave the list when they leave your group. The game only lets a portal be cast from a click, so it cannot open by itself.
- **New** (Experimental) Welcome messages: a customer who asked only for services gets a services welcome in place of your enchanting welcome, then a welcome line for each service they asked for (a customer who asked for an enchant too gets your enchanting welcome, then the service lines). Each one can be edited or emptied on the Other Services settings page.
- **New** (Experimental) Minimap and Addon Compartment icon: Ctrl+Rightclick opens the Portal Customers window (mages).
- **New** (Experimental) Water and food: invites and work order lines, with the amount when they name one ("2 stacks").
- **New** (Experimental) Lockpicking: a price with a paid line on the work order. Type your lockpicking skill on the Other Services settings page (the game does not tell addons) and lockboxes it cannot open yet ("thorium lockbox") are filtered.
- **New** (Experimental) Crafting: "lf bs [Sulfuron Hammer]" or "lf blacksmith Sulfuron Hammer" invites when you know the recipe, with its mats in the reply and on the work order; items whose recipe you have not learned are filtered. Cooldown crafts can be asked for by name ("lf transmute", "lf mooncloth"). Mining counts too, for smelting ("lf someone to smelt dark iron"). Your profession is found from its spells, and your recipes are read from its window: open it once.
- **New** (Experimental) /pesvc: test commands to try the services without being a mage or a rogue (/pesvc test on, /pesvc chat Bob lf port to tb, /pesvc trade Bob 1g), and /pesvc info to see what the addon found on your character. /pesvc on its own lists them.
- **Changed** The settings window's tabs are a little narrower so the Other Services tab fits.

## Update 15.1.7
- **New** Settings > Messages: "Send materials as plain text rather than item links" and "Send enchant links as plain text rather than item links". Every message the addon sends (Shift-click on enchant buttons, Req Mats, trigger and Question Trigger replies, work orders and the rest) then names them without links: [Greater Eternal Essence] becomes Greater Eternal Essence. A link takes about 40 hidden characters of the 255 in a chat line, so far fewer messages are split over two lines. Both off by default.
- **New** Settings > Messages: "Send plain text materials and enchants as lowercase instead of capitalizing the first letter of each word" ("I can do enchant weapon - fiery, when you're ready trade me 1x greater eternal essence"). Only applies to the names the two settings above turn into plain text. Off by default.
- **Changed** The Question Triggers Test line and the Message Breakdown show the reply exactly as it is sent: with the plain text settings applied, and a reply too long for one chat line shown as its lines with a grey | between them.
- **Changed** Shorter default Question Trigger replies, without the player's name (the answer is whispered to them), so fewer answers go over one chat line and end with a single word ("ready") on a second line. Item links count with their hidden code, so a reply with mat links is much longer than it looks.
- **Changed** The new defaults: "I can do ENCHANT, when you're ready trade me MATS" / "I charge COST for ENCHANT, whisper inv to get started" / "I do ENCHANT for free + tips, when you're ready trade me MATS" / "ENCHANT needs MATS" / "I don't have ENCHANT, but here's what I do have: PROFLINK" / "I have ENCHANT but I'm out of MISSING right now, sorry!" / "See if I have what you need: PROFLINK" / "I charge COST, here's what I have (favorites are the most common): PROFLINK"
- **Changed** A reply too long for one chat line is split in its mats list, between whole mats: the first line ends with "..." and the next starts with "...", so the list reads as one ("... trade me 4x [Large Brilliant Shard], 12x [Greater Eternal Essence]..." / "...4x [Essence of Fire], 2x [Golden Pearl]"). Text after MATS in your own message stays with the last mat.
- **Changed** The version shown in the Credits window now always matches the installed version, and the one-time update check after installing a new version no longer prints to chat.
- **Note** Reply messages still exactly like the old defaults are changed to the new ones once; messages you changed stay as you wrote them. CUSTOMER still works in your own messages.

## Update 15.1.6
- **New** Enchants that need a Bind on Pickup mat (Spellblasting, Shield Critical Strike, Arcane Power and Holy Power gloves) only count as learned while a full set of their BoP mats is in your bags (the bank does not count). Without them, the experimental unlearned enchant filters filter requests for them, and the learned and favorite triggers and Enchant Specific Triggers do not invite for them.
- **New** Question Triggers: a question about such an enchant while you are out of its BoP mats is answered with the new "Learned, out of BoP mats (MISSING)" message, and nobody is invited or added to a work order for it. MISSING is the mats you are out of; the message can be changed under Reply messages.
- **New** Question Triggers: "Time delay before sending response (10 second max)" at the top of the window. Whole seconds from 0 to 10 (default 0: answer right away, as before). A short wait makes the answers feel less like a bot. When the answer also invites the player, the invite (and the work order) comes after the answer, with your "Time delay before sending invites" added on top: a 2 second response delay and a 2 second invite delay send the answer after 2 seconds and the invite after 4.
- **New** Generated filters for Enchanting items that are not enchants (rods, oils, wands, staves, librams, idols, totems, off-hands and the camping items), when this character has not learned their recipe. "lf enchanter for libram of infusion" is filtered without the Libram of Infusion recipe instead of inviting from "enchanter". An item is named by its full name, without "of" and "the" ("idol swiftness", "idol dream"), or flipped ("infusion libram"). They are never triggers or trade window buttons: "lf libram of infusion" could be someone looking to buy one. Part of the "filter enchants I haven't learned" setting, and listed in its window after the enchants: "Not learned (167 enchants / 82 craftables)".
- **New** A "Breakdown" button beside Test in the Triggers and Filters window. It opens the Breakdown page in the place of the Triggers and Filters window (like Question Triggers, with "< Back to Triggers and Filters"), with the same Player and message and its own Test button to work it out again: the overall result at the top, every filter that says no to the message, every trigger that hits it (your trigger words, Enchant Specific Triggers, favorite and generated triggers, invite words), and the enchant it names: how it was read, learned or not, its Bind on Pickup mats, your Enchant Specific Trigger words for it, which of its phrases are generated triggers or filters (and, for one you have not learned, the triggers it would get once learned), and the Question Triggers answer it would get.
- **Changed** The Question Triggers window opens tall enough to show everything down to the cost list without scrolling (a smaller size saved by an earlier version is replaced once). It is never taller than your screen; a size you drag it to after this stays.
- **Changed** Settings > Data Center opens in the place of the settings window, like its other pages ("Pro Enchanters Settings > Data Center", with "< Back to Settings"). /pedata still opens it as its own window.
- **New** The buttons of these enchants in the Enchants window and the trade window show how many casts the BoP mats in your bags are good for: on the coloured slot icon in the Enchants window, in the bottom left corner on the trade window buttons. The number goes down as you use the mats.
- **Fixed** Automatic messages (invite whispers, welcome and thank you messages, Question Trigger answers) could fall further and further behind in a busy group and seem to stop until a /reload. The addon sends its lines one after another, and waits for each to show in chat before sending the next. It did not recognise its own party and raid lines (WoW Forever gives addons only your first name), so every one of them held the next message for 2 seconds. Your own lines are now recognised at once, party and raid lines are not waited for when you are not in a group, and a whisper to someone who is offline no longer holds up the next message.
- **Fixed** The generated filters and learned triggers boxes (Triggers and Filters) cut long lists off: the game shows at most about 30000 characters in one text, and the "Not learned" list of a character who knows few enchants is longer than that. Long lists are now shown in pieces, so all of it can be scrolled to. The crafted items are listed after the enchants.
- **Fixed** A one-handed weapon in the trade window ("Will not be traded") was offered the 2H Weapon enchants too, for example 25 Agility 2H when the customer had traded in two sets of 15 Agility mats. One-handed and off-hand weapons now only get the Weapon enchants; two-handed weapons get both the 2H Weapon and the Weapon enchants.
- **Fixed** Requests that name a two-word stat by its first word only were missed: "do you have 20 nature to gloves?" for Natural Power (+20 Nature Dmg). The first word of a Dmg, Res or Spell Power stat now counts next to the item word, with or without the value ("20 nature gloves", "nature gloves", "15 fire cloak", "30 spell weapon"), and with only the value when no other enchant gives that much of it ("20 nature", but not if a cloak also gave 20 Nature Res). This works for triggers, filters and Question Triggers.
- **Fixed** The first customer to join (the one who forms a new group) sometimes got no welcome message and no work order. The game can take a few seconds to make you the leader of a new group, and the addon gave up after 1.5 seconds. It now waits up to 10 seconds, unless someone else leads the group.
- **Fixed** A customer who did not accept an invite (declined, missed it, or it ran out) and asked again later was invited without the invite whisper. A new invite now gets its message again; the whisper delay still applies.
- **Note** Your bags are checked again as soon as they change (BoP mats looted or used up), when you open the main window, turn on Auto Invite or Work while closed, open a trade and log in.
- **Note** For language pack users: update your language pack along with this version.

## Update 15.1.5
- **Changed** The unlearned enchant filters no longer filter amounts that no enchant gives: with +5 skinning learned, "lf +6 skinning" goes through again (often a typo), and with Greater Agility bracers (+7) learned, "lf 8 agi bracers" goes through. Higher enchants that exist are still filtered when you have not learned them, like "lf +10 skinning" (Advanced Skinning) and "lf 9 agi bracers" (Superior Agility).

## Update 15.1.4
- **New** Tag high value enchants (Settings > Trades & Enchants): a window where you tag the enchants worth asking more for, like ones with an expensive recipe or expensive mats. Type part of an enchant's name, pick it from the list, and it is added below with an x to take it off again. Any enchant can be tagged, learned or not, and the list is shared by all your characters.
- **New** Tagged enchants show a small gold coin in the bottom right corner of their buttons in the Enchants window and the trade window, and their tooltips get a gold "High value enchant: consider asking more" line.
- **Changed** The experimental unlearned enchant filters now filter enchants above the best one you know: "lf +10 skinning enchant" is filtered when you know Skinning (+5) but not Advanced Skinning (+10), the same for +5 herbalism and +5 mining. A stat amount that only one enchant gives works without the item ("lf 9 agi" is Superior Agility bracers).
- **Changed** In a set of the same stat on the same item, every amount above your highest learned one is filtered: knowing Greater Agility bracers (+7) but not Superior, "lf 9 agi bracers" and "lf 8 agi bracers" are filtered. Lower amounts are left as before.
- **Note** For language pack users: update your language pack along with this version.

## Update 15.1.3
- **Changed** Recovery, Revelation, Insight and Absorption (Minor, Lesser and Absorption) now count by their name alone in the experimental unlearned enchant filters and the learned enchant triggers: "LF recovery ench got mats" is filtered when you have not learned Recovery, without needing "weapon" in the message. "Mana regeneration" works alone too. Absorption alone is only used when none of the three Absorption enchants is learned.

## Update 15.1.2
- **Fixed** Question Triggers could answer your own lines and whisper the answer to yourself, for example a party welcome message with an enchant name in it ("CRUSADER mats + tip") every time someone joined. Your own lines are now recognised by who sent them, not only by your name, and an answer is never whispered to yourself.

## Update 15.1.1
- **New** "Enable a delay between inviting the same potential customer" (Settings > Invites, under the whisper delay, off by default): with Auto Invite on, a player the addon invited from Trade, Yell, Say or another channel (trigger words and Enchant Specific Triggers) is not invited from chat again until the delay is over. Their messages still go in the message log.
- **New** "Invite delay (minutes)": 1, 2, 3, 5, 10, 15 or 30 (3 by default).
- **Note** The invite delay ends as soon as they join your group, so a customer who gets an enchant, leaves and asks again in Trade is invited again. Whispered invites, Question Triggers, pop ups and right-click invites always go through and do not start it. With pop ups instead of Auto Invite nothing changes.
- **New** "Whisper delay (minutes)" for "Enable a delay between whispering the same potential customer for invites": 1, 2, 3, 5, 10, 15 or 30 (3 by default, as before).
- **New** The Msg Log shows your side of the conversation too: every whisper you send to a customer, typed by you or sent by the addon (Question Triggers answers, Enchant Specific Trigger messages, invite and welcome whispers), is logged under their name as "To [Name]: ..." with its time.
- **New** Your party and raid lines go in the Msg Log of each customer in the group (an open work order, or invited by the addon), as "[Party] [Your name]: ...". In "All" they show once. With no customer in the group they are logged under your own name as before.
- **Fixed** An invite whisper that was held back (the player was whispered a moment before) could go out minutes later, when the player was invited again some other way (right-click, /invite, a whispered "inv"). Now the invite whisper, or the Enchant Specific Trigger message, is only sent for an invite the addon sent a moment ago, and a whispered "inv" never gets one.
- **New** Location button (map icon) in the top left of the pop ups: click it to look up where the pop up's player is (a /who for their name). Their zone shows as "In: Zone" left of the first button (Invite, Accept, Expense or Create) and stays with that pop up when you go to another one with Prev / Next and come back. Shows "Not found" for a player who is offline, on the other faction or not listed, and "No answer, try again" if the game does not answer in time (it only allows a /who every few seconds).
- **New** "Debounce Timer (seconds)" under "Debounce thank you messages" (Settings > Messages): how long the thank you waits for more trades before it goes out, 1 to 300 seconds (7 by default, as before).
- **Fixed** A tip changed during the trade could be logged and thanked for the old amount ("Thanks for the 1g tip" after 3g was traded). This happened when both players had accepted once but the trade did not go through, for example when the customer changed the gold just as you accepted. The trade is now read again when someone accepts again, so the gold log and the thank you show the amount that was actually traded.
- **Note** For language pack users: update your language pack along with this version.

## Update 15.1.0
- **New** Window scale (Settings > General > Windows and display): makes every Pro Enchanters window bigger or smaller, the window, its buttons and its text together, on top of the game's own UI scale. Pick 75%, 85%, 100%, 115%, 130%, 150%, 175% or 200%, or Auto.
- **New** Auto window scale: when the game's UI is scaled down for a big screen (1440p, 4K, pixel-perfect scales), the windows grow back to the size they have on a 1080p screen. It is never smaller than 100% and follows changes to the game's UI scale.
- **New** /pescale 115, /pescale auto, and /pescale on its own for 100%: also a way back if a big scale puts a window off your screen.
- **Note** The panel on the trade window is not part of the window scale: it always matches the trade window's own size, so it stays exactly as wide as the trade window with its buttons in proportion.
- **New** The main window can be made wider as well as taller with its bottom-right corner (455 to 1100 wide). The work orders, their title bars, history text and the bar above them follow the width, and minimizing, closing, scrolling and Create/Enter keep working at any size.
- **New** The Enchants window can be made wider with its bottom-right corner: the enchant buttons fill extra columns (up to 4), left to right and then down, so your favorites stay at the top.
- **New** Settings, Gold log, Message log, Ignored players, Whisper !commands, Enchant triggers, Question triggers and What's New can be made wider and taller with their bottom-right corner. Triggers and Filters can be made wider (its lists sit at fixed places). The sizes are kept between sessions.
- **New** Reset window sizes (Settings > General > Windows and display) puts every window back to its normal size.
- **Changed** The message log's right-click menu opens at the mouse at any window scale.
- **Fixed** A favorite's star could stay stuck in the Enchants window (often at the top) after the enchant was taken off with Ctrl+Shift+Alt-click, and a favorite this character does not have could show its star on another enchant. The star and info icon now hide with their enchant.
- **Fixed** A customer who asked for an enchant with an Enchant Specific Trigger, then asked again for something without one (Crusader, then a neck Agility enchant two minutes later), got the first enchant's message again. The newest request decides the invite whisper now: another trigger line's message, or the Auto Invite Msg. The enchant they asked for first still goes on their work order.
- **Changed** The Enchants window is at least 240 wide, so the Clear button always sits inside its border.
- **Fixed** Question Triggers with "Add that enchant to their work order" on: asking about the same enchant again ("can you do crusader?", then "how much for crusader?") added it to their work order a second time. It is added once while it is still on their open work order.
- **Note** For language pack users: update your language pack along with this version.

## Update 15.0.4
- **New** Settings > Messages > Advertisements replaces the "Create advert macro" button. "Generate advertisement line" makes your ad from your favorite enchants (the same text the macro used to have, without /peadvert trade) into a box where you can edit it. The ad is kept per character.
- **New** "Update advertisement automatically when your favorites change" (off by default): favoriting or unfavoriting an enchant updates the enchants in your ad. Only that part changes, the rest of your text stays as you wrote it.
- **New** "Channels to advertise to": Trade Chat, Yell, Say, Current City, LFG Chat, Local City Defense, World and Services. Only Trade is ticked to start with, which is what the macro did before.
- **New** /peadvert cycle, and "Create advert macro" now makes the "PE Advert" macro with it. Each press posts your ad to one channel, as the game allows one channel message per key press: the first ticked channel, in the order above, that you are in and that is ready. Press it a few times in a row to post to each channel. Channels you are not in (Trade outside a city) are skipped, so no press is wasted.
- **New** Shift+Click the "Pro Enchanters - Work Orders" title of the main window to advertise, the same as pressing the PE Advert macro, for players who would rather not have another macro on their bars. Its tooltip shows it.
- **New** "Advertisement cycle timeout (seconds)" (90 by default, 10 at least): each channel gets your ad at most once in that time. When every channel has had it, pressing the macro posts nothing and tells you "all channels messaged, please wait for next cycle before advertising again" with the time until the next channel is ready.
- **Note** If you already made a "PE Advert" macro, its ad is copied into the new box the first time you log in on that character. A macro with several /peadvert lines: the first line's ad is copied and every channel the lines posted to is ticked (guild, party, raid and channels not in the list are told in chat), and lines with a different ad are printed in chat so you can merge them into the box. The macro itself only changes to /peadvert cycle when you click "Create advert macro" again, and any lines of yours it replaces are printed in chat so nothing is lost. /peadvert <channel> <text> works as before.
- **Fixed** Chinese, Taiwanese and Korean clients: "ProEnchantersUIFont:SetFont(): Invalid font asset (): file not found" on login. The addon gave these clients an empty font name (PT Sans has no Chinese or Korean letters), which the game now treats as an error. They now use the game's own font for their language.
- **Note** For language pack users: update your language pack along with this version.

## Update 15.0.3
- **New** A bar above the work orders, under the Customer row, with five buttons whose text shows what they do or what is set. Min All / Max All minimizes every work order, or opens them all again when they are all minimized. Min Done minimizes every work order that is Done: every requested enchant has been put on in a trade (or none were requested), so the customers still waiting on an enchant stay open. Done is not closed: the work order stays in the list, minimized, until you close it. Custom Requests are not counted, as the addon cannot tell when one is done.
- **New** Details: All / Key on the work order bar. Key shows only the invite message, requested enchants and Custom Requests (trade, mats and gold lines are hidden). Requested enchants can still be Shift or Ctrl+Clicked as before.
- **New** History: Show / Hide on the work order bar. Hide shows only the work order you are working on, nothing before its last "End of Workorder" line, so repeat customers no longer have long work orders full of earlier visits.
- **New** Size: Full / Compact on the work order bar. Compact work orders are half as tall, to see more of them at once. Switching Details to Key also switches to Compact (and back to All, back to Full); change Size back any time.
- **Note** The buttons only change what is shown: nothing is taken out of the trade history, and switching back shows everything again. Your choices are kept between sessions. Hover over a button for what it does (with tooltips on).
- **New** Settings > General: "Move your trade partner's work order to the top (most recently traded first)?" When you open a trade, that customer's work order moves to the top of the list, opens if it was minimized, and the list scrolls to it. It stays there after the trade, so the work orders are listed by who you traded with most recently (customers you have not traded with yet stay below, oldest first). Off by default: work orders stay oldest first as before.
- **Changed** Typing a customer's name and pressing Create or Enter opens their work order if it was minimized, and the list scrolls to it as before.
- **Changed** Work orders are placed by one layout instead of each one moving the others when it is minimized, opened or closed, so they always line up, also after closing a minimized one. When the list gets shorter (a work order closed or minimized, Finish All, Compact) while it is scrolled down, it scrolls back up so it never shows only empty space.
- **Fixed** Question Triggers could answer your own messages: on WoW Forever, where names are "First Last", it did not recognise your own name, so a line of yours in party, raid or guild chat that looked like a question (an advert like "can do crusader 5g, can you believe it?") got your price whispered to yourself, and that whisper then got answered again a minute later. Your own lines and whispers to yourself are never answered now.
- **Fixed** Question Triggers no longer answers a line the addon sent itself when it comes back to you, or the automatic answers of another enchanter's Question Triggers (with the default messages), so two Pro Enchanters users can no longer answer each other's answers.
- **Changed** Question Triggers no longer answers whispers about selling or finding a formula, like "WTS [Formula: Enchant Weapon - Crusader]" or "anyone know where crusader drops?". Questions like "do you have the formula for crusader?" are still answered.
- **Fixed** The trade window now always matches the work order of the player you are trading with. Taking a requested enchant off while trading (Ctrl-click on its REQ ENCH line in the work order, or Ctrl-click on Req Mats to take them all off) left its button and mats in the trade window, and an enchant added by Question Triggers during a trade did not show until something else refreshed it. Every way of adding or taking off a requested enchant now updates the trade window straight away.
- **Changed** The raid icon button's tooltip now shows at the top right of the button, like the rest of the addon's tooltips.
- **Note** For language pack users: update your language pack along with this version. Older packs show every line of a work order whatever Details and History are set to.

## Update 15.0.2
- **Fixed** A reply too long for one chat line could reach the other player in the wrong order, like a Question Triggers answer whose second half ("Righteous Orb, and whisper me inv when ready") arrived before the first. The addon sent both lines in order, one right after the other, but lines that reach the server in the same moment are not always passed on in that order. Now every whisper, party, raid and guild line the addon sends waits until the game shows the line before it as sent (your own "To Bob: ..." line in chat), or 2 seconds if it never does (the player went offline). This covers Question Triggers answers and every other message sent in more than one line, like "mats req:" and its list. A single line still goes out right away; say, yell and channel lines are never held back.
- **Changed** The trade buttons now load inside of instances so that you can quickly use trade enchant buttons inside of raids (These buttons are no longer secure action buttons in WoW forever so it no longer needs to be restricted, however the essence conversion buttons do and are still hidden when inside instances).

## Update 15.0.1
- **Changed** The default filter "all" is now the whole word [all], so it no longer filters "small enchants", "install", or misspelled requests like "lf healling bracers" and "lf lifestealling", and "lf +4 all stats chest" and "all res cloak" are let through by it. Lists that have "all" get it changed to [all] once when you update; nothing else in your list is changed. Two new default filters, [learn] and [craft], filter "where do i learn crusader" and "lf bs to craft fiery weapon", and "pst" is no longer a default filter (so "LF ENCH PST" gets through on new installs; a list that already has pst keeps it).
- **Changed** Invite words are whole words now: "inv" no longer invites someone who whispers "i invited you", "inventory full" or "did you see the invasion", and punctuation around it is fine: "(inv)", "inv?", "inv,pls". "invite" is a default invite word, and lists that have "inv" get "invite" added beside it once, so "invite me" still invites. "inv" still does not match "!inv" (add "!inv" for that).
- **Changed** Question Triggers never answer with an enchant for a different item than the one the message names: "superior def bracers" is the Superior Deflection bracer (no longer the Superior Defense cloak), and "greater stats bracer", which no enchant is, gets the no enchant found message. A name that fits more than one item with no item named, like "can you do greater stamina?" (boots, bracers, chest and shield), also gets the no enchant found message instead of a guess. A weapon enchant on a two-hander or an off-hand weapon is fine: "crusader for my 2h", "mighty int on my staff", "crusader on my offhand".
- **Changed** The generated filters and triggers, Question Triggers and Enchant Specific Triggers read more ways of writing enchants. Tiers: mjr, mnr, lessr, grter, great, super, infr, excel, mght, adv and more ("mjr stam chest" is Major Stamina, no longer plain Stamina). Stats and short typos: intelligence, sprit, spirt, stma, satm, stm, agl, stren, stat, sttas, pwr, absorb, mp5 and mana regen, crit, herb, riding, fr (fire resistance), "fire dmg gloves" for Fire Power, life steal, demon slaying, icy weapon. Items: staff and polearm (2h), dagger, sword, mace and axe (weapon), mh (1h), bracelet, chestpiece, robe, ammy, gauntlets, clok, bots, and "oh" for off-hand right next to int, spirit or wisdom ("sup int oh"). And "def" on bracers and necklaces is Deflection ("def bracer", "sup def bracers"), "armor" on cloaks and shields is Defense and Protection ("armor cloak", "lesser armor shield").
- **Changed** Generated triggers also use the short ways of asking, like "lf int weapon" or "lf def bracer", when every enchant they could mean is learned. A stat value two enchants of the same item both give ("+3 int bracers" is Minor and Lesser Intellect) triggers with either one learned, and Question Triggers answers with the learned one (the higher one when both are).
- **Changed** Enchant Specific Trigger words are read the way the generated triggers read requests, in the order you wrote them: "stam boots" also matches "stamina boots", "stam boot", "stam on my boots" and "stam-boots". Words with the [ ] * # ^ $ symbols are still matched exactly as typed.
- **Changed** Trigger words also find "lfench", "LFE" (lf enchanter) and the common misspellings "encahnter", "echanter", "enhcanter".
- **Changed** Question Triggers knows more quickly typed questions: "can yuo", "do yuo", "canyou", "how muhc", "hwo much", "what mtas", "matz", "reagnets", "materails", "is crusader possible", and an enchant with pls/please ("inf stam bracer pls") is a "can you".
- **Fixed** "crusader aura" and "crusader strike" are no longer read as the Crusader enchant ("lf paladin with crusader aura").

## Update 15.0.0
- **New** Question Triggers, a new button beside Enchant Specific Triggers in Settings > Triggers and Filters. It answers the questions customers ask, mostly in whispers: "can you do crusader?", "how much for 7 agi gloves?" or "what mats for fiery?". Each kind of question has its own words (yours, plus a built-in list of common ways of asking you can turn off, like "can u", "do u", "whats mats", "reagents 4", "hm for"; a message that names an enchant with a ? or lf/need/want/wtb in it counts as "can you", and "have mats" is not a mats question), and the enchant in the question is read like the generated triggers read requests: by its name, short name, stats, a link, or your Enchant Specific Trigger words. The reply is one of your messages, with CUSTOMER, ENCHANT (its link), COST, MATS and PROFLINK filled in. When the enchant has a price (its own cost or the standard cost), every question about it except "what mats" gets the price message, so nobody is told to trade or invited before they know the cost. With no price, or Charge for? unticked, "can you" gets the can you message and "how much" the no cost message. There are also messages for the mats, an enchant you have not learned, and a question with no enchant in it (with and without a standard cost). Leave a message empty to not answer that case. Set a standard enchanting cost, and your own cost for any enchant (or untick Charge for? to do it for free). Whispers and party and raid chat are watched (customers often ask there once they have joined), guild chat can be too, and "Whisper responses instead of using party or guild chats" (on by default) answers those with a whisper. It can also invite the player and add the enchant to their work order when the question is about an enchant you have learned. A Test line shows what a message would get. Off until you tick "Answer questions"; it only answers while Work While Closed is on or the main window is open, the same question from the same player once a minute, and never your Ignored Players.
- **Changed** Mining, Herbalism, Skinning and Fishing on their own no longer count as an enchant request in the generated filters and triggers ("lf mining partner"); "mining gloves" still does.
- **Fixed** "lf spell power neck" and "lf spell power 1h" were not filtered or triggered by the generated filters and triggers, as the healing enchants' extra spell power made them look like they could be those. Only an enchant's first stat counts now.
- **Fixed** Right after starting the game, a mats list (Shift+Click on an enchant, and the MATS of a Question Triggers answer) could show "1x Unknown" for materials the game had not loaded yet. All enchanting materials are now asked for as soon as you enter the world (and once more 10 seconds later), a material that still has not loaded shows its name instead of Unknown, and a Question Triggers answer with MATS in it waits up to 2 seconds for its materials so they are links.
- **Note** Question Triggers is in a new file (QuestionTriggers.lua): restart the game after updating, a /reload does not load new files.
- **Changed** The generated filters and triggers (and Question Triggers) read the short stat names as the full ones, so stam, agi, str, int, spi, def and res match Stamina, Agility, Strength, Intellect, Spirit, Defense and Resistance in enchant names, and the short tiers too: inf, lsr, sup, maj, min and gr are Inferior, Lesser, Superior, Major, Minor and Greater ("chest inf stam" and "inf stam chest" are both Inferior Stamina). A plural is read too: "inf stams", "crusaders". Little words between the parts of a request are passed over too: "inferior stam on chest", "agi on my cloak" and "crusader on my weapon" now read the same as without them.
- **New** Shift+Rightclick on an enchant in the Enchants window sends its clickable Enchanting link, like [Enchanting: Enchant Chest - Inferior Stamina], to your focused customer the same way Shift+Leftclick sends the mats: a whisper with "Whisper mats" on, your party or raid when they are in it, otherwise a whisper. The link comes from the game each time you click, so chat lets it through. Rightclick without Shift still adds or removes the favorite.
- **New** Crafting mode buttons do the same: Shift+Rightclick sends the recipe's clickable link, like [Tailoring: Bolt of Linen Cloth]. Adding one to the craft amount moved from Shift+Rightclick to Shift+Ctrl+Rightclick; Ctrl+Rightclick (one less), Alt+Rightclick (back to 1) and Rightclick (the most you can craft) are unchanged.

## Update 14.4.13
- **Fixed** "Filter requests from enchants I do not have learned" missed spell power and healing weapon requests written the usual way, like "lf 30sp weapon" or "LF healing 1h". The generated filters (and the generated triggers) now read sp, 30sp, spellpower and spell dmg as spell power, heal as healing, and Healing Power enchants can be asked for as just healing ("healing bracers", "55 healing weapon").
- **Changed** The generated filters and triggers understand more ways of writing an item: 1 hander, one hand, main hand and mainhand all mean 1h, 2 hander and two handed mean 2h, off hand means offhand, and common typos like wapon, bracr, cloack, sheild or neckless read as the item. A longer word one letter off (crusdaer, heling) reads as the word it was meant to be. Numbers written onto a stat work too (9stam, 25agi).
- **Changed** A 2H enchant also counts as a "weapon" enchant in the generated filters, so "weapon 25 agi" can be the 2H Agility enchant, and a weapon request that a 2H enchant you know could answer is not filtered out.
- **Changed** The hidden version check channel is joined later: 15 minutes after you log in, and only once no other channel has been joined for 30 seconds, so it no longer takes the number of one of your own channels. It is not joined at all when it would leave you fewer than 2 free channels; the version check still works through your guild.
- **Changed** Trigger and filter words are plain text now, except for a few symbols that work the same in both: [ ] for "only as its own word" ([2%] catches 2% but not 12% or 20%), * for anything in between, the new # for any number ([#% crit] catches 1% crit up to 99% crit), and ^ or $ at the very start or end for "the message starts / ends with it". Every other character just means itself, so words like 2%, (lol or :) work as typed and can no longer be "unfinished". Put % in front of a symbol to use it as plain text, like %* or %#. A space in a word also matches several spaces. The hover help on Filtered Words and Trigger Words lists the symbols.
- **Changed** Your saved words are not changed and keep working. Words using Lua pattern codes, like %d+g, still work the old way, and escaped ones like 2%% or %( mean the same as before.
- **Changed** For new users the Generated Filters and Triggers are on by default for your learned enchants and your current city.
- **Fixed** The result of the Test button in Triggers and Filters could run past the bottom of the window, depending on which generated filter and trigger options were on. It now sits right below the Test Message box, and the window grows when a result needs more room.

## Update 14.4.12
- **New** The raid icon setting works on WoW Forever, and is now called "Raid Icon Button" in Settings (it was "Auto Raid Icon"). The game only lets a raid icon be set with a click there, so when a customer joins your group a glowing button with your chosen icon appears near the bottom of the screen: click it to put the icon on yourself and it goes away. Once clicked it doesn't come back while that group lasts (the game doesn't let addons read your icon there, and setting it again would take it off), and it never appears with the dropdown set to None. Right-drag moves it (the spot is remembered) and right-click hides it until the next customer. In combat it waits until combat ends.
- **Fixed** Changing the raid icon in Settings only took effect after a /reload.
- **Fixed** On Classic clients, the raid icon could be taken off you again when another customer joined, as setting the icon you already have removes it.

## Update 14.4.11
- **Fixed** With WoW Forever's Gamepad UI on (Options > Gameplay > Gamepad), opening a player's menu with the controller (Y / triangle) broke that menu and showed "Interface action failed because of an AddOn". The game's gamepad code can't handle entries that addons add to its right-click menus (this happens with every addon that adds them), so while the Gamepad UI is on Pro Enchanters no longer adds Invite Customer, Create Work Order, Focus Player and Ignore to those menus. With keyboard and mouse they are there as before. "Use your current target when creating a work order with an empty customer name" in Settings still lets you start a work order for your target with the controller.
- **Fixed** A right-click menu with no player name in it could cause a Lua error from the Pro Enchanters entries. Those menus now get no Pro Enchanters entries.
- **Changed** With the Gamepad UI on, the main window is no longer on the game's list of windows that close with Escape, as the controller's own close code can be blocked by addon windows on that list. "Close main window on Escape press?" is greyed out there with a note: use the Close button. Your choice is kept for when you play with keyboard and mouse.
- **Changed** With the Gamepad UI on, the "Open Pro Enchanters" button on the Pro Enchanters page of the game's Options opens the main window without closing the game menu and Options for you, as windows an addon closes can't be closed by the controller afterwards. Close them as usual.

## Update 14.4.10
- **Fixed** Players on another ruleset could still get an invite or a pop up from requests relayed by LayerCake, when the relayed line did not say which ruleset it came from (for example from players still on an older LayerCake). Before a relayed request becomes an invite or a pop up, Pro Enchanters now checks that the player can be reached, with a hidden addon whisper nobody sees. If the game answers that no such player is playing, the request is dropped without any message in chat, and that player's relayed requests are skipped for 30 minutes. The check takes about a second and a half, and players who pass it are not checked again for 5 minutes. Requests from your own Trade chat are not checked and are invited right away as before.

## Update 14.4.9
- **Fixed** Requests relayed by LayerCake from another ruleset (PvP, PvE, Roleplay or Roleplay PvP) no longer invite the player or open a pop up. Those players can't be invited or whispered from your ruleset, which is why the invites failed with "No player named ... is currently playing". Pro Enchanters now reads the ruleset LayerCake puts on every relayed line, and for older LayerCake versions that don't add it, the ruleset the relaying player gave in their LayerCake check-ins. Requests LayerCake marks as coming from the other faction are skipped too.
- **Fixed** A player relayed by LayerCake could be invited over and over, once every time they repeated their request, with the game answering "No player named ... is currently playing" each time. When the game says it can't find a player the addon just invited, their relayed requests are now skipped for 30 minutes, and a line in chat says so once. If they talk in your own Trade chat or whisper you, they are invited normally again right away. Your ignore lists are not changed.

## Update 14.4.8
- **New** "Invite Customer" in the Pro Enchanters part of the right-click menu invites the player through the addon, so they get the welcome message even with "Do not send a message when a player is manually invited" on. The game's own Invite in the same menu stays a manual invite.
- **Changed** "Delay work order creation on non-addon invited players" now does what it says: players the addon invited get their work order as soon as they join, and only players you invited by hand get the work order pop up. The welcome message goes out as soon as the player joins either way.
- **Fixed** With Work While Closed and "Send the Party Welcome Msg in a whisper" on, the welcome message was never sent when a player joined your party.
- **Fixed** With "Do not send a message when a player is manually invited" on, players the addon invited could miss their welcome message: when their name was written differently by different parts of the addon, when you /reloaded between the invite and the join, when your party was turning into a raid, or when the first player joined a new party before the game had marked you as its leader. An addon invite now counts for 5 minutes, so someone who declined it and was later invited by hand is treated as a manual invite.

## Update 14.4.7
- **New** What's New window: it opens the first time you open the main window after an update, with the patch notes and a random tip for using Pro Enchanters. You can open it any time with the What's New button at the bottom of Settings or with /pewhatsnew, and tick "Don't open this window after updates" in it if you would rather it never opened by itself.
- **New** Data Center button at the bottom of Settings (the same window as /pedata).
- **New** Triggers and Filters has a new option, "Filter profession links (helps filter other enchanters from triggering)": messages with a profession link in them (Enchanting or any other profession) are ignored. It shows as trade: in the Generated Filters box. Off by default.
- **Changed** The generated filter and trigger options in Triggers and Filters are no longer marked Experimental.
- **Changed** The Thank You message debounce timer is now 7 seconds instead of 10.
- **Changed** Automatically syncing the enchant list to your learned recipes is now on by default, and this update turns it on once for every character. You can turn it off again in Settings > Trades & Enchants.

## Update 14.4.6
- **New** Version check: once per login or /reload, Pro Enchanters checks with other Pro Enchanters users (through a hidden channel and your guild) and lets you know in chat if a newer version is available, showing your version and the new one.

## Update 14.4.5
- **New** The player's name on the Potential Customer pop up can now be clicked to open your chat box whispering that player (same as typing /w Player Name), so you can quickly send them a message before choosing Invite, Ignore or Skip. A speech bubble beside the name lights up with the name when you hover over either of them.

## Update 14.4.4
- **Fixed** Closing a customer's work order (X or Finish All) while their trade window was open sent the materials from that trade nowhere. The materials showed in the trade history but the trade window buttons stayed inactive and the mats list showed 0 / x. Materials traded now always go into the customer's open work order, and a new work order is opened for them if needed.
- **Fixed** Adding an enchant for a customer whose work order was closed no longer only adds a REQ ENCH line to the history, it opens a new work order for them with that enchant requested.
- **Fixed** Clicking an enchant in the Enchants window now refreshes the trade window buttons even if the customer name in the customer field is typed in a different case than the trade partner's name.

## Update 14.4.3
- **Changed** Some enchant recipes were balanced and had material costs reduced, updated PE tables to match what was listed. If you notice any discrepancies let me know.

## Update 14.4.2
- **New** Settings -> Messages -> Debounce - Delay your tip thank you message by 10 seconds for a customer and if they trade multiple times in quick succession and give you a tip it will reset the 10 second timer then send the thank you message after the 10 seconds expires. This is to help cut down on the "Thanks for the tip!" message getting spammed to players that are trading you 3-4 times for enchants and tipping each unique trade. Off by default.
- **Updated** All language packs to include the new Debounce option

## Update 14.4.1
- **New** Language packs uploaded to curseforge and should be available soon after this version. Note: They hook into the Pro Enchanters addon and translate the text fields, no Pro Enchanters functionality should be affected by this and has not been during testing but if you run into any issues please let me know. Some text fields in some languages may expand outside of their buttons/boxes, it should never be unusable due to this but if you notice anything that causes a function to not be reachable (like a button overlaying another button due to resizing from text string length) please let me know which language pack and where the issue is happening.
- **Changed** The "Target" button now switches to "Ping" when you place your name in the customer field so you can quickly ping yourself to assist customers with finding you (they must be in your party to see the ping I believe). Right click yourself and hit "Set Focus" under the PE context menu as a quick way to get there.
- **Fixed** The Settings button no longer needs two clicks after settings were closed by combat or by closing the main window.
- **Fixed** Shift+Right-click "Reset Frame Pos and Size" (minimap button and addon compartment) now restores a minimized window with all its contents.
- **Fixed** The Enchants window's "<" snap button now hides when the window snaps back to the main window.
- **Fixed** Finish All Work Orders in crafting mode no longer shows every enchant button over the craftables list.
- **Update 14.4.1** Added a shift+click option to Customer Work Order "x" close buttons to also add the player to your temp ignore list.

## Update 14.3.1
- **Changed** The Test button in Triggers and Filters now shows which Enchant Specific Trigger or generated trigger matched, and the exact message the customer would be whispered.
- **Changed** The default welcome message is now "Hello there CUSTOMER o/, feel free to trade when ready!" for new installs and the Reset Msgs button. Your current welcome message is not changed.
- **Fixed** A trigger or filter word with an unfinished special character (like "fiery (weap" or "[sw") no longer causes Lua errors on every chat message. The word is skipped and PE tells you in chat; put a % in front of ( [ or % to use it as plain text.

## Update 14.3
- **New** You can now Right Click the buttons beside the trade window to add/remove an enchant from that customers work order. This was added because specific trigger words can now add enchants to work orders automatically and this is an easy way to remove them if you care to or if it manages to load the wrong enchant.
- **New** Enchant Specific Triggers (Button is inside the current Triggers and Filters window) - Select from your learned enchants, customize your message (or leave it as the default) and add your own triggers so that you can respond specifically to specific enchants. This custom message is sent on invite sent or invite failed so that the customer knows which enchant you were messaging about.
- **New** Option to also build Specific Triggers based off your favorites automatically. If you have manually created a Specific Trigger and also have the generated one, your manually created one takes priority.
- **New** Enchant Specific Triggers - When triggered the enchant will be automatically added to the customers work order.
- **New** Experimental auto-triggers - Checking this off will add a list of triggers based on your learned enchants. 
- **New** Experimental auto-filters - Checking these off will add a list of filters based on your unlearned enchants and your current location.
- All new generated filters are generated in their own lists so your curated triggers and filters lists are unaffected.
- Generated filters or triggers are based on *learned* or *unlearned* enchants only, so even if you favorite an enchant but have not learned it yet it will *not* show up as a trigger.
- **New** New setting in the Ignored Players window: Sync of your ignored players from Global Ignore List so that when you ignore them in that addon, they will be ignored by Pro Enchanters as well. (Off by default)
- **New** New setting in the Ignored Players window: Treat all temporary ignored players through the PE addon as permanent ignores within the addon. This does NOT do a blizzard ignore, but it does stop the addon from inviting the player thats been added to the PE Ignore List.
- **Changed** When "Enable 3 minute delay between whispers" is enabled (this is default), shift+click linking an enchant now adds them to the recently whispered list so they do not get another "enchanter here!" type message after you've already sent them the materials for an enchant as an introduction.

## Update 14.2
- **New** Button in Settings > Messages to auto create the PE Advertising macro using /peadvert as the command. Click the button to generate, then modify the macro however you see fit and bind it to a key for easy advertising. 
- **New** Ignored Players window (Settings > Invites): players on this list are never treated as potential customers and whispering you an invite word won't invite them. Names work in any case ("EFFIN SHAM" = "Effin Sham").
- **Changed** Player names in your Filtered Words are moved to Ignored Players automatically (once, on first load). All-caps words like "LFG" stay as filters after the initial move, however any capital words in your current filter list that AREN'T names will be on the Ignored Players list, up to you to fix.
- **Changed** Filters now work in any case ("LFG" = "lfg"), player names typed in the filters are now just filter words.
- **Changed** Temp ignores (right-click menu, popup Ignore, /peignore) now go on the Ignored Players list instead of the filters, and still clear on your next login.
- **Fixed** Linked enchants/items in chat now trigger invites, "lf[Enchant Weapon - Fiery Weapon]" is checked as "lf enchant weapon - fiery weapon". Filters still check the full link, so "item" or "recipe" filters any item or recipe link.
- **Changed** ench, enchanting triggers will not trigger on other players [Enchanting] spellbook links. This should help cut down on inviting other enchanters who are advertising with only keywords and not hitting any of your filters.
- **Changed** In blizzards Settings > Addon panel, Pro Enchanters now exists and links to the main window.

## Update 14.1
- **New** Option (Settings > Messages > How messages are sent) to list each mat / enchant on its own chat line when announcing lists via the "Req Mats" button on work orders, enchants show as clickable links. Off by default. Thanks to the PR #24 contributor!
- **New** Enchant buttons show a colour-coded icon for the item slot, coloured by the enchant's main stat.
- **Changed** The Enchants window's "Default" sort now lists enchants by required skill level, highest first, then alphabetically.
- **Changed** The Sort dropdown now shows a check mark next to the current sort option.
- **Changed** Gold Per Hour "Trades with tips" is now "Customers that tipped". Each customer counts once per session if they received an enchant, no matter how many trades or tips it took. A tip without an enchant isn't counted.
- **Changed** Gold Per Hour now starts on the session's first tip OR first enchant on a customer's item, so a few customers in a row who don't tip no longer push your session start back.
- **Changed** The Enchants window now stays minimized when you close and re-open the main window (and after a /reload), until you click ">" to bring it back.
- **Changed** Shift+Rightclick on the minimap / addon compartment button (and /pe reset) now also brings back a minimized Enchants window.
- **Fixed** Custom Request and Add Expense buttons did nothing if that customer already had one of those popups, they now open the existing popup.

## Update 14.0
- **New** Settings window revamp: settings are now split into tabs (General, Invites, Messages, Trades & Enchants) instead of one long list. Sounds, Triggers and Filters, Whisper !Commands and Colors now open inside the settings window with a "< Back to Settings" button, and the window remembers the last tab you used. All the settings themselves work exactly the same as before.
- **New** Colors window revamp: click a color swatch to pick a color from the color wheel (right-click a swatch to reset it to default), or type the R G B numbers in. Includes a live preview of the addon, a transparency slider and a "Reload to apply" button.
- **New** 12 color presets: Default, Red, Green, Blue, Purple, Light, Dark, Blizzard, Royal, Emerald, Arcane and Slate. Each preset button shows its own title bar color.
- **New** Custom color preset: right-click the Custom button to save your current colors to it, left-click it to apply them.
- **New** /pedata: click a work order row to delete that work order from your history (asks to confirm first). Handy for cleaning up broken entries.
- **New** /petradedebug prints what the addon records during each trade, use this if a trade ever logs incorrectly and send me the output.
- **Changed** Mats you supply yourself are no longer counted as owed by the customer. When an enchant is done, the customer's traded mats are used first and stop at 0, anything else (Use All Mats, BoP mats, or enchants cast without their mats) is on you, so their next traded mats stay theirs.
- **Changed** Invite words now only trigger at the start of a word: with "inv", "inv" / "need invite" / "invite me please" invite but "!inv" / "binv" don't. With "!inv", "!inv" / "!invite" / "please !inv" invite but "inv me" / "!!inv" don't.
- **Changed** Invite words now save as you type, so a /reload before pressing Enter no longer loses the change. Capital letters in invite words now work too.
- **Fixed** Trades sometimes being logged without a customer name or with missing items/gold, the addon lost track of who you were trading with as the trade window closed. Trades with no name show as "(no name)" in /pedata.
- **Fixed** Gold Per Hour "Trades with tips" showed every trade as having a tip, trades without a tip are now counted properly.
- **Fixed** When someone enchants your item while you hand them items, your items were logged as enchants instead of OUT.
- **Fixed** Lua error at the end of almost every completed trade.
- **Fixed** Essence conversion in the trade window miscounting the customer's essences when you carry some of your own, and a Lua error that stopped the buttons refreshing after converting.
- **Fixed** Clearing the invite words box showed it blank when reopened instead of the "whisper invites disabled" message.
- **Fixed** New installs now start with the actual Default color scheme (window borders were lavender instead of near black).
- **Fixed** Title and bottom bars covering the window borders on all windows.

## 13.9 Beta
- **Changed** The lines within /pedata after clicking on an enchant can now be clicked on to delete the work order to balance your data. Currently no way to add a gold trade event, this only deletes.
- **Potential fix** Trades were sometimes not logging players items/gold traded due to a logic issue where the name was lost on trade window updates. The name should now be saved and persistent until the trade is accepted making trade logging more reliable. /petradedebug shows the output of the players name and relevant info for logging.

## Update 13.8.1
- **New** /pedata -> Opens a list that shows how many of each enchant you've done, ordered by most popular, and includes gold earned on average per work order with those enchants. Ignores work orders with multiple enchant types as one expensive enchant and one cheap enchant with 1 big tip would skew those numbers. 
- **13.8.1 Changed** The pedata window now lets you click on the enchants to load up a view of the work orders that are showing up so you can go through to look at outliers.
- **New** Shopping List support for TSM, /pelist addon will show current setting and /pelist addon CMD, replaced with one of the following: auto|auctionator|tsm|both
- As TSM does not allow a direct import of a shopping list (to my knowledge) PE will instead open up a copy-able search string for you to copy and paste into TSM. Auto is the default and Auto defaults to Auctionator first, TSM second
- *To be added* Options to automaically create work order shopping lists when enchants are added and options for the Favorites shopping lists to be automatically created
- **Changed** Gold Per Hour window now resizes to the longest line, it realistically it'll only get slightly bigger when you hit total gold tips of 1, 10, 100, 1000 for the session

## Update 13.7
- **New** Customer shopping lists based on requested enchants: Right click the Customers name on the work order to create the shopping list
- **Potential fix** Addon mat tracking failing when intaking a large amount of materials from multiple customers causing the enchant buttons to fail
- **Changed** BoP mats should now display at the bottom of the list of materials below the trade window

## Update 13.6
- **New** Shopping list creation. use */pelist each* or */pelist combined* to create an Auctionator shopping list of your favorite enchants. You can also do */pelist all* to create a shopping list of all enchant reagents omitting BoP and things like vials and thorium bar and rods. */pelist clear* removes all the generated lists.
- **New** /pealtreset to reset your professionlinks for PROFLINKALT and PROFLINKALT2. Use this is you drop any of your professions and learn a new one so that you can use the message variables again with the new profession.
- **New** Gold per Hour window, hovering the Gold Log button on the main window will show it on the screen while hovered, right clicking the gold log button will make it appear on the screen even when not hovering

## Update 13.5.1
- **Fix** All customers mats were being used to enable trade window buttons

## Update 13.5
- **New** BoP mats are now always included in Enchant Availability checks without requiring the Use All Mats checkbox. 
- **Changed** Trade window buttons should now always show active buttons before announce buttons regardless of if they are in the favorites or not

## Update 13.4
- **New** Trade window buttons are now searchable, the "Refresh Buttons" has been changed to a Search field and is a plain text search for any text showing on the button, search by enchant name or by stats dispalyed on the button: "fiery" shows enchant fiery or "7 agi" shows all the enchants that apply 7 agi
- **Change** Loading the trade window buttons now prioritizes your favorites first

## Update 13.3.1
- **Changed** PI (Pause Invites) checkbox now also applies to Invite keywords, not just potential customer invites
- **Changed** Work orders should now open on trade show regardless of if you've traded with the person previously. This should fix the issue where trade window buttons were not showing properly, if it does not please let me know so I can investigate further.

## Update 13.3
- **New** Expense checkbox on trade window enables an expense field. This way you can add an expense amount if you know a mat costs 10g and have it balance your work order out with it for better gold tracking without having to use the main window to load the expense pop up. ONLY supports expensing a negative amount, for gold additions to work orders they are tracked during the trade already or using the expense Popup window with the addition button.
- **New** Added tooltips to the checkboxes on the trade window for information on what they do
- **Changed** Setting to enable trade buttons to always load even if WWC is off and the main window is closed, by default this is set to true. Disabling this makes it so the trade window buttons only load when WWC is on or the main window is open. There is still an option which fully disables the buttons even if the main window is open or WWC is on which will overrule this new option. This allows three versions, either the buttons and trade info always show, show only when WWC is on or main window is open, or never show.
- **Changed** revamped some trade display stuff to make room for the new Expense checkbox
- **Fixed** Crafting mode enchanting variable mismatch
- **Fixed** Buttons on main window overlapping when your gold session amount becomes too large (what a good problem to have though!)
- **Fixed** PROFLINKALT2 not being properly replaced in messages due to PROFLINKALT being detected first

## Update 13.1.1
- **New** Created a Pro Enchanters pop up system. Pop ups now queue into a window of similar size to the default blizzard wow pop up but in it's own window with the ability to cycle through pop ups to help stop one pop up from overwriting the other for potential customers and conflicts with enchant overwrites/pop up invites/other pop ups. PE Addon popups like potential customer pop up, custom requests, the new expense pop up, and delayed work order pop ups work through this system. Regular blizzard pop ups still function the normal way. Does not close on escape which is the same as blizzards own pop ups, though I might change this so that it does.
- **New** Button on main window to open the Popup window
- **New** Checkbox setting that allows pop ups to always show the newest one rather than sitting on the current pop up while the pop up screen is open. By default when the pop up window is open, if a new pop up from an invite is added it will be added to the end of the queue but the pop up window won't change to the new one. Turning on this setting will always force the newest potential customer pop up to display. Note that buttons that would manually change the displayed pop up such as Next, Prev, Custom Request, Expense will force the pop up to change regardless of this setting.
- **New** Checkbox setting that allows you to force the "Thanks for the tip!" message to always be a whisper.
- **New** Added PROFLINKALT and PROFLINKALT2 as additional message variables, if you have enchanting and another profession you can use PROFLINK and PROFLINKALT, however if you have two non-enchanting professions you use PROFLINKALT and PROFLINKALT2
- **Changed** Settings screen has some instructions for the message variable stuff above the auto message text fields
- **Changed** Filters now sort Player Names behind all filters when loading the list, this way when you go to modify your filters the ignored players are all together making it easier to manage.
- **Changed** Trade buttons no longer load on the trade window when WWC is off and the main window is open. Either open the main window or enable WWC to enable the trade buttons. If you want the trade button functionality but don't want to invite players you can turn on WWC and PI at the same time.
- **Fixed** Work orders scrolling out of frame depending on the height of the main window. When the window auto scrolls to the work orders now it should only scroll as far as needed to display it at the bottom of the frame.
- **Fixed** Custom requests created while a work order was not open would not visually open the work order.
- (13.1) **Fixed** Few enchants had out dated stat values in the addon, updated to new stats (Minor all stats, cloak def, etc)
- (13.1.1) **Removed** "Duplicate Pop up" printout

## Update 12.6
- **Fixed** Custom Request button works again, work order needs to already be created, works a little weird if you try to add a custom request to a non-existent work order. Will fix in the future.

## Update 12.5
- **New** Added **/peaddonchannel addonname** command and tied into the layercake addon's addon message channel, you *must* have the layercake addon for this to work and it will tie into the trade channel, can be disabled by doing /peaddonchannel layercake
- I've set up the /peaddonchannel command in a way that I can integrate other addons into it in the future too incase a different addon that combines trade chats becomes more popular in the future but for now layercake seems to be the best I've seen.
- LayerCake is a new addon which uses the Addon chat channel to relay other trade chats that you might not be in but other players with LayerCake are. Check it out, I think the pros outweigh the cons of installing it as far as gaining customers go https://www.curseforge.com/wow/addons/layercake

## Update 12.4.1
- **New** Added a /peadvert command so that you can make a clickable macro to send a message including PROFLINK or MAPPIN or LOCATION, usage: "/peadvert say Enchanter Here PROFLINK" or "/peadvert 2 PROFLINK Come find me at LOCATION!"
- **Fixed** Pop up invites not sending whispers should not be fixed along side auto invite whispers
- **Fixed and Updated** Crafting mode works again, please note that the backend of the crafting system of WoW forever has drastically changed and so now the addon needs to open the crafting window to initiate its crafts AND if you are doing *more than one craft* it needs to stay open for the duration, it will leave the window open if you are doing multiple crafts or it will close the window if you are crafting only one.
- **Possible Fix** Lag issues on trade window open may be resolved, I've not been able to fully test it as I wasn't have the lag issue to begin with but if you were please let me know if this has fixed it.
- **Fixed I think** Crafting Mode drop downs not showing on first game launch and having to do a /reload to make it work

## Update 12.3.6
- **Fixed** Auto invite messages not being sent out
- **Added** Addon Compartment (button below the calendar above the minimap) now contains Pro Enchanters

## Update 12.3.5
- **Fixed** Names that contain over 20 characters were failing to work properly, extended name character limit to 25, NOT sure if this breaks anything else, let me know in discord or curseforge if you notice anything with very long named people.

## Update 12.3.5
- **Fixed** Boots - Minor Speed enchant showing 8% instead of 4%
- **Fixed** Boots - Speed enchant missing

## Update 12.3.3
- **Fixed** The add-on now includes the Reagent Bag when searching your inventory when you use "Use All Mats"

## Update 12.3.2
- **Fixed** Disabled PE Chat based functionality while inside of instances, should no longer throw a bunch of errors while inside an instance (Blizzard made global chats protected while inside instances apparently)

## Update 12.3.1
- **Fixed** Fixed some issues with the FirstName LastName stuff, tested and the failed invite whispers seem to be working but I've not had a partner to test trade window stuff with though the fixes I implemented may fix/improve some of that functionality. If you notice anything is worse than before please let me know, and if you're in the discord/post on curseforge and notice that you're no longer having issues with something in the trades (material or gold trades showing up in the work orders/enchant buttons taking traded mats back into account) let me know, thank you!
- **Fixed** Raid icon should not be attempted to be set in WoW forever anymore

## Update 12.2 (Beta)
- **Fixed** Right click context menu not adding the players Firstname Lastname as the work order
- **New** Disable Context Menus setting, disabling the context menu requires a UI reload, re-enabling it should not.

## Update 12.1 (Beta)
- **Fixed** One click enchanting buttons on trade window should be working again, if you notice any issues please let me know in the discord

## Update 12.0 (Beta)
*Huge shoutout to **EmptyProfile** that did all of the following changes*
- **Added** WoW Forever support (Changed API Support, Enchants database)
- **Added** Ability to Sync recipes without opening the enchanting window, and an optional auto sync.
- **Added** Ability to add your enchanting link, your location and a clickable map pin to your sent auto messages
- **Added** Ability to have the ProEnchanters addond messages in their own chat tab
- **Changed** Hitting create work order will use your current target if no name is in the Customer Name box
- **Fixed** pedebug issues

## Update 11.2.2
- **Fixed** Soulfrost enchant should now work from the trade window enchant buttons (had wrong spellID listed on addon side)
- **Changed** Party to raid conversion changed to use C_PartyInfo.ConfirmConvertToRaid() instead of C_PartyInfo.ConvertToRaid(), untested but should help make sure the party converts to raid when inviting a 5th+ person to your group

## Update 11.2.1
- **Added** Add-on now checks if the player is in an instance or combat and will not show the trade window buttons and bottom window if so.

## Update 11.2
- **Added** New TBC enchant recipes/reagents/localizations for main enchanting functions
- **To be added** Crafting section requires all new recipes/reagents

## Update 11.1
- **Added** New setting checkbox to disable the Pro Enchanters specific trade window buttons and display (default disabled)
- **Fixed** Target button works again
- **Fixed** Enchant Weapon - Spell Power and Healing Power name fixed

## Update 11.0
- **Modified** Changed existing enchant recipes within the add-ons database to reflect changed recipes.
- **Reverted** 1 click enchanting macro re-enabled

## Update 10.9.3.1
- **Added** .toc file so that the new TBC client recognizes the add-on
- **Modified** Separated TBC and Vanilla enchants files as the TBC client does not have the SoD enchants listed and was causing the add-on to throw errors

## Update 10.9.2.2 Beta
- **Potential fix** Taint issue related to trade window that causes WoW to disable the add-on sometimes

## Update 10.9.2.1
- **Potential fix** Set the initial trade window frames to hide when addon loads, should fix the PE Trade screen windows from showing on addon launch until you open and close trade with someone

## Update 10.9.2
- **Potential Fix** Random taint issues with the trade window, they are very intermittent and I was not able to reproduce the issue however this change might fix it from coming back, will have to rely on the community to report back if the issue comes back or not

## Update 10.9.1
- **Fix** Off-hand's that are not a "Weapon" off-hand type should now report back as specific "Off-Hand" slot type for enchants

## Update 10.8.3 Beta
- **Fix** Session log should not be reset on add-on load anymore

## Update 10.8.2 Beta
- **New** Setting added to allow the "Whispered Invite Commands" to bypass the max party size setting (still maxes out at 40 due to WoW raid party max size)

## Update 10.8.1
- **Fixed** LUA error caused by changing a variable name (This error happens when you would receive or send gold)
- **Changed** The "Party Full" message should now be sent for potential customer invites too, not just on Whispered invite commands

## Update 10.8
- **Changed** Session Gold Log tracking is now persistent between game sessions and displays the time and date that the session was started, added a 'reset session' button in the gold log frame as well

## Update 10.7.5
- **Changed** Auto Invite, Work While Closed, Pause Invites, Trim Server Name settings migrated to be character specific settings instead of global settings.
- **Changed** Added a check on Add-on Load to see if Work While Closed and Auto Invite are both enabled from last session and if so it will turn Auto Invite off and print a message.

## Update 10.7.4
- **Changed** Tooltip for the minimap button should now anchor to the bottom left of the minimap icon instead of the top right overlapping with the minimap
- **New** Added Context menu for Message Logged players that can be accessed by Right Clicking the players name in the message log window
- Context menu lets you Whisper your Auto Inv Msg, Invite them, Create a Work Order, or add them to Temporary Ignore list
- **New** You can now Left Click the player names to set your chat window to whisper the player so you can manually type a message to them

## Update 10.7.3 Beta
- **Hopeful fix** When a player puts an item up in the do-not-trade slow in the trade window and it does not load the buttons properly the add-on should now attempt to reload the buttons automatically in 300ms, in my testing this resolved the issue 100% but it still relies on the WoW server loading the items properly for you so it may still not be 100% fixed and instead is just significantly reduced

## Update 10.7.2 Beta
- **New** Separated the synced enchants to be saved per character, this is useful if you have multiple characters that have differing enchants but are on the same game client.
- If you already have the add-on, this will copy over your current synced enchants to every new character, you can then do a new sync on any character to disable/enable enchants and it will now be specific to that character. If you install the add-on completely fresh then all enchants are enabled by default until you do a proper sync or disable specific ones.
- **Fixed** Print outs happening when money was received
- **Fixed** On a fresh add-on install the 'disabled' enchant buttons were being set to the wrong color

## Update 10.7.1 Beta
- **Added** Ability to cycle through the gold log, it now defaults to the Current Sessions trades (this is wiped on any /reload or game launch), you can hit the Load button to cycle through to see the larger history of gold made.

## Update 10.7
- **Added** SoD Phase 8 Enchants added
- **Changed** Added a new function to the addon that will run and update the tables on new versions one time to update any changes to item caches

## Update 10.6.9 Beta
- **Potential Fix** Stuttering issue caused by enchant buttons showing on the "Use All Mats" version of the trade windows buttons

## Update 10.6.8 Beta
- **Potentially Fixed** Issue where after having multiple open work orders and then closing them the main windows resize button would act funky and on click extend the window a considerable distance (you could still drag it afterwards but its definitely annoying)

## Update 10.6.7
- **Fixed** Issue where syncing/unsyncing enchants could cause the info and favorites icons on the main enchanting buttons to glitch
- **Fixed** Issue where when using a Trigger word with [] it would print out the debugging results

## Update 10.6.6 Beta
- **Debugging Option** /pedebug 50
- Starts debugging for creating customer work orders
- To print the logged debugging do /pe debugresult

## Update 10.6.5 Beta
- **Potential Fix** Issue where sometimes when a player puts an item into the trade window the trade window enchant buttons do not sort based on the 'slot' of the item in the window.
- The add-on (on Vanilla wow) will attempt to cache all equipable enchantable items into a new table that the trade window buttons will now use as a reference to avoid the issue where sometimes the trade window buttons won't sort to the proper slot. On first load you will get a message saying x amount of items need to cache. This should complete in about 30 seconds and the next time you launch wow/reload wow the message should not display anymore. If that message DOES display each time you load, please let me know.
- When you go to open and use the trade buttons if you get a message saying to do a "/pe cacheitems" please do so once, your game might freeze for a few seconds while it attempts to recache all the items but this may help get the remainder of the items cached if the initial cache did not work. So far in my testing I have not had to do a "/pe cacheitems".


## Update 10.6.3
- Pushing Message log function to release since it seems to be working without issue with all my testing, if you notice anything weird please let me know on discord
- Enabled the ability to have a "+" in your triggers again, you must add a % infront of the + to tell the addon to treat the + like plain text. 
- Example +4 str    // will trigger on +4 str, 4 str
- Example: %+4 str  // will trigger on +4 str, not on 4 str

## Update 10.6.2 - Beta
- Debugging option 66 added to test Trade button loading

## Update 10.6 - Beta
- **New** Message Log button
- Allows you to view a message history of hopefully relevant information. Logs messages from Say/Yell (if the player triggered an invite previously or is in the party), all Party(including yourself), all Raid (including yourself), and all received whispers. Also logs messages that triggered an invite popup/auto invite.
- You can open the message log via a player name to view all messages sent by that player after logging has started. If the player name in the customer focus box doesn't exist or is blank it will load the entire history that's available.
- Msg history is cleared on add-on load so doing a /reload or porting to another city or relaunching the game will wipe the chat history. I can consider changing this, just don't want to make it a cluttered mess for people.
- Closing a work order/All work orders clears the messages that were attached to the player in the open work orders. 
- The Refresh button on the message log window can be used if you changed the focused customer and want to view the new focused customers logs or if you clear the focused customer you can hit refresh to show all logs again
- Cleanse Logs will clear all logs not currently tied to an open work order (all invited from messages and your own party/raid messages included)
- If you run into an issue where you start getting errors try doing a "/pe msglogclear", this will wipe all the message log tables clean but you won't have to do a /reload this way at least

## Update 10.5
- **Changed** Added new pattern searching options to the 'Triggers' as well
- **New** Added Tooltips to the Filters and Triggers section that can give some helpful ideas of what a filter or trigger would do depending on new pattern searches.
- **Changed** Logic behind Item caching has been overhauled - the add-on will now try to cache the items based on the main windows enchanting/crafting display. IF you have Enchants showing it will try to cache all the reagents for enchanting, if you switch to crafting mode and go to Cooking it will try to cache all the reagents for Cooking, etc
- **Changed** The 'Filter' edit box between Enchanting mode and Crafting mode should keep it's text between switches.

## Update 10.4.3 - Beta
- **Changed** Filters encased in brackets can be preceeded or followed by words and wildcards as well (t*b[uc] would filter out 'thunder bluff to uc', 'tb -> uc' etc)

## Update 10.4.2 - Beta
- **New** Filters can now be encased in brackets ( example: [word] ) to make the search for that filter more specific when ruling out messages from potential customers. This helps with short filters like city abbreviations (sw, if, uc, org).
- You can also use '*' wildcards within the brackets to match all before, after, or between
- **Example** [sw] would now filter the following:
"lf sw enchanter"
"lf enchanter and port if->sw"
"lf enchanter and port if -> sw"
"sw -> if port and enchanter please"
"lf enchanter in sw."
"lf -->sw<-- enchanter"
- but not:
"lf swell enchant"
"lf enchanter named oswald"
"lfsw enchanter" (it's vulnerable to customers typos! argg!)
- **Example** [storm*wind] would now filter the following:
"lf enchanter in stormwind"
"lf enchanter in storm wind"
"lf enchanter in storm      wind"
"lf enchanter in storm------wind"
"lf enchanter in storm of the mighty wind"
- **New** Filters can also use *some* LUA pattern matching for those who are comfortable doing so, if a filter word contains "%", "^", or "$" it will enable that filter to use all LUA pattern matching with magic characters for advanced usage [99% of users will not find a use for this and I am considering disabling it entirely to avoid issues]
- **Example** storm%s+wind would now filter the following:
"lf enchanter in storm wind"
"lf enchanter in storm            wind"
- https://www.lua.org/manual/5.3/manual.html#6.4.1 for pattern infromation options
- This also means if you do **NOT** want to use pattern matching but want to filter out a specific message like %2 it must be set to %%2 instead as the first "%" tells the add-on to treat the second portion "%2" as plain text, if you enter only "%2" as a filter it will throw an error.
- 10.4.2 - fixed invites not being sent out

## Update 10.3.6 - Beta
- **Changed** Optimized trigger/filter logic some more, filters are now checked once per message instead of for each trigger word checked, also /pedebug 1/2/3 are all different options for printing out some logic results to the main window for troubleshooting (more info on that in discord)

## Update 10.3.5 - Beta
- **Fixed** 'Now trading with' message should be sent when trading players while 'work while closed' is toggled on
- **Changed** Trigger words no longer require a "+" sign to catch words like "+7 agi", setting your trigger as "7 agi" is enough
- **Changed** Order of trigger words should no longer matter again

## Update 10.3.3 & 10.3.4
- **Fixed** Potential customers getting filtered out if their name contained any of the filtered words (if players name was Thanos and a filter was set as 'no' it would filter out Thanos as if the full name Thanos was entered in the filters list)
- **Changed** Small optimizations done to potential customer logic

## Update 10.3.2
- **Fixed** Trim server name check box not reflecting the saved variable

## Update 10.3.1
- **Fixed** Sound options panel scroll bars overlapping slightly with the next set of buttons

## Update 10.3
- 10.2 update included in release version
- **Fixed** - Fitler edit box not clearing when 'Finish All Work Orders' is pushed
- **Changed** - Settings button logic updated, should toggle the Options frame open and close rather than only having the 'Close' button in the options frame as a way to close it and should handle all sub option frames at the same time
- **New** Filters/Triggers window now has a testing section where you can enter in a test player name and a test message and check to see if the add-on would accept or refuse the message as a potential customer

## Update 10.2
- **Potential Fix** for LUA errors when trade window opens and the WoW client has not cached the material item links yet

## Update 10.1
- **New** Cataclysm Support
- This only has limited tested currently by myself in Cata (I only have a level 1 character for very preliminary testing), please let me know in discord if you run into any issues during usage.
- The changes made for Cata should not have changed anything too much for the Vanilla flavours of WoW and I tested as much as I could myself but I was not able to complete actual enchants for players as part of the testing, if you run into issues while actually doing enchants or crafts please revert to the previous version for now.
- **10.1** Sync should work again

## Update 9.4.2
- **Updated** Potential customer logic updated to hopefully not randomly miss potential customers
- **Changed** /pedebug 1 will now print out the pass/fail text for when a potential customer is found, this can be used to troubleshoot your triggers and filters

## Update 9.4.1
- **Fixed** Work orders not populating to the top of the main window when previous ones were closed with the 'Finish All Work Orders' button

## Update 9.4
- **New** Craftables can be added/removed to favorites to display them in the list first, new way of handling favorites is just having the favorite icon act as the button (considering changing the main enchanting buttons to operate the same but I don't want to clutter the buttons)
- **New** Context menu now contains a "Focus Player" button that sets the player to your focused customer box, a lot of functions in the add-on require a players name to be in that box however you might not always want to create a work order for them so this is a solution for those situations
- **New** Option for the Pop Up invite box to set the 'Invite' button to only send the whisper "hey enchanter here" message and not actually invite the player

## Update 9.3.1
- **Fixed** Localizations for Craftables button mat linking (previously only worked on english)
- **Fixed** 'Info' icon showing and overlapping on Enchanting buttons when the enchant is un-synced
- **Changed** Logic behind Shift+Click to link mats of Craftable now uses same logic as the main Enchanting buttons (Check if Whisper Mats, if so -> Whisper/ If Not, Check if current focused customer is party member, if so -> party msg/ If Not, check if there IS a focused customer and if there is -> whisper/ else send message to party)
- **Removed** Alt + Left Click: Attempt to whisper
- **Added** Shift + Ctrl + Left Click: Attempts to whisper a message to the current focused customer with the Craftables name and required reagents

## Update 9.3
- **Changed** Craftbles buttons when sending party message/whisper for required reagents should now send as item links
- **New** If you have the Quantity box set to a number higher than one, the required reagents sent to the party will reflect this quantity set (quantity 1: 1x bolt of linen = 2x linen cloth // quantity 5: 5x bolt of linen = 10x linen cloth)
- **New** Info hover on main Enchanting window to display the enchants tooltip (must have tooltips enabled)
- **Changed** Logic behind sending the initial customer contact messages updated, should now only send the success/failed invite messages once, issue where failed to invite message sometimes doesn't send still needs to be investigated

## Update 9.2
- **Changed** Craftables Buttons can now be clicked with modifiers to perform new actions.
- Left Click: Sets the craftable to the craft button with the currently entered amount in the quantity box
- Shift+Left Click: Attempts to send a message to party (or whisper if you have forced whisper mats on) with the Craftables name and required reagents in plain text format
- Alt + Left Click: Attempts to whisper a message to the current focused customer with the Craftables name and required reagents in plain text format
- Right Click: Set the quantity to the maximum available and update the Craft button
- Shift + Right Click: Add +1 to the quantity box and update the Craft button
- Ctrl + Right Click: Remove -1 from the quantity box and update the Craft button
- Alt + Right Click: Set Quantity box to 1 and update the Craft button

## Update 9.1
- **New** Crafting Mode added, enabled by a checkbox above the Enchants on the right hand side of the main window.

## Update 9.0 Beta
- **New** Crafting Mode added, enabled by a checkbox above the Enchants on the right hand side of the main window.
- You *must* set the crafting amount first if you are doing more than 1 of the same craftable item before hitting the Craftable item button and then finally hitting the Craft button.
- Filters and options to come still to narrow down your craftable items and make it easier to navigate.
- There will most likely be some buttons where the text expands outside of the buttons bounds, I have not looked at optimizing this stuff yet but do plan on doing so at some point.

## Update 8.9.9
- **New** AFK Enchanting Mode (no this isnt a botting mode)
- You can now toggle '/peafkmode' which will alter your sound settings to be as optimal as possible for getting alerted to potential customers while you're alt tabbed or doing other things
- This sets all volume sliders to 0 except the Master Volume slider and it enables Sound In Background so that you'll get the alerts while alt tabbed
- If you do '/peafkmode' by itself it will set the master volume to 100 percent, you can also do a number after the command to choose a specific master volume like '/peafkmode 77' will set the master volume to 77 (for those that 100 is too loud for)
- Doing '/peafkmode' again will toggle it off and restore your sound settings to what they were before you enabled the afkmode
- **Changed** Added the line "|" symbol to the default filtered list as it looks like formating advertisements with | as a seperator has become more popular(example: Enchants: 6 agi gloves | 4 all stats | etc )
- This will only get added to new add-on installations, if you already have the addon installed I suggest adding the | yourself to the filters

## Update 8.9.7 and 8.9.8
- **Fixed** Bug fixes revolving around the new addon invited functionality, testing showed no issues anymore but if you find any LUA errors please let me know in the discord
- **Changed** Whisper invite keywords (when the customer whispers you 'inv') should no longer send the initial whisper contact message when the invite is sent or if the invite fails to send due to them being in a party

## Update 8.9.5 and 8.9.6
- **New and Changed** Added a 'Pause Invites' checkbox to the main window and the minimap button, this disables the invite pop ups/auto invites being sent out for potential customers, it does not stop whisper 'inv' messages. Modified the checkboxes on the main window to be smaller, shortened the text displayed by the checkboxes and added a tooltip when hovering the checkboxes to make it clear what each box is.
- **Changed** When a player is invited by the add-on and it fails and then the player whispers you an "inv" to join after the fact the add-on should not replace the 'invited by message' in the workorder with the 'inv' line anymore
- **Fixed** Players not being properly removed from the Temp Ignore and Filtered Words tables upon reloads doing the clear command.
- **Changed** The Party/Raid join welcome message can be set to send regardless of if the addon sent the invite or not. The Initial whisper sent for when a player would be invited to the party or if the invite fails is now only sent if the addon sent the message.

## Update 8.9.3 Beta and 8.9.4
- **Changed** Minimap button text for Auto Invite and Work While Closed will now update without having to re-hover the minimap button
- **New** Setting option for Hiding/Showing the minimap button (no longer have to do /pe minimap as the only way to get it back)
- **New** Work While Closed checkbox on the main window for ease of access
- **New** Ability to add players to a temporary ignore list for the current session -> Right click context menu or by '/peignore name', also a temp ignore button is now available on the pop-up if you are not using auto invites. Any action that reloads the addon like /reload or moving between zones that cause a loading screen will wipe the temporary ignore list. Can also use '/pe cleartempignores'
- **Changed** The way the add-on handles Add-on based invites versus manual invites has been changed to be more reliable for sending messages properly if you have the "Don't send messages on manual invites" setting turned on.

## Update 8.9.2
- **Fixed** Added check for raid assistant to new Party/Raid join welcome message so that it does not get sent if you are a raid assistant.

## Update 8.9.1
- **Changed** Party/Raid join welcome message will now only send if you are the party or raid leader (let me know if this is not working properly for raid, should be working for party but did not test for raid)
- **Fixed** On new add-on launches there was an issue with UI Color table creation

## Update 8.8
- **Fixed** UI colors when add-on is loaded for the first time were setting the wrong "Settings" background color causing UI navigation to be harder since things were the same color. The scroll bar color was also set to the same so I've brightened the scroll bar slightly so it stands out more to make it more apparent that you can scroll. Added a check when the add-on is launched to see if the Settings background or scroll bar color is set to "22" for the first value which was the wrong default and if so will set those to the proper defaults. Note - if you use a custom color setup and by some small chance use 22 as the first value for those two fields it will reset those colors, you can change it to either 21 or 23 to avoid this.

## Update 8.7
- **Fixed** Dependency issues (finally)
- **Fixed** Cleaned up Addon Load events to not spam the chat window on game launch
- **New** Added .toc files for TBC/Wrath/Cata/Retail, please note that although the addon will load on those flavors of wow the recipes are still vanilla based at the moment so beyond using the addon for auto inviting a lot of things will probably fail if you attempt to use it for actual enchanting.

## Update 8.6
- **Fixed** Blood of Heroes and Purple Lotus not being recognized by the addon should be fixed, if not please let me know

## Update 8.5.1
- **New** Phase 7 Enchants added for SoD
- **Potential Fix** Library issue with the addon not recognizing the LibSharedMedia library *should* be fixed, untested
- **Fixed** Greater Spellpower bracers changed to 16 (previously was wrongly showing as 12)

## Update 8.4
- **Changeed** Tooltips are now enabled by default for fresh installs and there is a message when tooltips are enabled and the add-on is first loaded for turning them off and usage.

## Update 8.3
- **Fixed** Max character limit set to 20 for customer name box (previously if you filled the text in a large amount like 50+ and hit an enchant button it would crash the client)

## Update 8.2
- **New** Checkbox to disable sending the 'Welcome Message' when a player joins the party from a manual invite. If you have players joining very quickly from the addon invites while manually inviting someone it may act a little funky and send the welcome message still but slightly out of place. Un-tested change, please let me know if there are any issues.

## Update 8.0.1
- **Changed** Default tip message now displays as g, s, c (example: 123g, 456s, 789c) instead your game clients language of Gold, Silver, Copper. This is more a change for those who use non-english versions of WoW and currently have their tip responses formatting as "12 Or, 10 Argent" etc. There is now a checkbox that lets you toggle this as well, by default it is on but by turning it off it will go back to the previous formatting of "Gold, Silver, Copper" in your game clients language. Fixed the tip showing a comma when its not neccesary

## Update 7.9
- **Changed** Added DropDown library to avoid taint with LFG blizzard function, re-enabled drop downs for filter section of enchants as well as raid icon selection

## Update 7.8
- **New** Added a new option to send the Party/Raid Join Welcome Message to the customer as a whisper instead of the party chat for instances when you have 5-6 players joining in a short time period and the chat gets spammed

## Update 7.7.1
- **New** Added a "recently whispered" control to party invites (successful and failed), this will avoid re-whispering the same player within a three minute period when enabled. Enabled by default, new setting in options to disable. This does not stop sending the invite, only the whisper.
- **New** Warning for potential whisper spamming. If you send more than 60 whispers through the invite feature in 5 minutes the add-on will alert you the next time you go to send another whisper. This is an average of 1 whisper per 5 seconds. Can disable this warning in settings.
- **Fixed 7.7.1** New settings options were overlapping, this should be fixed

## Update 7.6
- **New** Added World and Services as channels the add-on can watch for potential customers (This is un-tested, please let me know if there are any errors)

## Update 7.5
- **Changed** Re-ordered Enchants so that the new SoD recipes are considered the highest level enchants so that their buttons get sorted more intuitively
- With this change it will most likely break all your favorited enchants and you will have to re-add your favorites, sorry! This should be a one time thing as I have accounted for the need to add more enchants at later SoD versions or even iterations of classic, there are around 1000 available spots to add new enchants without causing another re-ordering

## Update 7.4
- **Fix** Included AceAddon libraries so that the addon runs standalone on fresh WoW clients, previously addon would only work if you had an addon that was also installed which also used the AceAddon libraries (most addons use this)

## Update 7.3.1
- **Ducktape Fix** Removed drop down menus (Sort by and Raid Icon selector) to avoid taint issues with SoD LFG until new UI drop down menus (Most likely ACE based) can be added

## Update 7.3
- **New** Season 6 of SoD recipes added

## Update 7.2.1
- **Small Fix** Added checkbox in settings to trim server name when sending an invite to a player, hopefully to work around any weird invite issues.

## Update 7.1 and 7.2
- **Added** Fixed and streamlined tooltips - thanks @Cynsible

## Update 7.0
- **Added** Context menus for all right clicks (chat, nameplates, self, etc) - thanks @Cynsible
- **Fixed** AutoInvite checkbox in settings not syncing with minimap toggle (should be fixed)
- **Modify** Changed tooltips for the Enchants window to hopefully change while hovering instead of having to re-hover

## Update 6.9.1
- **Fixed** Abiltiy to toggle auto invite on/off from minimap button
- **Fixed** Option to enable/disable "Escape closes main window", also attempted to make it no longer require a reload (not sure if this worked or not)
- **Modified** Formatting for tooltips to be less obnoxious and massive

## Update 6.9 (nice)
- **Added** Ability to toggle Auto Invite on/off from minimap button with Shift+Left Click
- **Added** Option to enable/disable "Escape closes main window" now in settings, requires a reload when toggled
- **Work in progress** Started work on adding tooltips, there is a checkbox within the main settings to enable/disable tooltips, disabled by default for now

## Update 6.8
- **Fixed (Hopefully)** Minimap button SHOULD NOW BE ABLE TO BE HIDDEN
- **Modified** When the add-on attempts to open a new work order while one is already created and it displays a yellow message in the chat it should now check if it has sent this warning already or not and if it has then it will not repeat the warning. This is untested.
- **New** Dangerous command "/peclearhistory" which will nuke the ProEnchantersTradeHistory table where all of the data of past trades are stored. You must do "/peclearhistory yes" to proceed, "/peclearhistory" by itself will only show a warning about the command.

## Update 6.7.5 and 6.7.6
- **New** Registered Minimap button through Ace3.0 so that it should interact better with other add-ons that manage minimap buttons
- **Fixed** Minimap button should now be able to be hidden with "/pe minimap" again as well as ctrl+left click on the icon

## Update 6.7.4
- **Fixed** Spell Power and Heal Power not working due to BLIZZARD ADDING A DOUBLE SPACE ON THEIR SIDE THANKS BLIZZARD THAT WAS HOURS WASTED ( FIX YOUR SHIT )
- **Fixed** Debug level not working between separated LUA files, debug level is now a savedvariable that should reset to 0 on UI reloads

## Update 6.7.1 and 6.7.2 and 6.7.3
- **New** Added a SavedVariable for the minimap button to persist between sessions
- **Fixed** grammar issue and debug printout issues

## Update 6.7
- **New** Ability to hide/show the minimap button by ctrl+leftclicking the button (hide only)
- **Fixed(Potentially)** Spell power Weapon and Heal power Weapon enchants not displaying the finished enchant within work orders
- **New** Can now "shift+control" click on Enchants within the enchants add-on window to force whisper to your current active work order instead of only having shift+click for linking and the add-on auto determining whether to whisper or not
- **Changed** Debug levels changed from 1/2/3 to 7/8/9 for the defaults for major debugging, free'd up 1-6 as a way to add temporary debugging specific things without having to enable the other more major debugging options at the same time

## Update 6.6.3.2
- **New** Ability to hide/show the minimap button with '/pe minimap' or by ctrl+leftclicking the button (hide only)

## Update 6.6.3.1
- **Modified** Context menus to fit WoW's new menu format instead of the old way it was handled. Untested, need community feedback for if it works or not.
- **Disabled Chat Context menu** it was causing the addon to fail to load it looks like.

## Update 6.6.2.1
- **Temporary Removal** Context menu "Create work order" had to be removed as WoW no longer allows 'hooksecurefunction' to add context menu items, added notes to the LUA section at line 339 about it but no fix yet

## Update 6.6.2

- **Changed:** When frames are minimized and get hidden, they will be maximized when unhidden.
- **Bugfix:** fixed an issue where the minimize function would not properly work when the work order frame was hidden minimized and shown again.

## Update 6.6.1

- **Changed:** added a reset button for the gold history display.
- **Bugfix** fixed an issue where the Enchants frame would not minimize properly.
- **Bugfix** fixed an issue where the Use All Mats button would not work properly. Due to variables moved to another file.

## Update 6.5.22

- **New:** Added a minimap button to open the main window (left click). You can right-click to toggle the "Work While Closed" option and Shift+Right click to reset the frame position and size.
- **Changed:** Little tweaks to how variables storage and sorting (Filter) work.

## Update 6.5.21

- **Added:** Law of Nature shield enchant for SoD phase 4.

## Update 6.5.1 & 6.5.2

- **Changed:** Version update for new WoW interface and added new supporters to credits.

## Update 6.5

- **New:** Ability to add a delay to Sent Invites and Sent Invite Messages, defaults are 0 so they are instant still.
- **Changed:** Essence conversion buttons now hide during the time-out period to be more intuitive that you cannot spam it when the essences are getting converted in the inventory and will re-show once the conversion finishes or fails (1.2 seconds).

## Update 6.4

- **Potentially Fixed:** When minimizing/maximizing the main window it should no longer nudge slightly based on mouse cursor's location. If you have any issues with this feature please let me know.

## Update 6.3

- **New:** Filters section above the Enchants now have a drop-down to sort by different types (Default sorts in a similar way to the default WoW Enchanting Crafting window which is level-based).
- **New:** Sound on trade start (disabled by default).
- **New:** Ability to enable/disable each specific sound type (Party join, Potential Customer, New Trade) in the sounds settings.

## Update 6.2

- **New:** **Favorite Enchants**. You can now add an enchant to the favorites list by Right Clicking on the enchant in the right-hand window. The favorited enchants will always appear at the top of the list.
- **Changed:** Modified size of the enchants window slightly by increasing horizontal size (extra 50 pixels), changed enchant button names to display as 2 lines instead of 3 to save space.

## Update 6.1

- **New:** Sound window for setting custom sounds. Available sounds are now loaded from the Share Media Library that common add-ons use (weakaura's as an example).
- **New:** Added 28 more sounds to choose from for Orc, Human, Druid, Dwarf, Trolls, Tauren, and a cyberpunk alert.

## Update 6.0

- **New:** Settings drop-down for selecting which custom sound plays, currently limited to the sounds added to Pro Enchanters but will look at adding all sounds in the shared media library in the future.

## Update 5.9

- **New:** Custom sound now plays when a player joins your party, this can be disabled through a new setting in the main settings area.
- **New:** Custom sound is registered to the Shared Media library most add-ons use and the sounds can be found as "Orc Work work" and "Orc I can do that" in other add-ons such as weakauras.
- **Fixed (hopefully):** Error where sometimes when a player would trade you the text in the trade window display would cause lua errors.

## Update 5.8

- **New:** Buttons for converting Essence's added, they will populate if the player has traded you an essence of that type. Please note this new feature is not well tested and if spam click it, it may act in unintended ways.

## Update 5.7

- **New:** Target button added to main window, targets whoever the current focused customer is.

## Update 5.6

- **Changed:** Added a "received" amount to the Mats Missing buttons so that players can see how many they've sent when you link them if they're still missing mats.
- **Changed:** Customer Name Button in text window below trade frame will now force open a work order and refresh the buttons to display if you are trading someone without the addon open.

## Update 5.5

- **Fixed:** Issue where the Checkbox for "Use All Mats" could cause a loading issue forcing no enchant buttons to show.

## Update 5.4

- **New:** Button in the trade window to announce all missing mats based on mats already traded and currently being offered in trade.
- **Changed:** !commands now work in party/raid/guild chat.
- **Updated:** Supporters list updated.

## Update 5.3

- **Changed:** The trade window text display that displays mats needed versus mats received now updates in real-time as mats are added to the trade window so you can tell before the trade finishes if they have put up the correct mats for the trade.
- **New:** Added slash command "/pe goldreset" this resets your current session's gold traded display back to 0.
- **Fixed:** Small visual issues where text in the add-on would not display until a /reload is done.

## Update 5.2

- **New:** Trade history now persists through sessions.
- **New:** Options area now includes a setting for picking which emote to use when thanking a customer, you can set it to blank or an invalid emote to disable.

## Update 5.1

- **New:** Custom Request button below the Enchants window. This button allows you to type a custom request into the work order for tracking purposes (may be useful for those one-off requests that are not enchanting related or to keep track of other info). You can ctrl+click the custom request's text to remove the custom request or you can shift+click it to send a message to the player to refresh their memory of what they had asked for.
- **Changed:** Localization for all WoW client languages for the potential customer alerts, invite messages, and welcome messages should all be working now, if you find any that do not work please let me know!

## Update 5.0

- **New:** There is now a running gold log that persists through sessions. You can access this gold log by hitting the Gold Traded display on the main window (this is now a button).
- **Added:** More localization to work towards enabling the Automessages.
- **Fixed again:** Localization issue with French for Dismantle enchant (myself and another have confirmed it's working now, this should be good... haha).

## Update 4.9.1

- **Fixed:** Localization issue with French for Dismantle enchant.

## Update 4.9

- **Changed:** The trade window enchant buttons will now immediately cast the enchant on the item in the tradeslot7 and will also accept the replace enchant button immediately, you no longer need to hover the item in this frame and click on it and then click on the accept popup if there is an overwrite.
- **Fixed (hopefully):** Localization issues with French and Spanish for using the enchants and syncing enchants.
- **Changed:** /pe reset will now also reset the main window's size in case it gets stuck in an infinitely scaled size.

## Update 4.8

- **Added:** Localization for the potential customer alerts for searching channels, previously if a message sent a chat in the "Trade - City" channel it would not trigger for French/German/etc as the channel names change based on language, it should now work regardless of the language of the local WoW client.
- **Added:** Ability to import/export your !command lists.
- **Updated:** Supporters list.

## Update 4.7

- **Changed:** How buttons are created in the trade screen to try and optimize when players are trading items to avoid frame skipping.
- **Fixed:** The All Req's button not allowing you to remove all enchants.

## Update 4.6

- **Changed:** Thank emote to only happy when there is a thank you message attached, clearing the thank you message from the settings will now also disable the emote.
- **Modified:** Color settings and separated many elements' colors into their own categories for more customization, also added an opacity changer for changing fields that have an opacity.
- **Added:** Ability to more finely select the channels you want to get potential customer alerts from.
