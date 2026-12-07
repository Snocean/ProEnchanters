# ProEnchanters

Enchanting Assistance Add-On for players running enchanting services for other players.

If you find any issues feel free to join https://discord.gg/9CMhszeJfu and send a message in support.

## Update 14.4
- **New** Language packs uploaded to curseforge and should be available soon after this version. Note: They hook into the Pro Enchanters addon and translate the text fields, no Pro Enchanters functionality should be affected by this and has not been during testing but if you run into any issues please let me know. Some text fields in some languages may expand outside of their buttons/boxes, it should never be unusable due to this but if you notice anything that causes a function to not be reachable (like a button overlaying another button due to resizing from text string length) please let me know which language pack and where the issue is happening.
- **Changed** The "Target" button now switches to "Ping" when you place your name in the customer field so you can quickly ping yourself to assist customers with finding you (they must be in your party to see the ping I believe). Right click yourself and hit "Set Focus" under the PE context menu as a quick way to get there.
- **Fixed** The Settings button no longer needs two clicks after settings were closed by combat or by closing the main window.
- **Fixed** Shift+Right-click "Reset Frame Pos and Size" (minimap button and addon compartment) now restores a minimized window with all its contents.
- **Fixed** The Enchants window's "<" snap button now hides when the window snaps back to the main window.
- **Fixed** Finish All Work Orders in crafting mode no longer shows every enchant button over the craftables list.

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
