package realm {
	import flash.display.Bitmap;
	import flash.display.BitmapData;
	import flash.filters.GlowFilter;
	import flash.display.Shape;
	import flash.display.Sprite;
	import flash.display.Stage;
	import flash.events.Event;
	import flash.filters.ColorMatrixFilter;
	import flash.events.MouseEvent;
	import flash.events.KeyboardEvent;
	import flash.display.BlendMode;
	import flash.geom.ColorTransform;
	import flash.geom.Matrix;
	import flash.geom.Point;
	import flash.geom.Rectangle;
	import flash.text.TextField;
	import flash.text.TextFormat;
	import flash.ui.Keyboard;
	import flash.utils.getTimer;
	import flash.utils.Dictionary;

	public class Game extends Sprite {
		public static const VIEW_W:int = Ui.W - Hud.W;
		public static const VIEW_H:int = Ui.H;
		public static const TS:int = 40;
		/** World view scale (mouse wheel): below 1 shows more of the map. */
		public var zoom:Number = 0.8;
		public static const ZOOM_MIN:Number = 0.5, ZOOM_MAX:Number = 1.25;
		/** The world canvas (before scaling): size and centre. */
		private var vw:int = VIEW_W, vh:int = VIEW_H;
		private var cx:Number = VIEW_W / 2, cy:Number = VIEW_H / 2 + 20;
		/** Holds everything drawn in world space; scaled by zoom. */
		private var worldLayer:Sprite;
		private static const MAX_ENEMIES_NEAR:int = 15;
		public static const SOVEREIGN:String = Data.OVERLORD;
		public static const LG_THRESHOLD:Number = 5;

		private static const TAUNTS:Array = [
			"You are but an insect in my realm!",
			"My minions will feast upon your bones.",
			"Another fool wanders into my lands...",
			"I have slain heroes far mightier than you.",
			"Enjoy your little potions while you can.",
			"The Godlands await you, little one. Come closer."
		];

		public var world:World;
		public var player:Player;
		public var input:Input;
		public var shots:Vector.<Projectile> = new Vector.<Projectile>();
		public var parts:Vector.<Particle> = new Vector.<Particle>();
		public var nearBag:LootBag;
		public var nexusWorld:World;
		public var arenaWorld:World;
		public var dungeonWorld:World;
		private var saveT:Number = 20;
		/** Realms reachable from the nexus portals (created on first entry). */
		public var realms:Array = [null, null, null, null, null, null];
		/** Online: players in each realm and the cap. */
		private var realmCounts:Array = [];
		private var realmCap:int = 85;
		public var realmNames:Array = [];
		/** Realm map seeds from the server (online only). */
		private var realmSeeds:Array = [];
		private var nearPortal:Object;
		private var stations:Array = [];
		private var nearStation:Object;
		private var stationPanel:Sprite;
		private var openStation:Object;
		private var traps:Array = [];
		/** Lingering class ability effects and their animations. */
		public var abil:Abilities;
		private var petX:Number = 0, petY:Number = 0, petHealT:Number = 3, petShootT:Number = 1;
		private var petMoving:Boolean = false;
		private var releaseArmed:Boolean = false;
		private var showAch:Boolean = false;
		private var shakeT:Number = 0, shakeAmp:Number = 0;
		// smoothness: fades, death sequence, vignette
		private var canvasBmp:Bitmap;
		private var fadeShape:Shape;
		private var fadeA:Number = 1, fadeTarget:Number = 0;
		private var travelFn:Function;
		private var dyingT:Number = 0;
		private static const DYING_TIME:Number = 2.6;
		private var dustT:Number = 0;
		// admin / testing tools
		public var godMode:Boolean = false;
		private var admin:AdminMenu;
		private var goldTf:TextField, onraneTf:TextField;
		private var thresholdTf:TextField;
		/** Your private vault room (built when you first visit). */
		public var vaultWorld:World;
		/** Your guild's hall (online, shared by its members): "ghall:<guild>". */
		public var guildWorld:World;
		/** Realm event bosses' arenas (rise with the boss, crumble when it dies). */
		private var arenas:SetPieceDecor;
		/** The Nexus's inlays, lights and banners. */
		private var decor:NexusDecor;
		/** Class statues around the Nexus plaza: {x, y, cls}. */
		private var statues:Array = [];
		/** Vault chests: how many there are, and the price of the next one. */
		public static const VAULT_CHESTS:int = 10, VAULT_START:int = 3;
		private var promptPanel:Sprite;
		private var promptTf:TextField;
		public var camX:Number, camY:Number;
		public var time:Number = 0;

		private var canvas:BitmapData;
		private var floatLayer:Sprite;
		private var floaters:Vector.<Floater> = new Vector.<Floater>();
		private var hud:Hud;
		private var chat:TextField;
		private var chatLines:Array = [];
		private var lastZone:int = -2;
		private var lastSite:Object;
		private var banner:BannerFx;
		private var bannerT:Number = 0;
		private var bossPanel:Sprite;
		private var bossName:TextField, bossInfo:TextField;
		private var bossBar:Shape, dmgBar:Shape;
		private var dmgTf:TextField;
		private var nameTag:TextField;
		/** RotMG-style quest arrow pointing at the current objective. */
		private var questArrow:Shape;
		private var questTf:TextField;
		private var questTarget:Enemy;
		private var questT:Number = 0;
		private var fameTf:TextField, killTf:TextField;
		private var statusTf:TextField;
		private var pauseLayer:Sprite;
		private var paused:Boolean = false;
		private var lastT:int;
		private var spawnT:Number = 0;
		private var revealT:Number = 0;
		private var tauntT:Number = 30;
		private var deathInfo:Object;
		private var onDeath:Function;
		/** Called (by NewRealm) when the player saves and quits to the menu. */
		public var onQuit:Function;
		private var quitRequested:Boolean = false;
		private var pauseButtons:Sprite;
		private var chatInput:TextField;
		private static const SLASH:uint = 191;
		private var drawPool:Array = [];
		private var drawN:int = 0;
		private var mtx:Matrix = new Matrix();
		private var pt:Point = new Point();
		private var bar:Rectangle = new Rectangle();
		private var drawList:Array = [];
		// other players (through the connection; LocalNet simulates them for now)
		public var net:Net;
		/** Shared monsters online (see WorldSync). */
		public var sync:WorldSync;
		private var tagLayer:Sprite;
		private var tags:Array = [];
		private var bubbles:Array = [];
		private var playerMenu:Sprite;
		private var tradeWin:TradeWindow;
		private var inspectWin:InspectWindow;
		private var flagsWin:FlagsWindow;
		private var marketWin:MarketWindow;
		private var oracleWin:OracleWindow;
		private var ascWin:AscendWindow;
		private var siegePanel:SiegePanel;
		/** This frame's length in seconds (for panels that count down in real time). */
		private var frameDt:Number = 1 / 60;
		private var abyssWin:AbyssWindow, boonPicker:BoonPicker;
		/** The Endless Abyss run this hero is on ({wave, boons}, the server's), or null. */
		public var abyssRunInfo:Object = null;
		/** Who leads the realms (the server's "leaders": Realm Leaders, server/leaders.js). */
		public var leaders:Object = null;
		private var petWin:PetWindow;
		private var bugsWin:BugsWindow;
		/** Frames a second, smoothed (sent with bug reports). */
		private var fpsAvg:Number = 60;
		private var requestPopup:Sprite;
		private var requestT:Number = 0;
		private var hoverRemote:RemotePlayer;
		private var netTf:TextField;
		private var netT:Number = 0;
		private var social:SocialWindow;
		private var wiki:WikiWindow;
		private var skillWin:SkillWindow;
		private var tpT:Number = 0;
		/** Controls that had to move off a key another action used (told once the game is up). */
		private var keyNotes:Array;

		public function Game(clsId:String, name:String, onDeath:Function, saved:Object = null) {
			// (no Abyss boons carried in from an earlier game or connection)
			Player.deepBoons = null;
			this.onDeath = onDeath;
			world = nexusWorld = new World("nexus", "Nexus");
			nexusWorld.key = "nexus";
			player = new Player(clsId, name, world.spawnX, world.spawnY);
			abil = new Abilities(this);
			Keys.reload();
			// two actions on one key (a new action's default a player had already used): one moves, and they're told
			keyNotes = Keys.fixClashes();
			// (a hero saved without an id, from a bug in the seasons update, gets one now, in its saved copy too)
			if (saved && !saved.id) saved.id = String(new Date().time) + "_" + int(Math.random() * 100000);
			if (saved) player.restore(saved);
			else {
				player.id = String(new Date().time) + "_" + int(Math.random() * 100000);
				// a new hero: Seasonal if that box was ticked, and the mode picked on the class screen
				if (Menu.seasonal && Online.connected && Online.welcome && Online.welcome.season) player.season = String(Online.welcome.season.id);
				player.mode = Menu.mode;
			}
			var me:Player = player;
			Tooltip.blockFn = function(it:Object):String { return me.climbBlock(it); };
			Data.viewerClass = player.cls.id;
			if (Online.connected) {
				// the server picks the realms, and their seeds give everyone the same maps
				for each (var sr:Object in Online.welcome.realms) { realmNames.push(sr.name); realmSeeds.push(uint(sr.seed)); realmCounts.push(sr.count || 0); realmCap = sr.cap || 85; }
			} else {
				var pool:Array = Data.REALM_NAMES.concat();
				for (var ri:int = 0; ri < 3; ri++) realmNames.push(pool.splice(int(Math.random() * pool.length), 1)[0]);
			}
			camX = player.x;
			camY = player.y;
			world.reveal(player.x, player.y, 14);

			worldLayer = new Sprite();
			worldLayer.mouseEnabled = false;
			addChild(worldLayer);
			canvas = new BitmapData(VIEW_W, VIEW_H, false, 0);
			canvasBmp = new Bitmap(canvas);
			worldLayer.addChild(canvasBmp);
			floatLayer = new Sprite();
			floatLayer.mouseEnabled = floatLayer.mouseChildren = false;
			worldLayer.addChild(floatLayer);
			tagLayer = new Sprite();
			tagLayer.mouseEnabled = tagLayer.mouseChildren = false;
			worldLayer.addChild(tagLayer);
			questArrow = new Shape();
			var qg:* = questArrow.graphics;
			qg.lineStyle(2, 0x2a1a00);
			qg.beginFill(0xffd75e);
			qg.moveTo(15, 0); qg.lineTo(-8, -10); qg.lineTo(-3, 0); qg.lineTo(-8, 10); qg.lineTo(15, 0);
			qg.endFill();
			questArrow.visible = false;
			worldLayer.addChild(questArrow);
			questTf = Ui.text(12, 0xffd75e, true, "center", 160, true);
			questTf.visible = false;
			worldLayer.addChild(questTf);
			nameTag = Ui.text(13, 0xffe36e, true, "center", 140, true);
			nameTag.text = name;
			worldLayer.addChild(nameTag);

			statusTf = Ui.text(14, 0xff9a40, true, "center", 320, true);
			worldLayer.addChild(statusTf);
			atmo = new Shape();
			addChild(atmo);
			flashShape = new Shape();
			flashShape.graphics.beginFill(0xffffff);
			flashShape.graphics.drawRect(0, 0, VIEW_W, VIEW_H);
			flashShape.graphics.endFill();
			flashShape.alpha = 0;
			flashShape.visible = false;
			addChild(flashShape);
			addChild(makeVignette());
			lowHp = makeLowHp();
			addChild(lowHp);
			streakTf = Ui.text(22, Ui.GOLD, true, "center", 360, true);
			streakTf.x = VIEW_W / 2 - 180; streakTf.y = 78;
			streakTf.visible = false;
			addChild(streakTf);
			buffTf = Ui.text(14, 0xffffff, true, "center", 500, true);
			buffTf.x = VIEW_W / 2 - 250; buffTf.y = 116;
			addChild(buffTf);
			streakBar = new Shape();
			streakBar.x = VIEW_W / 2 - 60; streakBar.y = 108;
			addChild(streakBar);
			setZoom(Save.data.opt && Save.data.opt.zoom ? Number(Save.data.opt.zoom) : 0.8);

			chat = Ui.text(15, 0xffffff, false, "left", 620, true);
			chat.x = 8;
			addChild(chat);

			banner = new BannerFx(VIEW_W);
			banner.x = VIEW_W / 2;
			banner.y = 132;
			addChild(banner);

			buildCounters();
			netTf = Ui.text(12, 0x9ad0ff, true, "right", 300, true);
			netTf.x = VIEW_W - 312; netTf.y = 284;
			netTf.mouseEnabled = false;
			restartTf = Ui.text(16, 0xffd75e, true, "center", 500, true);
			restartTf.x = (VIEW_W - 500) / 2; restartTf.y = 6;
			restartTf.mouseEnabled = false;
			restartTf.filters = [new GlowFilter(0x000000, 0.95, 4, 4, 5)];
			// quests: plain text in the top-left corner, no box (a dark outline keeps it readable)
			trackerTf = Ui.text(12, 0xe8e0c8, true, "left", 400, true);
			trackerTf.x = 12; trackerTf.y = 10;
			trackerTf.filters = [new GlowFilter(0x000000, 0.9, 3, 3, 4)];
			trackerTf.mouseEnabled = false;
			trackerBg = new Shape();
			trackerBg.cacheAsBitmap = true;
			addChild(trackerBg);
			addChild(netTf);
			addChild(trackerTf);
			addChild(restartTf);
			buildBossPanel();
			buildNexus();
			sync = new WorldSync(this);
			// an online account always plays online (ServerNet reconnects by itself if the
			// connection dropped); only offline accounts and test fights get simulated players
			net = !sandbox && (Online.connected || Save.isRemote) ? new ServerNet(this) : new LocalNet(this);
			net.enterWorld(world);

			hud = new Hud(this);
			hud.x = 0;
			addChild(hud);
			Cursor.modeFn = cursorMode;

			buildChatInput();
			buildPauseMenu();

			addEventListener(Event.ADDED_TO_STAGE, onAdded);
		}

		// ------------------------------------------------------------ chat & commands
		private function buildChatInput():void {
			chatInput = Ui.text(15, 0xffffff, false, "left", 520);
			chatInput.autoSize = "none";
			chatInput.height = 24;
			chatInput.type = "input";
			chatInput.selectable = true;
			chatInput.mouseEnabled = true;
			chatInput.background = true;
			chatInput.backgroundColor = 0x120e1e;
			chatInput.border = true;
			chatInput.borderColor = Hud.GOLD;
			chatInput.maxChars = 80;
			chatInput.x = 8;
			chatInput.y = VIEW_H - 30 - (Hud.STRIP_H + 34);
			chatInput.visible = false;
			chatInput.addEventListener(KeyboardEvent.KEY_DOWN, onChatKey);
			addChild(chatInput);
			applyChatScale();
		}

		private function openChat(start:String = ""):void {
			if (chatInput.visible) return;
			chatInput.text = start;
			chatInput.visible = true;
			input.blocked = true;
			stage.focus = chatInput;
			// (the cursor after anything typed already, so the command carries on from it)
			chatInput.setSelection(start.length, start.length);
			refreshChat();
		}

		private function closeChat():void {
			chatInput.visible = false;
			input.blocked = false;
			stage.focus = stage;
			refreshChat();
		}

		private function onChatKey(e:KeyboardEvent):void {
			if (e.keyCode == Keyboard.ENTER) {
				var t:String = chatInput.text.replace(/^\s+|\s+$/g, "");
				closeChat();
				if (t) runCommand(t);
			} else if (e.keyCode == Keyboard.ESCAPE) {
				closeChat();
			} else if (e.keyCode == Keyboard.PAGE_UP) {
				scrollChat(CHAT_OPEN_LINES - 2);
			} else if (e.keyCode == Keyboard.PAGE_DOWN) {
				scrollChat(-(CHAT_OPEN_LINES - 2));
			}
			e.stopPropagation();
		}

		/** slash commands; anything else is said in chat. */
		public function runCommand(t:String):void {
			if (t.charAt(0) != "/") {
				pushChat(roleBadge(Online.welcome && net.online ? String(Online.welcome.role || "") : "") + "<font color='#ffe36e'><b>&lt;" + player.name + "&gt;</b></font> " + t.replace(/</g, "&lt;"));
				net.chat(t);
				return;
			}
			var cmd:String = t.split(" ")[0].toLowerCase();
			switch (cmd) {
				case "/help":
					msg("Commands: /nexus  /realm  /glands  /guide off  /stats  /quests  /achievements  /who  /trade name  /inspect name  /oracle (O)  /pet (J)  /abyss  /ascend  /leaders  /bug what happened", 0x8fd0ff);
					msg("Keys: X interact with portals, V go to a realm, H jump to the Godlands, O the Oracle. Right-click an item to lock it. Mouse wheel scrolls the chat while it's open. (Change keys under Menu > Controls.)", 0x8fd0ff);
					msg("Social: /party  /p msg  /guild  /guild create Name  /g msg  /tp name  /join name  (L opens the party & guild window)  Group Ironman: /group", 0x8fd0ff);
					var myRole:String = net.online && Online.welcome ? String(Online.welcome.role || "") : "";
					if (net.online && Online.welcome && (Online.welcome.vip || Online.welcome.admin))
						msg("VIP: /l20 (your hero to level 20)  /backpack (a free backpack)  and +15 loot luck. Thank you!", 0xffd75e);
					if (myRole == "tester")
						msg("Tester: ` or /admin opens the testing tools (levels, items, dungeons). What they make stays with you: no trading, selling, listing or dropping items.", 0x80e0a0);
					if (myRole == "mod")
						msg("Moderator: /kick name  /mute name minutes  /unmute  /ban name hours reason (up to 72h)  /unban  /whois name  /graves name  /flags  /bugs  /mods  /vips", 0x60c8ff);
					if (net.online && Online.welcome && Online.welcome.admin)
						msg("Roles: /mod name  /unmod name  /tester name  /untester name  /testers  /vip name [days]  /unvip name  /vips  /mods  /gimremove name" + (myRole == "owner" ? "  /admin name  /unadmin name" : ""), 0xffb040);
					if (net.online && Online.welcome && Online.welcome.admin)
						msg("Admin: /admin (menu)  /admin name  /unadmin name  /admins  /give name 1000 gold|fame|aether (or 3 stone, 2 rune att, 1 cursed, 200 petxp)  /discord (test)  /kick  /ban  /unban  /mute  /unmute  /announce  /restart 5|now|cancel", 0xffb040);
					if (net.online && Online.welcome && Online.welcome.admin) {
						msg("Accounts: /whois name|#12  /graves name  /revive name number  /setpassword name newpassword  /rename name newname  /heroname name hero newname  (any name can be #number)", 0xffb040);
						msg("Anti-cheat: /flags opens the list of flagged players (nobody is disconnected automatically)   Realms: /realms 1 (how many are open)   Bug reports: /bugs", 0xffb040);
					}
					break;
				case "/p":
					var pt:String = t.substr(3);
					if (!net.party.length) { msg("You're not in a party. Invite players from their menu.", 0xff8080); break; }
					if (pt) { channelSay(player.name, pt, "party"); net.partyChat(pt); }
					break;
				case "/g":
					var gt:String = t.substr(3);
					if (!net.guild) { msg("You're not in a guild.", 0xff8080); break; }
					if (gt) { channelSay(player.name, gt, "guild"); net.guildChat(gt); }
					break;
				case "/party": case "/guild":
					var sub:String = (t.split(" ")[1] || "").toLowerCase();
					var rest:String = t.split(" ").slice(2).join(" ");
					var isParty:Boolean = cmd == "/party";
					if (!sub) { toggleSocial(isParty ? 0 : 1); break; }
					if (sub == "create" && !isParty) { createGuild(rest); break; }
					if (sub == "leave") { if (isParty) net.leaveParty(); else net.leaveGuild(); break; }
					if (sub == "invite" || sub == "kick") {
						var who2:RemotePlayer = rest ? net.find(rest) : null;
						if (sub == "kick" && !isParty) { net.kickGuild(rest); break; }
						if (!who2) { msg("No player called " + rest + " here.", 0xff8080); break; }
						if (isParty) { if (sub == "invite") net.inviteParty(who2); else net.kickParty(who2); }
						else net.inviteGuild(who2);
						break;
					}
					msg("Usage: " + cmd + (isParty ? " invite|kick name, /party leave, /p message" : " create Name, /guild invite|kick name, /guild leave, /g message"), 0xff8080);
					break;
				case "/tp": case "/teleport":
					var tpw:RemotePlayer = net.find(t.split(" ")[1] || "");
					if (tpw) teleportTo(tpw); else msg("Usage: /tp name (a player in this world; or click them on the minimap)", 0xff8080);
					break;
				case "/report": case "/kick": case "/ban": case "/unban": case "/mute": case "/unmute": case "/announce":
				case "/restart": case "/unadmin": case "/admins": case "/give": case "/discord":
				case "/group": case "/gim": case "/l20": case "/backpack": case "/maxhero": case "/gear": case "/maxtree": case "/maxasc": case "/siege": case "/halloween": case "/winter": case "/spires": case "/leaders": case "/mod": case "/unmod": case "/mods": case "/tester": case "/untester": case "/testers": case "/gimremove": case "/vip": case "/unvip": case "/vips":
				case "/flags": case "/bugs": case "/realms": case "/whois": case "/graves": case "/revive": case "/setpassword": case "/rename": case "/heroname":
				case "/aevent": case "/akill": case "/aspawn": case "/adungeon":
					if (!net.online) { msg(cmd + " works when you're playing online.", 0xff8080); break; }
					// (/aspawn id with no place: a couple of steps in front of you)
					// (/aspawn id far: 25 tiles off, out of its reach)
					var asp:Array = t.split(" ");
					if (cmd == "/aspawn" && (asp.length == 2 || asp[2] == "far")) {
						// (the first spot round you a monster can stand on: east, then on round)
						var sd:Number = asp[2] == "far" ? 25 : 2.5, sx:Number = player.x + sd, sy:Number = player.y;
						for (var sa:int = 0; sa < 8; sa++) {
							var tx:Number = player.x + Math.cos(sa * Math.PI / 4) * sd, ty:Number = player.y + Math.sin(sa * Math.PI / 4) * sd;
							if (world.canStand(tx, ty, 0.4, true) && !world.isSafe(tx, ty)) { sx = tx; sy = ty; break; }
						}
						t = asp[0] + " " + asp[1] + " " + (Math.round(sx * 100) / 100) + " " + (Math.round(sy * 100) / 100);
					}
					net.serverCommand(t);
					break;
				case "/bug":
					var bt:String = t.substr(4).replace(/^\s+|\s+$/g, "");
					if (!net.online) { msg("Bug reports go to the server: play online, or tell an admin on Discord.", 0xff8080); break; }
					if (bt.length < 5) { msg("Usage: /bug what happened  (e.g. /bug my pet vanished after I swapped heroes)", 0xff8080); break; }
					Online.send({t: "bug", text: bt, ctx: {ver: TitleScreen.VERSION, fps: int(fpsAvg), ping: net is ServerNet ? ServerNet(net).latency : 0}});
					break;
				case "/pet":
					togglePet();
					break;
				case "/oracle":
					toggleOracle();
					break;
				case "/abyss":
				case "/deep":
					toggleAbyss();
					break;
				case "/ascend":
				case "/ascension":
					toggleAscend();
					break;
				case "/wiki":
					toggleWiki();
					break;
				case "/join":
					joinPlayer(t.split(" ")[1] || "");
					break;
				case "/who":
					var who:Array = [];
					for each (var rp:RemotePlayer in net.players) who.push(rp.name);
					msg(who.length ? "Players here (" + who.length + "): " + who.join(", ") : "Nobody else is here.", 0x8fd0ff);
					msg(net.online ? "Online on " + Online.serverName + "." : "Playing offline (other players are simulated).", 0x8fd0ff);
					break;
				case "/trade": case "/tr":
				case "/inspect": case "/in":
					var arg:String = t.split(" ")[1] || "";
					var target:RemotePlayer = arg ? net.find(arg) : null;
					if (!target) { msg(arg ? "No player called " + arg + " here. Try /who." : "Usage: " + cmd + " <name>", 0xff8080); break; }
					if (cmd == "/trade" || cmd == "/tr") net.requestTrade(target);
					else openInspect(target);
					break;
				case "/nexus": case "/n":
					nexus();
					break;
				case "/guide":
					// (an old hand on a new account doesn't need the Getting Started list: /guide off, /guide on)
					var gon:Boolean = String(t.split(" ")[1] || "").toLowerCase() == "on";
					Save.data.guide = gon ? 0 : GUIDE.length;
					Save.data.guideN = 0;
					Save.flush();
					refreshTracker();
					msg(gon ? "The Getting Started list is back (top left)." : "Getting Started list hidden. /guide on brings it back.", 0xaaaaaa);
					break;
				case "/realm":
					// a realm that's open (the server may run just one)
					var openR:Array = [];
					for (var ri:int = 0; ri < realmNames.length; ri++) if (realmNames[ri] && (!net.online || realmCounts[ri] < realmCap)) openR.push(ri);
					if (!openR.length) { msg("Every realm is full right now. Try again soon.", 0xff8080); break; }
					enterPortal(openR[int(Math.random() * openR.length)]);
					break;
				case "/glands":
					if (world.kind != "realm") { msg("/glands only works inside a realm.", 0xff8080); break; }
					// online, the server picks the spot (it checks every move, so a jump it didn't expect is undone)
					if (net.online) { Online.send({t: "glands"}); break; }
					for (var i:int = 0; i < 600; i++) {
						var x:Number = Math.random() * world.N, y:Number = Math.random() * world.N;
						if (world.zoneAt(x, y) == World.GOD_ZONE && world.canStand(x, y, 0.5, false)) {
							player.x = x; player.y = y; player.invulnT = 1.5;
							msg("Teleported to the Godlands.", 0xd090ff);
							Sfx.play("portal");
							return;
						}
					}
					msg("Couldn't find a spot in the Godlands.", 0xff8080);
					break;
				case "/stats":
					msg("Level " + player.level + ", " + player.maxedCount + "/11 maxed, fame " + player.fame + ", kills " + player.kills +
						", crit " + Math.round(player.critChance * 100) + "% x" + player.critMult.toFixed(2), 0x8fd0ff);
					break;
				case "/quests":
					for each (var qe:Object in questList())
						msg((qe.weekly ? "Weekly: " : "") + qe.text + "  " + qe.p + "/" + qe.goal + (qe.claimed ? "  (claimed)" : ""), 0x9cff7a);
					break;
				case "/achievements":
				case "/ach":
					var ast:Object = achState(), nd:int = 0;
					for each (var ac:Object in Data.ACHIEVEMENTS) if (ast.done[ac.id]) nd++;
					msg("Achievements: " + nd + "/" + Data.ACHIEVEMENTS.length + " unlocked. See the Quest Board in the Nexus.", 0xffd75e);
					break;
				case "/admin":
					// "/admin" opens the admin menu; "/admin name" makes that player an admin (server admins only)
					if (t.split(" ").length > 1 && String(t.split(" ")[1]).length) {
						if (!net.online) { msg("/admin name works when you're playing online.", 0xff8080); break; }
						net.serverCommand(t);
					} else toggleAdmin();
					break;
				case "/tips":
					Save.data.tips = {};
					Save.flush();
					msg("Tips will be shown again.", 0x8fd0ff);
					break;
				default:
					msg("Unknown command " + cmd + ". Type /help.", 0xff8080);
			}
		}

		/** One-time hint for new players. */
		public function tip(id:String, text:String):void {
			if (sandbox) return;
			if (!Save.data.tips) Save.data.tips = {};
			if (Save.data.tips[id]) return;
			Save.data.tips[id] = true;
			Save.flush();
			pushChat("<font color='#5ee08a'><b>TIP</b></font><font color='#4a6a8a'>  |  </font><font color='#a8d8ff'>" + text + "</font>");
		}

		/** Screen shake (can be turned off in Menu > Settings). */
		public function shake(secs:Number, amp:Number):void {
			if (!opt("shake")) return;
			if (amp >= shakeAmp || shakeT <= 0) shakeAmp = amp;
			shakeT = Math.max(shakeT, secs);
		}

		// ------------------------------------------------------------ menu / options
		public static function opt(name:String):Boolean {
			var o:Object = Save.data.opt || {};
			return o[name] !== false;
		}

		/**
		 * V-Sync (Settings): on, frames wait for the screen and the game runs at 60; off, it draws
		 * as soon as a frame is ready, up to 240 a second (less input lag, maybe some tearing).
		 * The AIR runtime only lets it change once it says it can (vsyncStateChangeAvailability).
		 */
		public static function applyVsync(st:Stage):void {
			if (!st) return;
			var on:Boolean = opt("vsync");
			st.frameRate = on ? 60 : 240;
			Ui.FRAME = 1 / st.frameRate;
			try { st["vsyncEnabled"] = on; } catch (e:Error) {}
			if (!vsyncHooked) {
				vsyncHooked = true;
				st.addEventListener("vsyncStateChangeAvailability", function(ev:Event):void {
					if (ev["available"]) try { st["vsyncEnabled"] = opt("vsync"); } catch (e2:Error) {}
				});
			}
		}
		private static var vsyncHooked:Boolean = false;

		/** Chat text sizes (Settings: Chat size): name, font size. */
		private static const CHAT_SIZES:Array = [["Small", 12], ["Normal", 15], ["Large", 18], ["Huge", 22]];
		private function chatScaleIdx():int {
			var i:int = Save.data.opt && Save.data.opt.chatSize != undefined ? int(Save.data.opt.chatSize) : 1;
			return Math.max(0, Math.min(CHAT_SIZES.length - 1, i));
		}
		private function setChatScale(i:int):void {
			if (!Save.data.opt) Save.data.opt = {};
			Save.data.opt.chatSize = i;
			Save.flush();
			applyChatScale();
		}
		/** The chat log and the line you type in at the chosen size. */
		private function applyChatScale():void {
			var size:int = CHAT_SIZES[chatScaleIdx()][1];
			for each (var tf:TextField in [chat, chatInput]) {
				if (!tf) continue;
				var f:TextFormat = tf.defaultTextFormat;
				f.size = size;
				tf.defaultTextFormat = f;
				tf.setTextFormat(f);
			}
			if (chatInput) { chatInput.height = size + 9; chatInput.y = VIEW_H - chatInput.height - 6 - (Hud.STRIP_H + 34); }
			refreshChat();
		}

		private static function setOpt(name:String, v:Boolean):void {
			if (!Save.data.opt) Save.data.opt = {};
			Save.data.opt[name] = v;
			Save.flush();
		}

		/**
		 * The menu (Esc / P) is an overlay: the game keeps running behind it.
		 * Pages: the main menu, Settings and Controls (rebind every key).
		 */
		private var menuPage:String = "main";
		private var rebinding:String = null;
		private static const MENU_W:int = 460;

		private function buildPauseMenu():void {
			pauseLayer = new Sprite();
			pauseButtons = new Sprite();
			pauseLayer.addChild(pauseButtons);
			pauseLayer.visible = false;
			addChild(pauseLayer);
		}

		private function refreshPauseMenu():void {
			pauseButtons.removeChildren();
			var gr:* = pauseLayer.graphics;
			gr.clear();
			var w:int = menuPage == "main" ? MENU_W : 640;
			var x0:int = int((VIEW_W - w) / 2);
			var title:Sprite = Ui.heading({main: "Menu", settings: "Settings", controls: "Controls"}[menuPage], 26, 0xe8dcff, w);
			title.x = x0; title.y = 50;
			pauseButtons.addChild(title);
			var sub:TextField = Ui.text(12, 0x9a9a9a, false, "center", w - 20);
			sub.x = x0 + 10; sub.y = 86;
			pauseButtons.addChild(sub);
			var y:int = 112;
			var bx:int = x0 + (w - 300) / 2;
			var add:Function = function(label:String, fn:Function, h:int = 38, gap:int = 46):void {
				var b:Sprite = Ui.button(label, 300, h, fn, 16);
				b.x = bx; b.y = y;
				pauseButtons.addChild(b);
				y += gap;
			};
			if (menuPage == "main") {
				sub.text = "The game keeps running while this menu is open.";
				add("Resume", function():void { setPaused(false); });
				add("Settings", function():void { menuPage = "settings"; refreshPauseMenu(); });
				add("Controls", function():void { menuPage = "controls"; refreshPauseMenu(); });
				y += 10;
				add("Save & Quit to Menu", function():void { saveCharacter(); Online.sendSave(); quitRequested = true; });
			} else if (menuPage == "settings") {
				sub.text = "Saved with your account.";
				var onOff:Function = function(name:String):String { return opt(name) ? "On" : "Off"; };
				var toggle:Function = function(name:String):Function {
					return function():void { setOpt(name, !opt(name)); refreshPauseMenu(); };
				};
				var sl:Sprite = Ui.slider("Volume", 280, Sfx.volume, function(v:Number):void { Sfx.volume = v; });
				sl.addEventListener(MouseEvent.MOUSE_UP, function(e:MouseEvent):void { Sfx.play("coin"); });
				sl.x = x0 + (w - 280) / 2; sl.y = y;
				pauseButtons.addChild(sl);
				y += 54;
				// (two columns, so every setting fits on the screen)
				var n:int = 0;
				var set2:Function = function(label:String, fn:Function):void {
					var b:Sprite = Ui.button(label, 290, 28, fn, 14);
					b.x = x0 + 20 + (n % 2) * 300; b.y = y;
					pauseButtons.addChild(b);
					if (n % 2 == 1) y += 33;
					n++;
				};
				set2("Sound: " + (Sfx.muted ? "Off" : "On"), function():void { Sfx.muted = !Sfx.muted; refreshPauseMenu(); });
				set2("Show players: " + (opt("allplayers") ? "Everyone" : "Party & guild"), toggle("allplayers"));
				set2("Player names: " + onOff("names"), toggle("names"));
				set2("Chat bubbles: " + onOff("bubbles"), toggle("bubbles"));
				set2("Other players' shots: " + (opt("allyshots") ? "Shown" : "Hidden"), toggle("allyshots"));
				set2("Your shots: " + (opt("myshotsolid") ? "Solid" : "See-through"), toggle("myshotsolid"));
				set2("Damage numbers: " + onOff("dmg"), toggle("dmg"));
				set2("Particles: " + onOff("parts"), toggle("parts"));
				set2("Screen shake: " + onOff("shake"), toggle("shake"));
				set2("Game cursor: " + onOff("cursor"), toggle("cursor"));
				set2("V-Sync: " + (opt("vsync") ? "On (60 FPS)" : "Off (up to 240)"), function():void { setOpt("vsync", !opt("vsync")); applyVsync(stage); refreshPauseMenu(); });
				set2("Quest tracker: " + onOff("tracker"), function():void { setOpt("tracker", !opt("tracker")); refreshTracker(); refreshPauseMenu(); });
				set2("Chat size: " + CHAT_SIZES[chatScaleIdx()][0], function():void { setChatScale((chatScaleIdx() + 1) % CHAT_SIZES.length); refreshPauseMenu(); });
				set2("Loot filter: " + LootBag.FILTERS[int(Save.data.lootFilter || 0)], function():void { Save.data.lootFilter = (int(Save.data.lootFilter || 0) + 1) % LootBag.FILTERS.length; Save.flush(); refreshPauseMenu(); });
				set2("Auto-drink stat potions: " + (Save.data.autoPots ? "On" : "Off"), function():void { Save.data.autoPots = !Save.data.autoPots; Save.flush(); refreshPauseMenu(); });
				if (n % 2 == 1) y += 33;
				y += 6;
				add("Back", function():void { menuPage = "main"; refreshPauseMenu(); }, 28, 33);
			} else {
				sub.text = rebinding ? "Press the new key for \"" + Keys.action(rebinding).name + "\" (Esc cancels)."
					: "Click a key to change it. Esc, Enter and ` can't be changed; the arrow keys always move too.";
				sub.textColor = rebinding ? 0xffd75e : 0x9a9a9a;
				var col:int = 0, ry:int = y;
				var half:int = Math.ceil(Keys.ACTIONS.length / 2);
				for (var i:int = 0; i < Keys.ACTIONS.length; i++) {
					var act:Object = Keys.ACTIONS[i];
					col = i < half ? 0 : 1;
					var cy:int = y + (i % half) * 27;
					var lab:TextField = Ui.text(13, 0xdddddd, false, "left", 180);
					lab.text = act.name;
					lab.x = x0 + 20 + col * 310; lab.y = cy + 3;
					pauseButtons.addChild(lab);
					// (two actions on one key: shown in red, so the clash can be fixed)
					if (Keys.clash(act.id)) { lab.textColor = 0xff6060; lab.text = act.name + " (clash!)"; }
					var kb:Sprite = Ui.button(rebinding == act.id ? "..." : Keys.name(Keys.k(act.id)), 100, 24, rebindFn(act.id), 13);
					kb.x = x0 + 200 + col * 310; kb.y = cy;
					pauseButtons.addChild(kb);
					ry = Math.max(ry, cy + 27);
				}
				y = ry + 12;
				var rs:Sprite = Ui.button("Reset to defaults", 200, 32, function():void { Keys.resetAll(); rebinding = null; refreshPauseMenu(); }, 14);
				rs.x = x0 + w / 2 - 210; rs.y = y;
				pauseButtons.addChild(rs);
				var bk:Sprite = Ui.button("Back", 200, 32, function():void { rebinding = null; menuPage = "main"; refreshPauseMenu(); }, 14);
				bk.x = x0 + w / 2 + 10; bk.y = y;
				pauseButtons.addChild(bk);
				y += 46;
			}
			Ui.panel(gr, x0, 40, w, y - 40 + 10, 0x1e2026, 0x8a8a9a, 0.93);
		}

		private function rebindFn(id:String):Function {
			return function():void {
				rebinding = id;
				input.capture = function(code:uint):void {
					if (code == 27) { rebinding = null; refreshPauseMenu(); return; }
					if (!Keys.bind(id, code)) msg(Keys.name(code) + " can't be bound.", 0xff8080);
					else msg(Keys.action(id).name + ": " + Keys.name(code), 0x80e0ff);
					rebinding = null;
					refreshPauseMenu();
				};
				refreshPauseMenu();
			};
		}

		private function setPaused(v:Boolean):void {
			paused = v;
			pauseLayer.visible = v;
			rebinding = null;
			input.capture = null;
			if (v) {
				menuPage = "main";
				addChild(pauseLayer);
				refreshPauseMenu();
			}
			refocus();
		}

		private function buildCounters():void {
			var icons:Array = ["fame", "gold", "onrane", "skull"];
			var tfs:Array = [];
			// each counter sits in a small glass pill, the icon in a dark socket at its right end
			var pills:Shape = new Shape();
			pills.cacheAsBitmap = true;
			addChild(pills);
			for (var i:int = 0; i < 4; i++) {
				var col:int = i % 2, row:int = int(i / 2);
				var px:int = VIEW_W - 252 + col * 124, py:int = 232 + row * 25;
				Hud.glass(pills.graphics, px, py, 118, 22, Hud.EDGE, 11);
				pills.graphics.lineStyle(1, Hud.GOLD, 0.9);
				pills.graphics.beginFill(0x0d0a16);
				pills.graphics.drawCircle(px + 107, py + 11, 10);
				pills.graphics.endFill();
				pills.graphics.lineStyle();
				var tf:TextField = Ui.text(14, 0xffffff, true, "right", 86, true);
				tf.x = px + 6; tf.y = py + 1;
				var ic:Bitmap = new Bitmap(Sprites.get(icons[i]));
				ic.scaleX = ic.scaleY = 0.5;
				ic.x = px + 107 - ic.width / 2; ic.y = py + 11 - ic.height / 2;
				addChild(tf); addChild(ic);
				tfs.push(tf);
			}
			fameTf = tfs[0]; goldTf = tfs[1]; onraneTf = tfs[2]; killTf = tfs[3];
		}

		private static const BOSS_W:int = 236;

		private function buildBossPanel():void {
			// damage meter, styled like the RotMG boss leaderboard
			bossPanel = new Sprite();
			// (kept small: it sits over the fight)
			Ui.panel(bossPanel.graphics, 0, 0, BOSS_W, 72, 0x2a2a2a, 0x454545, 0.8);
			bossName = Ui.text(15, 0xc83030, true, "center", BOSS_W, true);
			bossName.y = 1;
			bossPanel.addChild(bossName);
			bossBar = new Shape();
			bossBar.x = 10; bossBar.y = 24;
			bossPanel.addChild(bossBar);
			var icon:Bitmap = new Bitmap(Sprites.get(player.spriteId));
			icon.scaleX = icon.scaleY = 0.33;
			icon.x = 8; icon.y = 36;
			bossPanel.addChild(icon);
			dmgBar = new Shape();
			dmgBar.x = 30; dmgBar.y = 37;
			bossPanel.addChild(dmgBar);
			dmgTf = Ui.text(11, 0xffffff, true, "left", BOSS_W - 40, true);
			dmgTf.x = 34; dmgTf.y = 36;
			bossPanel.addChild(dmgTf);
			bossInfo = Ui.text(10, 0xaaaaaa, true, "left", 130, true);
			bossInfo.x = 10; bossInfo.y = 55;
			bossPanel.addChild(bossInfo);
			thresholdTf = Ui.text(10, 0x7fd07f, true, "right", 100, true);
			thresholdTf.x = BOSS_W - 110; thresholdTf.y = 55;
			bossPanel.addChild(thresholdTf);
			// (top centre, and only while you're fighting a boss)
			bossPanel.x = int((VIEW_W - BOSS_W) / 2); bossPanel.y = 30;
			bossPanel.visible = false;
			bossPanel.mouseEnabled = bossPanel.mouseChildren = false;
			addChild(bossPanel);
		}

		// per-world state lives on the World, so each realm keeps its own monsters and loot
		public function get enemies():Vector.<Enemy> { return world.enemies; }
		public function get bags():Vector.<LootBag> { return world.bags; }
		public function get boss():Enemy { return world.boss; }
		public function set boss(e:Enemy):void { world.boss = e; }
		public function get gold():int { return int(Save.data.gold || 0); }
		public function get onrane():int { return int(Save.data.onrane || 0); }
		public function addGold(n:int):void { if (runSnap && n > 0) return; Save.data.gold = gold + n; }
		public function addOnrane(n:int):void { if (runSnap && n > 0) return; Save.data.onrane = onrane + n; }
		public function get nearMarket():Boolean { return nearStation != null && nearStation.kind == "market"; }
		public function get inNexus():Boolean { return world == nexusWorld; }

		/** Dropped and opened portals close after this many seconds. */
		public static const PORTAL_TIME:Number = 30;
		private static const KEYS_X:Number = 130.5, KEYS_Y:Number = 112.5;
		private static const PORTAL_COLORS:Array = [0x4aa8ff, 0xff5ac8, 0x5ae06a, 0xffb040, 0xc080ff, 0x40e0e0];

		private function buildNexus():void {
			// online servers can run up to 6 realms at once
			// the Realm Gate along the north wall
			var px:Array = Online.connected ? [85.5, 91.5, 97.5, 103.5, 109.5, 115.5] : [91.5, 100.5, 109.5];
			for (var i:int = 0; i < px.length; i++) addPortal(nexusWorld, px[i], 70.5, "realm", i, PORTAL_COLORS[i]);
			// the vault: a portal in the west wing to your own treasury
			addPortal(nexusWorld, 70.5, 98.5, "vault", 0, 0xf0c030, 0, 0, false);
			// and across from it in the east wing, the way down into the Endless Abyss
			if (Online.connected) addPortal(nexusWorld, 130.5, 98.5, "deep", 0, 0xa060ff, 0, 0, false);

			// east wing: the Starforge and Raid Table; west wing: Fame Store and Pet Yard; south: Marketplace and Quest Board
			stations.push({x: 127.5, y: 92.5, kind: "forge", spr: "anvil", label: makeLabel("Starforge", 0xc080ff), w: "nexus"});
			stations.push({x: 127.5, y: 104.5, kind: "raids", spr: "raidtable", label: makeLabel("Raid Table", 0xff3050), w: "nexus"});
			stations.push({x: 74.5, y: 88.5, kind: "skins", spr: "famekeeper", label: makeLabel("Fame Store", 0xff9a2e), w: "nexus"});
			stations.push({x: 74.5, y: 108.5, kind: "pets", spr: "nest", label: makeLabel("Pet Yard", 0x60c0ff), w: "nexus"});
			stations.push({x: 108.5, y: 120.5, kind: "market", spr: "merchant", label: makeLabel("Marketplace", 0x6fe08f), w: "nexus"});
			stations.push({x: KEYS_X, y: KEYS_Y, kind: "keys", spr: "keysmith", label: makeLabel("Key Merchant", 0x80d0ff), w: "nexus"});
			// beside the way down into the Abyss: its shop, for the points its runs earn
			if (Online.connected) stations.push({x: 132.5, y: 95.5, kind: "abyssshop", spr: "abyss_chest", label: makeLabel("Abyss Shop", 0xd080ff), w: "nexus"});
			// signposts by the entrance, for finding your way the first time
			stations.push({x: 96.5, y: 123.2, kind: "deco", spr: "signpost", w: "nexus",
				label: makeLabel("<font size='12'><b>North:</b> Realm portals\n<b>West:</b> Vault, Fame Store, Pet Yard\n<b>Here:</b> Quest Board</font>", 0xf0e0b0)});
			stations.push({x: 104.5, y: 123.2, kind: "deco", spr: "signpost", w: "nexus",
				label: makeLabel("<font size='12'><b>North-east:</b> Guild Hall\n<b>East:</b> Starforge, Raid Table\n<b>Here:</b> Marketplace</font>", 0xf0e0b0)});
			for each (var sgn:Object in stations) if (sgn.spr == "signpost") sgn.label.width = 230;
			// the portal to your guild's hall, with its banner flying beside it
			addPortal(nexusWorld, GUILD_X, GUILD_Y, "ghall", 0, 0x80ff80, 0, 0, false);
			stations.push({x: GUILD_X - 2, y: GUILD_Y - 0.4, kind: "deco", spr: Sprites.hallFlag(""), label: makeLabel("", 0xffffff), w: "nexus", flag: true});
			// inside the Guild Hall: the bank and Hall of Fame in the west aisle, the goals board and Banner Loom in the east,
			// and the guild's banners over the dais
			stations.push({x: 86.5, y: 96.5, kind: "guildhall", mode: "bank", spr: "chest", label: makeLabel("Guild Bank", Ui.GOLD), w: "ghall"});
			stations.push({x: 86.5, y: 104.5, kind: "guildhall", mode: "rank", spr: "famekeeper", label: makeLabel("Hall of Fame", 0xff9a2e), w: "ghall"});
			stations.push({x: 114.5, y: 96.5, kind: "guildhall", mode: "goals", spr: "questboard", label: makeLabel("Guild Goals", 0xf0d080), w: "ghall"});
			stations.push({x: 114.5, y: 104.5, kind: "guildhall", mode: "banners", spr: Sprites.hallFlag(""), label: makeLabel("Banner Loom", 0x80ff80), w: "ghall", flag: true});
			for each (var dbx:Number in [95.5, 105.5]) stations.push({x: dbx, y: 82.2, kind: "deco", spr: Sprites.hallFlag(""), label: makeLabel("", 0xffffff), w: "ghall", flag: true});
			for each (var hs:Object in stations) if (hs.w == "ghall") hs.label.visible = false;
			stations.push({x: 92.5, y: 120.5, kind: "quests", spr: "questboard", label: makeLabel("Quest Board", 0xf0d080), w: "nexus"});
			// the Vault Keeper sells more chests
			stations.push({x: 94.5, y: 107.5, kind: "vaultkeeper", spr: "merchant", label: makeLabel("Vault Keeper", Ui.GOLD), w: "vault"});
			stations[stations.length - 1].label.visible = false;
			// Group Ironman heroes' shared chest (only they see it)
			stations.push({x: 106.5, y: 107.5, kind: "groupstore", spr: "chest", label: makeLabel("Group Storage", 0x7fd8a8), w: "vault", only: "group"});
			stations[stations.length - 1].label.visible = false;
			// the eight heroes of Eldmere, in stone, around the fountain
			for (var si:int = 0; si < Data.CLASS_ORDER.length; si++) {
				var sa:Number = (si + 0.5) * Math.PI * 2 / Data.CLASS_ORDER.length;
				statues.push({x: 100.5 + Math.cos(sa) * 9, y: 98.5 + Math.sin(sa) * 9, cls: Data.CLASS_ORDER[si]});
			}
			decor = new NexusDecor(this, nexusWorld, makeLabel);
			arenas = new SetPieceDecor(this);

			promptPanel = new Sprite();
			Ui.panel(promptPanel.graphics, 0, 0, 280, 78, 0x262626, 0x6a6a6a, 0.94);
			promptTf = Ui.text(17, 0xffffff, true, "center", 280, true);
			promptTf.y = 6;
			promptPanel.addChild(promptTf);
			var btn:Sprite = Ui.button("Enter", 120, 30, function():void { if (nearPortal) usePortal(nearPortal); });
			btn.x = 80; btn.y = 40;
			promptPanel.addChild(btn);
			promptPanel.x = (VIEW_W - 280) / 2;
			promptPanel.y = VIEW_H - 250;
			promptPanel.visible = false;
			addChild(promptPanel);

			stationPanel = new Sprite();
			stationPanel.visible = false;
			addChild(stationPanel);
		}

		private function makeLabel(text:String, color:uint):TextField {
			var lab:TextField = Ui.text(13, color, true, "center", 160, true);
			lab.htmlText = text;
			worldLayer.addChildAt(lab, worldLayer.getChildIndex(floatLayer));
			return lab;
		}

		private function addPortal(w:World, x:Number, y:Number, kind:String, idx:int, color:uint, life:Number = 0, seed:uint = 0, share:Boolean = true, ax:Number = NaN, ay:Number = NaN):void {
			// never in a wall or out past it: a boss's portals stand on its side of the wall
			if (!isNaN(ax) || !w.walkable(x, y)) {
				var spot:Array = w.reachableNear(x, y, isNaN(ax) ? x : ax, isNaN(ay) ? y : ay);
				x = spot[0]; y = spot[1];
			}
			var lab:TextField = makeLabel("", 0xffffff);
			lab.visible = w == world;
			if (kind == "dungeon" && !seed) seed = 1 + uint(Math.random() * 0x7ffffffe);
			// a portal the world already has (shared again by another player) is not added twice
			if (seed) for each (var dup:Object in w.portals) if (dup.kind == kind && dup.seed == seed) { lab.parent.removeChild(lab); return; }
			// timed portals close at a fixed moment, whether or not anyone is watching
			var p:Object = {x: x, y: y, kind: kind, idx: idx, color: color, label: lab, life: life, seed: seed, until: life > 0 ? getTimer() + life * 1000 : 0, born: getTimer()};
			w.portals.push(p);
			// dropped dungeon portals are shared: everyone here can enter the same dungeon
			if (share && kind == "dungeon" && w == world && w.key != "nexus") sync.portal(p);
		}

		/** The world host dropped a dungeon portal. */
		public function netPortal(x:Number, y:Number, kind:String, idx:int, color:uint, life:Number, seed:uint, by:String = ""):void {
			if (kind == "raid" && Bosses.RAIDS[idx % RAID_HEROIC]) {
				// (online, the server announces it: raidOpened)
				addPortal(world, x, y, kind, idx, color, life, seed, false);
				if (by) for each (var rp:Object in world.portals) if (rp.kind == "raid" && rp.seed == seed) rp.by = by;
				if (!(net && net.online)) { var rn:String = Bosses.raidName(idx % RAID_HEROIC, idx >= RAID_HEROIC); showBanner(rn + " is open!", color, 3); }
				return;
			}
			if (kind != "dungeon" || !Data.DUNGEONS[idx]) return;
			addPortal(world, x, y, kind, idx, color, life, seed, false);
			msg("A portal to " + Data.theName(Data.DUNGEONS[idx].name) + " has opened!", Data.DUNGEONS[idx].color);
		}

		/** A realm event appeared on the host's game. */
		/** The server (or host) says event boss e's arena changes: phase k, after `warn` seconds or now (go). */
		public function arenaPhase(e:Enemy, k:int, warn:Number, go:Boolean):void {
			if (arenas) arenas.phase(e, k, warn, go);
		}

		public function eventAppeared(e:Enemy):void {
			showBanner(e.def.name + " has appeared!", 0xff70ff, 3.5);
			if (e.def.setpiece) msg(e.def.setpiece.hint, 0xffb0ff);
			Sfx.play("boss");
			player.bossDmg = 0;
		}

		/** Online: run fn once we know this game runs the world's monsters (offline: now). */
		private function whenHost(fn:Function):void {
			if (!net.online || sync.hostKey == world.key) fn();
			else world.pendingPopulate = fn;
		}

		// ------------------------------------------------------------ the vault
		/** Chests you own (3 to start, up to 10). */
		/** (each hero mode has its own vault, with its own chests: Data.vaultOf) */
		private function get vaultChests():int {
			var m:String = player.mode || "";
			var n:int = !m ? int(Save.data.vaultChests || VAULT_START) : int((Save.data.vaultChestsBy && Save.data.vaultChestsBy[m]) || VAULT_START);
			return Math.max(VAULT_START, Math.min(VAULT_CHESTS, n));
		}
		private function set vaultChests(n:int):void {
			var m:String = player.mode || "";
			if (!m) { Save.data.vaultChests = n; return; }
			if (!Save.data.vaultChestsBy || typeof Save.data.vaultChestsBy != "object") Save.data.vaultChestsBy = {};
			Save.data.vaultChestsBy[m] = n;
		}
		/** What the vault is called for this hero: "Vault", or "Ironman Vault" and so on. */
		private function get vaultName():String { return player.mode ? Data.findMode(player.mode).name + " Vault" : "Vault"; }

		/** Gold for the next chest: 1,000 for the 4th, rising by 500 each. */
		private function nextChestCost():int { return 1000 + (vaultChests - VAULT_START) * 500; }

		/** Where chest k stands: two rows of five. */
		private static function chestSpot(k:int):Array { return [90.5 + (k % 5) * 5, k < 5 ? 93.5 : 99.5]; }

		/** Walk through the vault portal into your own vault. */
		private function enterVault():void {
			if (!vaultWorld) {
				vaultWorld = new World("vault", "Vault");
				vaultWorld.key = soloKey();
				addPortal(vaultWorld, 100.5, 112.2, "nexus", 0, 0xffffff, 0, 0, false);
			}
			fillVault();
			Sfx.play("portal");
			switchWorld(vaultWorld, vaultWorld.spawnX, vaultWorld.spawnY);
			showBanner(vaultName, player.mode ? Data.findMode(player.mode).col : Ui.GOLD, 2);
			tip("vault", "Stand by a chest to see what's inside. Drag items between it and your inventory. The Vault Keeper sells more chests.");
		}

		/** Your guild's hall: one shared world per guild, where members meet, bank, plan and fly their banners. */
		private function enterGuildHall():void {
			if (!net || !net.online || !net.guild) { msg("Only guild members can enter a Guild Hall.", 0xff8080); return; }
			var gname:String = String(net.guild.name);
			var key:String = "ghall:" + gname.toLowerCase();
			if (!guildWorld || guildWorld.key != key) {
				guildWorld = new World("guildhall", gname + " Guild Hall");
				guildWorld.key = key;
				addPortal(guildWorld, 100.5, 115.4, "nexus", 0, 0xffffff, 0, 0, false);
			}
			hallView = null;
			Online.send({t: "ghView"});
			Sfx.play("portal");
			switchWorld(guildWorld, guildWorld.spawnX, guildWorld.spawnY);
			showBanner(gname, 0x80ff80, 2.5);
			tip("ghall", "Your Guild Hall: the bank and Hall of Fame are on the west aisle, the goals board and Banner Loom on the east. Every member online can meet you here.");
		}

		/** Lays out a chest for every one you own, filled from your save (8 slots each). */
		private function fillVault():void {
			var w:World = vaultWorld;
			w.bags.length = 0;
			var saved:Array = Data.vaultOf(Save.data, player.mode || "");
			for (var k:int = 0; k < vaultChests; k++) {
				var items:Array = [];
				for (var i:int = k * LootBag.MAX; i < (k + 1) * LootBag.MAX && i < saved.length; i++) if (saved[i]) items.push(saved[i]);
				var at:Array = chestSpot(k);
				var b:LootBag = new LootBag(at[0], at[1], items);
				b.vault = true;
				b.chest = k;
				b.refresh();
				w.bags.push(b);
			}
		}

		/** Writes every chest back into the save: 8 slots per chest, empty slots as nulls. */
		private function saveVault():void {
			if (!vaultWorld) return;
			var out:Array = [];
			for (var k:int = 0; k < vaultChests; k++) {
				var b:LootBag = null;
				for each (var vb:LootBag in vaultWorld.bags) if (vb.chest == k) b = vb;
				for (var i:int = 0; i < LootBag.MAX; i++) out.push(b && b.items[i] ? b.items[i] : null);
			}
			while (out.length && out[out.length - 1] == null) out.pop();
			Data.setVault(Save.data, player.mode || "", out);
			// the vault and the inventory change together: save both in the same upload,
			// or the server would see the item in both (or neither) and refuse the save
			saveCharacter();
			Save.flush();
		}

		private function buyChest():void {
			if (vaultChests >= VAULT_CHESTS) { msg("Your vault already has every chest.", Ui.GOLD); return; }
			var cost:int = nextChestCost();
			if (gold < cost) { msg("The next chest costs " + cost + " gold.", 0xff8080); return; }
			addGold(-cost);
			saveVault();
			vaultChests = vaultChests + 1;
			Save.flush();
			fillVault();
			var at:Array = chestSpot(vaultChests - 1);
			ring(at[0], at[1], Ui.GOLD, 24);
			Sfx.play("level", 0.7);
			msg("A new chest is yours (" + vaultChests + "/" + VAULT_CHESTS + "). +8 vault slots.", Ui.GOLD);
			refreshStation();
		}

		private function realmStatus(i:int):String {
			if (net && net.online) return (realmCounts[i] || 0) + " / " + realmCap + " players";
			var r:World = realms[i];
			if (!r) return "New realm";
			if (r.closed) return "Closed - new realm";
			if (r.boss) return r.boss.def.name + " is awake!";
			return "Events " + r.eventsDone + "/" + Data.EVENTS_PER_REALM;
		}

		private static function capFirst(t:String):String { return t ? t.charAt(0).toUpperCase() + t.substr(1) : ""; }

		private function portalTitle(p:Object):String {
			if (p.kind == "realm") return realmNames[p.idx] + " Realm";
			if (p.kind == "dungeon") return Data.DUNGEONS[p.idx].name;
			if (p.kind == "elder") return "Dark Elder's Chamber";
			if (p.kind == "raid") return Bosses.raidName(p.idx % RAID_HEROIC, p.idx >= RAID_HEROIC);
			if (p.kind == "deep") return "The Endless Abyss";
			if (p.kind == "vault") return "Your " + vaultName;
			if (p.kind == "ghall") return "Guild Hall";
			if (p.kind == "trial" && world.raid) return world.raid.places[p.idx + 1];
			return "Nexus";
		}

		public function usePortal(p:Object):void {
			if (p.kind == "deep" && !deepAllowed()) return;
			if (p.kind == "ghall" && !(net && net.online && net.guild)) {
				msg("Only guild members can enter a Guild Hall (online). Make or join a guild in the Social window.", 0xff8080);
				return;
			}
			travel(function():void { usePortalNow(p); });
		}

		public function usePortalNow(p:Object):void {
			if (p.kind == "realm") enterPortal(p.idx);
			else if (p.kind == "dungeon") enterDungeon(p.idx, p.seed);
			else if (p.kind == "elder") enterArena();
			else if (p.kind == "raid") enterRaid(p.idx % RAID_HEROIC, p.seed, p.idx >= RAID_HEROIC);
			else if (p.kind == "deep") enterDeep(0);
			else if (p.kind == "vault") enterVault();
			else if (p.kind == "ghall") enterGuildHall();
			else if (p.kind == "trial") trialStep(p.idx);
			else nexusNow();
		}

		// ------------------------------------------------------------- admin menu
		/** A tester (not an admin) on this server: the admin menu's own-hero tools, and nothing they make can leave them. */
		public function get isTester():Boolean { return !!(net && net.online && Online.welcome && Online.welcome.tester && !Online.welcome.admin); }

		/** The role changed: the admin menu is built again for it next time. */
		public function adminReset():void {
			if (admin && admin.parent) removeChild(admin);
			admin = null;
		}

		public function toggleAdmin():void {
			// online, only the server's admins (and its testers) get the testing tools
			if (net && net.online && !(Online.welcome && (Online.welcome.admin || Online.welcome.tester)) && !(admin && admin.visible)) {
				msg("The admin menu is turned off on this server.", 0xff8080);
				return;
			}
			if (!admin) {
				admin = new AdminMenu(this);
				admin.x = int((VIEW_W - AdminMenu.W) / 2);
				admin.y = 56;
				admin.visible = false;
			}
			admin.visible = !admin.visible;
			if (admin.visible) {
				addChild(admin);
				if (paused) setPaused(false);
			}
		}

		/** True while the mouse is over a panel that should swallow clicks (no shooting through it). */
		/** What the game cursor should look like: a crosshair over the world, red over a monster. */
		private function cursorMode():int {
			if (!stage || !input || !player) return Cursor.ARROW;
			var mx:Number = stage.mouseX, my:Number = stage.mouseY;
			if (mx >= VIEW_W || my < 0 || my >= VIEW_H || uiCaptured()) return Cursor.ARROW;
			if (chatInput && chatInput.visible && chatInput.hitTestPoint(mx, my, true)) return Cursor.ARROW;
			// in screen space, around the drawn body (sprites stand above their foot point)
			var sx:Number = mx / zoom, sy:Number = my / zoom;
			for each (var e:Enemy in enemies) {
				if (e.dead) continue;
				var rr:Number = Math.max(14, e.r * TS * 1.15);
				var dx:Number = sx - scrX(e.x, e.y), dy:Number = sy - (scrY(e.x, e.y) - e.r * TS * 0.5);
				if (dx * dx + dy * dy < rr * rr) return Cursor.AIM_FOE;
			}
			return Cursor.AIM;
		}

		public function uiCaptured():Boolean {
			var mx:Number = stage.mouseX, my:Number = stage.mouseY;
			if (paused && pauseLayer.hitTestPoint(mx, my, true)) return true;
			// (the HUD lies over the world: clicking it doesn't shoot)
			if (hud && hud.overHud(mx, my)) return true;
			for each (var w:Sprite in [playerMenu, tradeWin, inspectWin, flagsWin, marketWin, oracleWin, ascWin, abyssWin, boonPicker, petWin, bugsWin, requestPopup, social, wiki, skillWin]) if (w && w.hitTestPoint(mx, my, true)) return true;
			return admin != null && admin.visible && admin.hitTestPoint(mx, my, true);
		}

		public function adminRefresh():void {
			hud.refresh();
		}

		public function adminMaxLevel():void {
			for (var n:int = 0; n < 40 && player.level < Player.MAX_LEVEL; n++) player.gainXp(Math.max(1, player.xpNext - player.xp), this);
			player.hp = player.maxHp; player.mp = player.maxMp;
		}

		/** Every skill in this hero's tree at its top rank (online, the server's copy: /maxtree). */
		public function adminMaxTree():void {
			if (net.online) { net.serverCommand("/maxtree"); return; }
			player.skills = {};
			for each (var sk:Object in Data.SKILLS) player.skills[sk.id] = sk.max;
			player.tree2 = true;
			player.hp = player.maxHp; player.mp = player.maxMp;
			saveCharacter();
			hud.refresh();
			msg("Every skill in the tree is at its top rank.", 0x80e0ff);
		}

		/** Every Ascension perk at its top rank, for the account (online, the server's: /maxasc). */
		public function adminMaxAscension():void {
			if (net.online) { net.serverCommand("/maxasc"); return; }
			var a:Object = Save.data.asc && typeof Save.data.asc == "object" ? Save.data.asc : (Save.data.asc = {pts: 0, r: {}, n: 0});
			if (!a.r) a.r = {};
			for each (var pk:Object in Data.ASC_PERKS) a.r[pk.id] = pk.max;
			Save.flush();
			hud.refresh();
			if (ascWin) ascWin.refresh();
			msg("Every Ascension perk is at its top rank.", 0xffd75e);
		}

		public function adminMaxStats():void {
			for each (var s:String in Data.STATS) player.stats[s] = player.cls.max[s];
			player.hp = player.maxHp; player.mp = player.maxMp; player.pt = player.maxPt;
			questEvent("maxed");
			msg("All 11 stats maxed.", Ui.GOLD);
		}

		/** Spawns a monster or boss a few tiles in front of you, toward the mouse. */
		public function adminSpawn(id:String, boss:Boolean):void {
			var aim:Number = Math.atan2(screenToWorldY(input.my, input.mx) - player.y, screenToWorldX(input.mx, input.my) - player.x);
			// toward the mouse first, then further out and in other directions (safe zones block monsters)
			for (var tries:int = 0; tries < 120; tries++) {
				var a:Number = aim + (tries < 10 ? 0 : (Math.random() - 0.5) * Math.PI * 2);
				var d:Number = (boss ? 6 : 4) + (tries < 10 ? tries * 0.6 : Math.random() * 10);
				var x:Number = player.x + Math.cos(a) * d + (boss ? 0 : (Math.random() - 0.5) * 2);
				var y:Number = player.y + Math.sin(a) * d + (boss ? 0 : (Math.random() - 0.5) * 2);
				if (!world.canStand(x, y, 0.4, true)) continue;
				// online the server runs the monsters (and rolls their loot): it spawns it for everyone
				if (serverLoot) { net.serverCommand("/aspawn " + id + " " + (Math.round(x * 100) / 100) + " " + (Math.round(y * 100) / 100)); return; }
				var e:Enemy = new Enemy(id, x, y, Math.max(0, Math.min(World.GOD_ZONE, world.zoneAt(x, y))));
				if (boss) {
					e.homeX = x; e.homeY = y;
					if (!world.boss) { world.boss = e; player.bossDmg = 0; }
				}
				enemies.push(e);
				burst(x, y, e.def.col, 12);
				return;
			}
			msg("No room to spawn there (safe zones and walls block monsters).", 0xff8080);
		}

		public function adminKillAll():void {
			if (serverLoot) { net.serverCommand("/akill"); return; }
			for each (var e:Enemy in enemies.concat()) if (!e.dead) killEnemy(e);
		}

		public function adminFinishEvents():void {
			if (world.kind != "realm") { msg("Only works inside a realm.", 0xff8080); return; }
			world.eventsDone = Data.EVENTS_PER_REALM;
			world.closeT = 6;
			showBanner("The realm is closing!", 0xff5050, 3);
		}

		public function adminSpawnEvent():void {
			if (world.kind != "realm") { msg("Only works inside a realm.", 0xff8080); return; }
			if (world.boss) { msg("A boss is already alive here.", 0xff8080); return; }
			if (serverLoot) { net.serverCommand("/aevent"); return; }
			spawnEvent();
		}

		public function adminRevealMap():void {
			world.reveal(world.N / 2, world.N / 2, world.N);
		}

		public function adminDungeonPortal(i:int):void {
			addPortal(world, player.x + 1.5, player.y, "dungeon", i, Data.DUNGEONS[i].color, PORTAL_TIME);
			msg("Opened a portal to " + Data.theName(Data.DUNGEONS[i].name) + ".", Data.DUNGEONS[i].color);
		}

		public function adminRealmPortal():void {
			var i:int = int(Math.random() * 3);
			addPortal(world, player.x + 1.5, player.y, "realm", i, PORTAL_COLORS[i], PORTAL_TIME);
		}

		public function adminEnterDungeon(i:int):void {
			travel(function():void { enterDungeon(i); });
		}

		/** Admin: one key for every raid (into free inventory slots). */
		public function adminGiveKeys():void {
			for (var i:int = 0; i < Bosses.RAIDS.length; i++) {
				var slot:int = player.freeSlot();
				if (slot < 0) { msg("Inventory full.", 0xff8080); break; }
				player.inv[slot] = Data.makeKey(i);
			}
			hud.refresh();
			saveCharacter();
		}

		public function adminEnterRaid(i:int, heroic:Boolean = false):void {
			travel(function():void { enterRaid(i, 1 + uint(Math.random() * 0x7ffffffe), heroic); });
		}

		public function adminEnterArena():void {
			toggleAdmin();
			travel(enterArena);
		}

		/** Puts an item in the first free inventory slot, or in a bag at your feet. */
		public function giveItem(item:Object):void {
			var slot:int = player.freeSlot();
			if (slot >= 0) player.inv[slot] = item;
			else dropAtPlayer(item);
			msg("Received " + item.name + ".", item.rarity ? Data.RARITY_COLORS[item.rarity] : 0xcccccc);
		}

		/** Fades the view to black, runs fn (a world switch), then fades back in. */
		public function travel(fn:Function):void {
			if (travelFn != null || dyingT > 0 || deathInfo) return;
			travelFn = fn;
			fadeTarget = 1;
		}

		private function updateFade(dt:Number):void {
			if (fadeA < fadeTarget) fadeA = Math.min(fadeTarget, fadeA + dt * 4.5);
			else if (fadeA > fadeTarget) fadeA = Math.max(fadeTarget, fadeA - dt * 2.5);
			if (fadeA >= 1 && travelFn != null) {
				var fn:Function = travelFn;
				travelFn = null;
				fn();
				fadeTarget = 0;
			}
			var deathFade:Number = dyingT > 0 ? Math.max(0, 1 - dyingT / (DYING_TIME * 0.5)) : 0;
			if (fadeShape) {
				fadeShape.alpha = Math.max(fadeA, deathFade);
				fadeShape.visible = fadeShape.alpha > 0.01;
			}
		}

		/** RotMG-style death: the world drains to grey and fades out before the death screen. */
		private function updateDying(dt:Number):void {
			time += dt;
			dyingT -= dt;
			var i:int;
			for (i = enemies.length - 1; i >= 0; i--) if (!enemies[i].dead) enemies[i].update(dt, this);
			updateShots(dt);
			updateParticles(dt);
			updateFloaters(dt);
			var k:Number = Math.min(1, (1 - dyingT / DYING_TIME) * 1.8);
			var s:Number = 1 - k;
			var r:Number = 0.299 * (1 - s), gg:Number = 0.587 * (1 - s), b:Number = 0.114 * (1 - s);
			canvasBmp.filters = [new ColorMatrixFilter([
				r + s, gg, b, 0, 0,
				r, gg + s, b, 0, 0,
				r, gg, b + s, 0, 0,
				0, 0, 0, 1, 0])];
			if (dyingT <= 0) canvasBmp.filters = [];
		}

		private function dustColor():uint {
			var t:int = world.tileAt(player.x, player.y);
			return t == World.SAND ? 0xe8d8a0 : t == World.GRASS || t == World.DARK || t == World.HIGH ? 0x9ab070 : 0xb0b0b8;
		}

		/** Red pulse around the screen edges when your health is low. */
		private var lowHp:Bitmap;
		private function makeLowHp():Bitmap {
			var sh:Shape = new Shape();
			var m:Matrix = new Matrix();
			m.createGradientBox(VIEW_W * 1.2, VIEW_H * 1.4, 0, -VIEW_W * 0.1, -VIEW_H * 0.2);
			sh.graphics.beginGradientFill("radial", [0xff0000, 0xb00000], [0, 0.6], [140, 255], m);
			sh.graphics.drawRect(0, 0, VIEW_W, VIEW_H);
			sh.graphics.endFill();
			var bd:BitmapData = new BitmapData(VIEW_W, VIEW_H, true, 0);
			bd.draw(sh);
			var b:Bitmap = new Bitmap(bd);
			b.alpha = 0;
			b.visible = false;
			return b;
		}

		private function updateLowHp():void {
			var f:Number = player.hp / player.maxHp;
			var want:Number = f < 0.35 && player.hp > 0 && dyingT <= 0 ? (0.35 - f) / 0.35 : 0;
			if (want > 0) want = 0.35 + want * 0.45 + Math.sin(getTimer() / 1000 * (4 + want * 5)) * 0.15;
			lowHp.alpha += (want - lowHp.alpha) * 0.2;
			lowHp.visible = lowHp.alpha > 0.02;
		}

		private function makeVignette():Bitmap {
			var sh:Shape = new Shape();
			var m:Matrix = new Matrix();
			m.createGradientBox(VIEW_W * 1.25, VIEW_H * 1.45, 0, -VIEW_W * 0.125, -VIEW_H * 0.225);
			sh.graphics.beginGradientFill("radial", [0x000000, 0x000000], [0, 0.42], [150, 255], m);
			sh.graphics.drawRect(0, 0, VIEW_W, VIEW_H);
			sh.graphics.endFill();
			var bd:BitmapData = new BitmapData(VIEW_W, VIEW_H, true, 0);
			bd.draw(sh);
			return new Bitmap(bd);
		}

		/** A ring of sparks expanding outwards (level ups, big moments). */
		public function ring(x:Number, y:Number, color:uint, n:int = 28):void {
			if (!opt("parts")) return;
			var bd:BitmapData = Sprites.spark(color);
			for (var i:int = 0; i < n; i++) {
				var a:Number = i * Math.PI * 2 / n;
				parts.push(new Particle(x, y, Math.cos(a) * 9, Math.sin(a) * 9, 0.6, bd));
			}
		}

		/** dungeon: rooms of monsters with a boss at the end. */
		private static function soloKey():String {
			return "solo:" + int(Math.random() * 1e9);
		}

		/** seed 0 = a new dungeon; party members can follow you in with /join (same seed, same layout). */
		private function enterDungeon(idx:int, seed:uint = 0):void {
			var th:Object = Data.DUNGEONS[idx];
			if (!seed) seed = 1 + uint(Math.random() * 0x7ffffffe);
			dropWorldLabels(dungeonWorld);
			dungeonWorld = new World("dungeon", th.name, th, seed);
			dungeonWorld.key = "dg:" + idx + ":" + seed;
			Sfx.play("portal");
			switchWorld(dungeonWorld, dungeonWorld.spawnX, dungeonWorld.spawnY);
			var dw:World = dungeonWorld;
			whenHost(function():void { populateDungeon(dw, th); });
			player.bossDmg = 0;
			showBanner(th.name, th.color, 3);
			if (th.lair) msg("You enter " + th.name + ". " + th.lair.intro, th.color);
			else if (th.trio) msg("You enter the " + th.name + ". Three kings rest in the last hall. Each one that falls makes the others stronger.", th.color);
			else if (th.toElder) msg("You storm " + th.name + ". Slay Azrakor's two lieutenants to open the way to his chamber.", th.color);
			else if (th.guardians) msg("You enter the " + th.name + ". Its master is sealed until both guardians fall.", th.color);
			else msg("You enter the " + th.name + ". Its master waits in the last chamber.", th.color);
		}

		private function populateDungeon(dungeonWorld:World, th:Object):void {
			if (world != dungeonWorld) return;
			var rooms:Array = dungeonWorld.rooms;
			for (var r:int = 1; r < rooms.length - 1; r++) {
				var rm:Object = rooms[r];
				var n:int = 3 + int(Math.random() * 3);
				for (var k:int = 0; k < n; k++) {
					var mx:Number = rm.x + (Math.random() - 0.5) * (rm.w - 3);
					var my:Number = rm.y + (Math.random() - 0.5) * (rm.h - 3);
					spawnEnemy(th.mobs[int(Math.random() * th.mobs.length)], mx, my, th.tier);
				}
			}
			// crates in some rooms (a few of them bite)
			for (r = 1; r < rooms.length - 1; r++) {
				if (Math.random() > 0.45) continue;
				var crm:Object = rooms[r];
				for (k = 1 + int(Math.random() * 2); k > 0; k--) spawnEnemy("crate", crm.x + (Math.random() - 0.5) * (crm.w - 3), crm.y + (Math.random() - 0.5) * (crm.h - 3), th.tier);
			}
			var tr:Object = dungeonWorld.treasure;
			if (tr) {
				spawnEnemy("treasure", tr.x + 0.5, tr.y + 0.5, th.tier);
				for (k = 0; k < 3; k++) spawnEnemy(th.mobs[int(Math.random() * th.mobs.length)], tr.x + 0.5 + (k - 1) * 2, tr.y + 2, th.tier);
			}
			var last:Object = rooms[rooms.length - 1];
			var e:Enemy;
			var gi:int;
			// guardians wait in the middle rooms
			if (th.guardians) {
				for (gi = 0; gi < th.guardians.length; gi++) {
					var gr:Object = rooms[Math.max(1, Math.round((gi + 1) * (rooms.length - 1) / (th.guardians.length + 1)))];
					e = new Enemy(th.guardians[gi], gr.x + 0.5, gr.y + 0.5, th.tier);
					dungeonWorld.enemies.push(e);
				}
			}
			// three kings share the last hall
			if (th.trio) {
				for (gi = 0; gi < th.trio.length; gi++) {
					e = new Enemy(th.trio[gi], last.x + 0.5 + (gi - 1) * 5, last.y + 0.5 + (gi == 1 ? -2 : 1), th.tier);
					dungeonWorld.enemies.push(e);
					if (gi == 0) dungeonWorld.boss = e;
				}
			}
			// (a dungeon with lair rules places its master itself)
			if (th.boss && !(th.lair && th.lair.boss)) {
				dungeonWorld.boss = new Enemy(th.boss, last.x + 0.5, last.y + 0.5, th.tier);
				if (dungeonWorld.boss.def.sealed) dungeonWorld.boss.invuln = true;
				dungeonWorld.enemies.push(dungeonWorld.boss);
			}
			// a realm boss's lair: its objectives and its master (Lairs.as)
			if (th.lair) Lairs.populate(dungeonWorld, th, lairApi());
			// elite monsters in the hard dungeons
			if (th.hard) {
				for each (e in dungeonWorld.enemies) {
					if (e.def.treasure) continue;
					e.maxHp *= th.hard;
					e.hp = e.maxHp;
					e.dmgMult = 1 + (th.hard - 1) * 0.6;
				}
			}
			if (th.hard) msg("Elite monsters: everything here is tougher than usual.", 0xff8080);
			saveCharacter();
		}

		/** Persist the current character (RotMG keeps characters until they die). */
		public function saveCharacter():void {
			// (on an Abyss run the hero is borrowed: only the hero as it went in is ever saved)
			if (runSnap) { Save.storeChar(runSnap); return; }
			if (deathInfo || player.hp <= 0) return;
			Save.storeChar(player.serialize());
		}

		// ------------------------------------------------------------ Abyss runs
		/** On an Abyss run: the hero as it went in (its gear, bag, XP...), put back when the run ends. */
		private var runSnap:Object = null;
		private var runPts:int = 0, runWave:int = 0;
		public function get inRun():Boolean { return runSnap != null; }

		/** A run begins: a fresh level 1 hero of the class (base stats, no skills) in T1 gear, with an empty bag and three of each potion. */
		private function startRun():void {
			if (runSnap) return;
			runSnap = player.serialize();
			var rc:Object = Save.clone(runSnap);
			var kit:Object = Data.runKit(player.cls);
			for (var k:String in kit) rc[k] = kit[k];
			rc.inv = [];
			while (rc.inv.length < (rc.backpack ? 16 : 8)) rc.inv.push(null);
			player.restore(rc);
			runPts = 0; runWave = 0;
			hud.refresh();
		}

		/** The run is over (left, or fell): the hero comes back exactly as it went in. */
		private function endRun(fell:Boolean):void {
			if (!runSnap) return;
			var snap:Object = runSnap;
			runSnap = null;
			player.restore(snap);
			Save.storeChar(snap);
			hud.refresh();
			showBanner(fell ? "Your run is over" : "Run ended", 0xd080ff, 3);
			msg((fell ? "You fell" : "You left") + (runWave > 0 ? " after clearing wave " + runWave : " before clearing a wave") + ". " +
				(runPts > 0 ? "You earned <b>" + runPts + "</b> Abyss Points (" + Ui.commas(abyssPts) + " in all). " : "") +
				"Your hero is back as it went in: the run's loot stays in the Abyss.", 0xd080ff);
		}

		/** The account's Abyss Points (the server's count). */
		public function get abyssPts():int { return int(Save.data.abyssPts || 0); }

		/** The server paid out Abyss Points for a cleared wave. */
		public function abyssPoints(m:Object):void {
			Save.data.abyssPts = int(m.n);
			runPts = int(m.run);
			if (int(m.add) > 0) floatText(player.x, player.y - 1.6, "+" + int(m.add) + " Abyss Points", 0xd080ff);
		}

		/** Saves and, online, sends it to the server at once (not on the usual short delay). */
		public function saveNow():void {
			saveCharacter();
			if (net.online) Online.sendSave();
		}

		/** Walk through a nexus portal into its realm. */
		/** The server's realm list changed (new realm, one closed, populations). */
		public function realmsUpdated(list:Array):void {
			for (var i:int = 0; i < 6; i++) {
				var r:Object = list[i];
				if (!r) { realmNames[i] = null; continue; }
				if (realmNames[i] != r.name || realmSeeds[i] != uint(r.seed)) {
					// a different realm in this slot: build it fresh next time
					realmNames[i] = r.name;
					realmSeeds[i] = uint(r.seed);
					realms[i] = null;
				}
				realmCounts[i] = r.count || 0;
				realmCap = r.cap || 85;
			}
		}

		/** The server refused our save: carry on from its copy. */
		public function saveRejected(reason:String):void {
			// (a Hardcore item equipped too early only goes back to the inventory: nothing else is undone)
			// (the server changed the hero itself: VIP /l20, Ascension)
			if (reason.indexOf("OK: ") == 0 || reason.indexOf("VIP: ") == 0) msg(reason.replace(/^OK: /, ""), 0xffd75e);
			else if (reason.indexOf("went back to your inventory") >= 0 || reason.indexOf("put back what its records") >= 0) msg(reason, 0xff8a7a);
			else msg("The server refused your save (" + reason + "). Your character was restored from the server's copy.", 0xff8080);
			// everything goes back to the server's copy together, so nothing can exist twice
			if (vaultWorld) fillVault();
			// (on a run, the server's copy is the hero that went in: the run's own hero carries on)
			for each (var c:Object in Save.chars) if (c && c.id == player.id) { if (runSnap) { runSnap = Save.clone(c); return; } player.restore(c); hud.refresh(); if (ascWin) ascWin.refresh(); return; }
			msg("This character isn't on the server. Save & Quit and pick a character.", 0xff8080);
		}

		/** Playing online but the connection is down for a moment (reconnecting). */
		private function get reconnecting():Boolean { return net is ServerNet && !net.online; }

		public function enterPortal(i:int):void {
			// never make a private offline realm while the connection is coming back
			if (reconnecting) { msg("Reconnecting to the server... try the portal again in a moment.", 0xff8080); return; }
			if (net.online && realmCounts[i] >= realmCap && world != realms[i]) {
				msg(realmNames[i] + " is full (" + realmCap + " players). Try another realm.", 0xff8080);
				return;
			}
			var r:World = realms[i];
			if (!r || r.closed) {
				if (r && r.closed && !net.online) {
					var pool:Array = Data.REALM_NAMES.filter(function(n:String, ...a):Boolean { return realmNames.indexOf(n) < 0; });
					realmNames[i] = pool[int(Math.random() * pool.length)];
				}
				var seed:uint = net.online ? realmSeeds[i] : 0;
				r = realms[i] = new World("realm", realmNames[i], null, seed);
				r.key = net.online ? "realm:" + realmNames[i] + ":" + seed : soloKey();
			}
			switchWorld(r, r.spawnX, r.spawnY);
			Sfx.play("portal");
			showBanner(r.name + " Realm", PORTAL_COLORS[i], 3);
			msg("You have entered the " + r.name + " realm.", Ui.GOLD);
			tip("realm", "Hold the left mouse button to shoot and dodge the bullets. Better loot lies inland; /glands jumps to the Godlands.");
			guideEvent("realm");
			taunt(r.boss ? r.boss.def.name + " awaits you, fool!" : "Another fool enters my " + r.name + " realm...");
		}

		/** A dungeon (or Abyss) world being replaced: its portal names go for good (unless we're standing in it). */
		private function dropWorldLabels(w:World):void {
			if (!w || w == world) return;
			for each (var p:Object in w.portals) if (p.label && p.label.parent) p.label.parent.removeChild(p.label);
			w.portals.length = 0;
		}

		private function switchWorld(w:World, x:Number, y:Number):void {
			if (world && world != w) {
				world.releaseGround();
				// the world we leave hides its portal names; one that's gone for good
				// (the last dungeon, replaced before we got here) takes them away
				var gone:Boolean = (world.kind == "dungeon" || world.kind == "abyss") && world != dungeonWorld;
				for each (var op:Object in world.portals) {
					op.label.visible = false;
					if (gone && op.label.parent) op.label.parent.removeChild(op.label);
				}
				if (gone) world.portals.length = 0;
			}
			world = w;
			// (out of the Abyss, its run and boons are over, whatever the server managed to say)
			if (!w.key || w.key.indexOf("deep:") != 0) { endRun(false); abyssRunInfo = null; Player.deepBoons = null; }
			player.x = x;
			player.y = y;
			player.invulnT = 1.5;
			petX = x - 1; petY = y + 0.5;
			shots.length = 0;
			parts.length = 0;
			for each (var f:Floater in floaters) f.tf.visible = false;
			nearBag = null;
			nearPortal = null;
			lastZone = -2;
			lastSite = null;
			camX = x;
			camY = y;
			world.reveal(x, y, 14);
			var nx:Boolean = inNexus;
			for each (var ow:World in [nexusWorld, realms[0], realms[1], realms[2], arenaWorld, dungeonWorld, vaultWorld, guildWorld]) {
				if (ow) for each (var p:Object in ow.portals) p.label.visible = ow == world;
			}
			for each (var st:Object in stations) st.label.visible = (!st.only || player.mode == st.only) && (st.w == "vault" ? w == vaultWorld : st.w == "ghall" ? guildWorld != null && w == guildWorld : nx);
			if (decor) decor.setVisible(nx);
			if (arenas) arenas.clear();
			refreshTracker();
			traps.length = 0;
			corpses.length = 0;
			if (abil) abil.clear();
			closeStation();
			closePlayerMenu();
			closeInspect();
			closeRequest(true);
			questTarget = null;
			questT = 0;
			if (net) net.enterWorld(w);
		}

		private function onAdded(e:Event):void {
			removeEventListener(Event.ADDED_TO_STAGE, onAdded);
			input = new Input(stage);
			fadeShape = new Shape();
			fadeShape.graphics.beginFill(0x000000);
			fadeShape.graphics.drawRect(0, 0, Ui.W, Ui.H);
			fadeShape.graphics.endFill();
			fadeShape.alpha = 1;
			addChild(fadeShape);
			lastT = getTimer();
			addEventListener(Event.ENTER_FRAME, tick);
			if (sandbox) { startSandbox(); return; }
			showBanner("Nexus", 0xffffff, 2.5);
			showNewsOnce();
			msg((player.kills > 0 ? "Welcome back, " : "Welcome to the Nexus, ") + player.name + "!", Ui.GOLD);
			if (player.treeRefund > 0) {
				msg("The skill tree has grown into five branches! Your " + player.treeRefund + " spent point" + (player.treeRefund == 1 ? " was" : "s were") + " given back: press " + Keys.name(Keys.k("skills")) + " to spend them.", 0x80e0ff);
				player.treeRefund = 0;
			}
			saveCharacter();
			msg("Walk into a portal to the north and press Enter to travel to a realm.", 0xcccccc);
			msg("The fountain heals you. The gold portal (west) leads to your vault; the Starforge and Raid Table are east; the Marketplace is by the entrance.", 0xcccccc);
			msg("In a realm: WASD move, mouse shoots, SPACE ability, F/G potions, R returns to the Nexus.", 0xcccccc);
			msg("Click another player to inspect them or trade.", 0xcccccc);
			tip("nexus", "Press Enter to chat, or / to type a command straight away; /help lists them (try /glands in a realm).");
			if (net.online) {
				var self:Game = this;
				Online.onSaveRejected = function(reason:String):void { self.saveRejected(reason); };
				if (Online.welcome.motd) msg("[" + Online.serverName + "] " + Online.welcome.motd, Ui.GOLD);
			}
		}

		public function destroy():void {
			removeEventListener(Event.ENTER_FRAME, tick);
			if (Cursor.modeFn == cursorMode) Cursor.modeFn = null;
			if (input) input.dispose();
		}

		// ------------------------------------------------------------------ loop
		private var maxDt:Number = -1;
		private function tick(e:Event):void {
			var now:int = getTimer();
			var dt:Number = (now - lastT) / 1000;
			lastT = now;
			if (dt > 0) fpsAvg = fpsAvg * 0.95 + Math.min(300, 1 / dt) * 0.05;
			// (a frame never steps more than 0.05s; a slow test player taking screenshots can raise it with the
			// maxdt flashvar, so the world keeps to real time with the server and bullets don't pile up)
			if (maxDt < 0) maxDt = stage && stage.loaderInfo && Number(stage.loaderInfo.parameters.maxdt) > 0 ? Math.min(0.5, Number(stage.loaderInfo.parameters.maxdt)) : 0.05;
			if (dt > maxDt) dt = maxDt;
			frameDt = dt;

			if (input.pressed(Keys.k("mute"))) {
				Sfx.muted = !Sfx.muted;
				msg("Sound " + (Sfx.muted ? "muted" : "on") + " (" + Keys.name(Keys.k("mute")) + ")", 0xaaaaaa);
			}
			if (keyNotes) { for each (var kn:String in keyNotes) msg(kn, 0xffd75e); keyNotes = null; }
			if (input.pressed(192) || input.pressed(223)) toggleAdmin();
			if (input.pressed(Keyboard.ESCAPE) && (tradeWin || inspectWin || flagsWin || marketWin || oracleWin || ascWin || abyssWin || petWin || bugsWin || playerMenu || social || wiki || skillWin)) {
				if (playerMenu) closePlayerMenu();
				else if (skillWin) toggleSkills();
				else if (wiki) toggleWiki();
				else if (social) toggleSocial();
				else if (inspectWin) closeInspect();
				else if (flagsWin) closeFlags();
				else if (marketWin) closeMarket();
				else if (oracleWin) closeOracle();
				else if (ascWin) toggleAscend();
				else if (abyssWin) toggleAbyss();
				else if (petWin) togglePet();
				else if (bugsWin) closeBugs();
				else closeTrade();
				input.endFrame();
			}
			if (tradeWin) tradeWin.update();
			if (!(chatInput && chatInput.visible)) updateZoom();
			else if (input.wheel != 0) scrollChat(int(input.wheel) * 3);
			if (admin && admin.visible && input.pressed(Keyboard.ESCAPE)) toggleAdmin();
			else if (input.pressed(Keyboard.ESCAPE) || input.pressed(Keys.k("menu"))) {
				if (paused && menuPage != "main") { menuPage = "main"; refreshPauseMenu(); }
				else setPaused(!paused);
			}
			if (dyingT > 0) updateDying(dt);
			else update(dt);
			updateFade(dt);
			updateChat();
			updateLowHp();
			render();
			hud.refresh();
			updateOverlays();
			updateRestart();
			input.endFrame();

			if (deathInfo && dyingT <= 0) {
				var info:Object = deathInfo;
				deathInfo = null;
				onDeath(info);
			} else if (quitRequested && onQuit != null) {
				quitRequested = false;
				onQuit();
			}
		}

		/** The server put us back where it last had us (a move it couldn't allow). */
		public function serverPosition(x:Number, y:Number):void {
			if (!player || isNaN(x) || isNaN(y)) return;
			player.x = x; player.y = y;
		}

		/** The connection dropped (usually a server restart): everyone leaves to the title screen and rejoins from there. */
		public function serverGone():void {
			if (quitRequested) return;
			saveCharacter();
			quitRequested = true;
		}

		/** The server is gone for good: back to the title screen (your last save is on the server). */
		public function lostConnection(err:String):void {
			msg("Lost connection to the server (" + err + "). Returning to the title screen...", 0xff8080);
			saveCharacter();
			quitRequested = true;
		}

		private function update(dt:Number):void {
			time += dt;
			Data.viewerLevel = player.level;
			Data.viewerClass = player.cls.id;
			var i:int;
			player.update(dt, this);
			net.update(dt);
			updatePlayerClicks(dt);
			if (tpT > 0) tpT -= dt;
			if (input.pressed(Keys.k("social"))) toggleSocial();
			if (input.pressed(Keys.k("wiki"))) toggleWiki();
			if (input.pressed(Keys.k("skills"))) toggleSkills();
			if (input.pressed(Keys.k("oracle"))) toggleOracle();
			if (input.pressed(Keys.k("pet"))) togglePet();
			for (i = enemies.length - 1; i >= 0; i--) {
				if (!enemies[i].dead) enemies[i].update(dt, this);
			}
			updateShots(dt);
			for (i = enemies.length - 1; i >= 0; i--) {
				if (enemies[i].dead) removeEnemyAt(i);
			}
			updateBags(dt);
			updateParticles(dt);
			updateFloaters(dt);
			if (world.kind == "realm" && sync.isHost) {
				updateSpawns(dt);
				updateEvents(dt);
			}
			if (world.raid && sync.isHost) updateRaid(dt);
			if (world.lair && sync.isHost) Lairs.update(world, dt, lairApi());
			updateLightning(dt);
			updateStarSky(dt);
			updateAtmosphere(dt);
			updateAmbient(dt);
			updateStreak(dt);
			if (world.kind == "realm" && sync.isHost) updateGoblin(dt);
			if (sync.isHost) updateElites(dt);
			if (sync.isHost) scaleBosses(dt);
			sync.update(dt);
			netT -= dt;
			if (netT <= 0) {
				netT = 0.5;
				var sn:ServerNet = net as ServerNet;
				netTf.htmlText = !sn ? "" : !net.online ? "<font color='#ff8080'>Offline - reconnecting...</font>"
					: "Online  " + (net.players.length + 1) + " here" + (sn.latency >= 0 ? "  " + sn.latency + " ms" : "") + (sync.isHost && world.key != "nexus" ? "  (host)" : "");
			}
			updateNexus(dt);
			updateTraps(dt);
			updateDecoy(dt);
			updateAfflictions(dt);
			abil.update(dt);
			introBosses();
			updatePet(dt);
			if (inNexus && decor) decor.update(dt);
			if (arenas) arenas.update(dt);
			updateBossHelpers(dt);

			revealT -= dt;
			if (revealT <= 0) {
				revealT = 0.25;
				world.reveal(player.x, player.y, 14);
			}

			if (world.kind == "realm") tauntT -= dt;
			if (tauntT <= 0) {
				tauntT = 50 + Math.random() * 40;
				taunt(TAUNTS[int(Math.random() * TAUNTS.length)]);
			}
			if (announceBox) {
				announceT -= dt;
				announceBox.alpha = Math.min(1, announceT);
				if (announceT <= 0) { if (announceBox.parent) removeChild(announceBox); announceBox = null; }
			}
			if (bannerT > 0) {
				bannerT -= dt;
				bannerAge += dt;
				// (with more waiting, each gets a moment and then makes way)
				if (bannerQueue.length && bannerAge > BANNER_MIN && bannerT > 0.35) bannerT = 0.35;
				if (bannerT <= 0) {
					banner.hide();
					if (bannerQueue.length && !revealing) { var nb:Array = bannerQueue.shift(); showBanner(nb[0], nb[1], nb[2]); }
				}
			}
			banner.tick(dt);

			var here:Object = world.kind == "realm" ? world.siteAt(player.x, player.y, 3) : null;
			if (here != lastSite) {
				lastSite = here;
				if (here) {
					showBanner(here.name, here.color, 2.5);
					if (!here.found && !here.cleared) msg("You found the " + here.name + ". Defeat its leader for a bonus loot bag!", here.color);
					here.found = true;
				}
			}
			var z:int = world.zoneAt(player.x, player.y);
			if (z != lastZone && z >= 0) {
				if (lastZone != -2) showBanner(Data.ZONE_NAMES[z], [0xffe8a0, 0x9cff7a, 0x5ad05a, 0xd8d070, 0xd090ff, 0xffffff, 0xff5050, 0xffffff, 0xffffff, 0xffffff][z], 2.5);
				lastZone = z;
			}

			// the camera glides after the player instead of snapping
			updateCameraRotation(dt);
			var ck:Number = Math.min(1, dt * 12);
			camX += (player.x - camX) * ck;
			camY += (player.y - camY) * ck;

			// little dust puffs while walking
			if (player.moving && opt("parts")) {
				dustT -= dt;
				if (dustT <= 0) {
					dustT = 0.18;
					parts.push(new Particle(player.x + (Math.random() - 0.5) * 0.4, player.y + 0.35, (Math.random() - 0.5) * 0.6, -0.4, 0.3, Sprites.glow(dustColor())));
				}
			}

			if (godMode) player.hp = Math.max(player.hp, player.maxHp);
			if (player.hp <= 0 && !deathInfo) die();
		}

		private function updateNexus(dt:Number):void {
			if (opt("parts")) {
				for each (var sp:Object in world.portals) {
					if (Math.random() < dt * 7) {
						parts.push(new Particle(sp.x + (Math.random() - 0.5) * 0.9, sp.y + 0.2 - Math.random() * 0.6,
							(Math.random() - 0.5) * 0.4, -1.5 - Math.random() * 1.5, 0.7, Sprites.glow(sp.color)));
					}
				}
			}
			// timed portals (dungeon entrances) vanish
			for (var pi:int = world.portals.length - 1; pi >= 0; pi--) {
				var tp:Object = world.portals[pi];
				if (tp.until > 0) {
					tp.life = (tp.until - getTimer()) / 1000;
					if (tp.life <= 0) {
						if (tp.label.parent) tp.label.parent.removeChild(tp.label);
						world.portals.splice(pi, 1);
					}
				}
			}
			saveT -= dt;
			if (saveT <= 0) { saveT = 20; saveCharacter(); }
			// portals (nexus realm portals, or the exit portal in the Dark Elder's chamber)
			nearPortal = null;
			for each (var p:Object in world.portals) {
				if (p.kind == "realm" && !realmNames[p.idx]) continue;
				var dx:Number = p.x - player.x, dy:Number = p.y - player.y;
				if (dx * dx + dy * dy < 1.3 * 1.3) nearPortal = p;
			}
			if (input.pressed(Keyboard.ENTER)) {
				if (nearPortal) { usePortal(nearPortal); return; }
				openChat();
			}
			// "/" starts a command: chat opens with the "/" already typed (unless "/" is bound to something in Controls)
			if (input.pressed(SLASH) && !Keys.actionFor(SLASH)) openChat("/");
			if (input.pressed(Keys.k("interact")) && nearPortal) { usePortal(nearPortal); return; }
			if (input.pressed(Keys.k("realm"))) { runCommand("/realm"); return; }
			if (input.pressed(Keys.k("glands"))) runCommand("/glands");

			if (inNexus) {
				// healing fountain
				if (world.tileAt(player.x, player.y) == World.FOUNTAIN) {
					player.hp = Math.min(player.maxHp, player.hp + player.maxHp * 0.6 * dt);
					player.mp = Math.min(player.maxMp, player.mp + player.maxMp * 0.6 * dt);
					player.pt = player.maxPt;
				}
			}
			if (inNexus || world == vaultWorld || (guildWorld && world == guildWorld)) {
				var here:String = inNexus ? "nexus" : world == vaultWorld ? "vault" : "ghall";
				var was:Object = nearStation;
				nearStation = null;
				for each (var st:Object in stations) {
					if (st.w != here || st.kind == "deco" || (st.only && player.mode != st.only)) continue;
					var sx:Number = st.x - player.x, sy:Number = st.y - player.y;
					if (sx * sx + sy * sy < 1.7 * 1.7) nearStation = st;
				}
				if (nearStation != was) {
					if (nearStation) openStationPanel(nearStation);
					else closeStation();
				}
				if (marketWin && !nearMarket) closeMarket();
			} else if (world.closeT > 0) {
				var before:int = Math.ceil(world.closeT);
				world.closeT -= dt;
				var after:int = Math.ceil(world.closeT);
				if (after != before && (after == 10 || after <= 5) && after > 0) msg("Realm closing in " + after + "...", 0xff8080);
				if (world.closeT <= 0) {
					world.closed = true;
					if (net.online) net.realmClosed(world.key);
					msg("The " + world.name + " realm has closed.", 0xff8080);
					// (who goes in with you: everyone in the realm, as it closes)
					finaleCompany = net.online ? net.players.length : net.party.length;
					travel(enterCitadel);
				}
			}
		}

		// ------------------------------------------------------------ realm events
		private function updateEvents(dt:Number):void {
			if (world.closeT > 0 || world.closed || world.eventsDone >= Data.EVENTS_PER_REALM) return;
			var live:Array = liveEvents();
			if (live.length >= Data.MAX_EVENTS || world.eventsDone + live.length >= Data.EVENTS_PER_REALM) return;
			if (world.boss && !world.boss.eventBoss) return;
			// a restart is close: no new event bosses nobody could finish
			if (Online.restartAt && Online.restartAt - getTimer() < 120000) return;
			world.eventT -= dt;
			if (world.eventT <= 0) spawnEvent();
		}

		private static function liveHas(live:Array, id:String):Boolean {
			for each (var e:Enemy in live) if (e.defId == id) return true;
			return false;
		}

		/** realm event: the overlord announces a boss somewhere inland. */
		private function spawnEvent():void {
			// a random event, avoiding the last few seen in this realm
			if (!world.recentEvents) world.recentEvents = [];
			var id:String, live:Array = liveEvents(), lb:Enemy;
			do id = Data.EVENTS[int(Math.random() * Data.EVENTS.length)]; while (world.recentEvents.indexOf(id) >= 0 || liveHas(live, id));
			for (var tries:int = 0; tries < 500; tries++) {
				// the boss stands in the middle of a tile, at the centre of its set piece
				var x:Number = int(world.N / 2 + (Math.random() - 0.5) * world.N * 0.6) + 0.5;
				var y:Number = int(world.N / 2 + (Math.random() - 0.5) * world.N * 0.6) + 0.5;
				var z:int = world.zoneAt(x, y);
				// (well apart from the others, so each is its own fight)
				var near:Boolean = false;
				for each (lb in live) if ((lb.x - x) * (lb.x - x) + (lb.y - y) * (lb.y - y) < Data.EVENT_GAP * Data.EVENT_GAP) near = true;
				if (near) continue;
				if (z >= World.MID_ZONE && z <= World.GOD_ZONE && world.canStand(x, y, 0.6, true) && SetPieces.fits(id, world, int(x), int(y))) {
					world.nextEvent++;
					world.recentEvents.push(id);
					if (world.recentEvents.length > 4) world.recentEvents.shift();
					var eb:Enemy = new Enemy(id, x, y, z);
					eb.eventBoss = true;
					if (!world.boss || world.boss.dead) world.boss = eb;
					enemies.push(eb);
					// its arena: wards, menders or hazards around it
					eb.props = [];
					for each (var sp:Object in Bosses.setPieceSpots(id, x, y, world)) {
						var pr:Enemy = spawnEnemy(sp.what, sp.x, sp.y, z);
						if (pr) { pr.owner = eb; eb.props.push(pr); }
					}
					world.eventT = 25 + Math.random() * 20;
					player.bossDmg = 0;
					var nm:String = eb.def.name;
					showBanner(nm + " has appeared!", 0xff70ff, 3.5);
					if (eb.def.setpiece) msg(eb.def.setpiece.hint, 0xffb0ff);
					Sfx.play("boss");
					say(SOVEREIGN, "I summon " + nm + " to crush you, mortal!");
					msg("Event boss on the minimap (magenta marker). [" + world.eventsDone + "/" + Data.EVENTS_PER_REALM + "]", 0xff70ff);
					tip("event", "Event bosses drop their own UT and Legendary items, tier 6-7 gear and dungeon portals. Kill " + Data.EVENTS_PER_REALM + " to face the Dark Elder.");
					return;
				}
			}
			world.eventT = 5;
		}

		/** The realm has closed: the Dark Elder pulls you into his chamber. */
		private function enterArena():void {
			arenaWorld = new World("arena", "Dark Elder's Chamber");
			// everyone coming from the same Citadel (or the same closing realm) shares the chamber, and the
			// server runs it like every other fight online (so its kills, loot and XP are the server's)
			arenaWorld.key = net is ServerNet && world.kind == "dungeon" ? "arena:" + world.seed
				: net is ServerNet && world.kind == "realm" ? "arena:r" + world.key.split(":").pop() : soloKey();
			switchWorld(arenaWorld, arenaWorld.spawnX, arenaWorld.spawnY);
			player.invulnT = 3;
			var aw:World = arenaWorld;
			whenHost(function():void {
				if (world != aw) return;
				aw.boss = new Enemy("elder", 100.5, 91.5, World.ARENA_ZONE);
				aw.enemies.push(aw.boss);
			});
			player.bossDmg = 0;
			showBanner(Data.OVERLORD, 0xc060ff, 4);
			say(SOVEREIGN, "So, you slew my champions. Now kneel before the Dark Elder!");
		}

		private function updateShots(dt:Number):void {
			var p:Player = player;
			for (var i:int = shots.length - 1; i >= 0; i--) {
				var s:Projectile = shots[i];
				// held by a Time Stop: it neither moves, ages nor hits until time flows again
				if (s.frozenT > 0) { s.frozenT -= dt; continue; }
				// a seeking shot of yours picks the nearest enemy ahead of it
				if (!s.enemy && s.motion == "seek") seekFor(s);
				s.move(dt);
				s.life -= dt;
				// your own shots leave their weapon's trail
				if (!s.enemy && !s.bot && parts.length < 420 && opt("parts")) shotTrail(s);
				// the Phoenix Quill's arrows leave a short trail of fire
				if (!s.enemy && s.fireTrail > 0) {
					s.fireTrailT -= dt;
					if (s.fireTrailT <= 0) { s.fireTrailT = 0.12; abil.addZone(s.x, s.y, 0.7, 1.4, s.fireTrail, 0); }
				}
				var remove:Boolean = s.life <= 0;
				if (remove && s.split) splitShot(s);
				if (remove && s.boom) abil.explode(s);
				if (!remove && !s.passWalls && world.blocksShot(s.x, s.y)) {
					// into a wall: it stops there (a fireball bursts against it)
					remove = true;
					if (s.boom) abil.explode(s);
					else if (opt("parts") && parts.length < 400) sparks(s.x - s.vx * dt, s.y - s.vy * dt, s.enemy ? 0xc0b0a0 : s.trailCol, 2);
				}
				if (!remove) {
					if (s.enemy) {
						if (world.isSafe(s.x, s.y)) remove = true;
						else if (abil.fx.length && abil.blocked(s)) remove = true;
						else {
							var dx:Number = s.x - p.x, dy:Number = s.y - p.y, rr:Number = s.r + Player.R;
							if (dx * dx + dy * dy < rr * rr && p.invulnT <= 0) {
								p.takeHit(s.dmg, s.owner, this, s.effect, s.attack);
								remove = true;
							}
						}
					} else if (!s.ghost) {
						for (var j:int = 0; j < enemies.length; j++) {
							var e:Enemy = enemies[j];
							if (e.dead) continue;
							var ex:Number = s.x - e.x, ey:Number = s.y - e.y, er:Number = s.r + e.r;
							if (ex * ex + ey * ey < er * er) {
								if (s.pierce) {
									if (s.hits[e]) continue;
									s.hits[e] = true;
								}
								if (s.bot) botHit(e, s);
								else { damageEnemy(e, s); if (s.fxTier >= 0 && s.trail) impactFx(s); }
								if (!s.pierce) {
									remove = true;
									// (your shot's shards burst where it strikes)
									if (s.split) {
										if (!s.hits) s.hits = new Dictionary(true);
										s.hits[e] = true;
										splitShot(s);
										s.split = null;
									}
									break;
								}
							}
						}
					} else if (s.boom) {
						for each (var ge:Enemy in enemies) {
							var gx:Number = s.x - ge.x, gy:Number = s.y - ge.y;
							if (!ge.dead && gx * gx + gy * gy < (s.r + ge.r) * (s.r + ge.r)) { remove = true; break; }
						}
					}
					if (remove && s.boom) abil.explode(s);
				}
				if (remove) {
					shots[i] = shots[shots.length - 1];
					shots.length--;
				}
			}
		}

		/** A splitting shot bursts into a ring where it ends (a boss's, or your weapon's shards). */
		private function splitShot(s:Projectile):void {
			var sp:Object = s.split;
			var n:int = sp.n || 8;
			var fr:Vector.<BitmapData> = Sprites.projectile(sp.shape || "orb", sp.col || s.trailCol, s.enemy ? 3 : 2);
			for (var k:int = 0; k < n; k++) {
				var sh:Projectile = new Projectile(s.x, s.y, s.angle + k * Math.PI * 2 / n, sp.spd || 5, sp.life || 1, sp.dmg || int(s.dmg * 0.6), s.enemy, s.enemy ? 0.18 : 0.2, fr, false, s.owner, s.effect);
				// (your shards don't hit what the shot itself just hit)
				if (!s.enemy && s.hits) { sh.pierce = true; sh.hits = s.hits; }
				shots.push(sh);
			}
		}

		/** A weapon shot's trail, by its kind: embers falling away, smoke, sparkles, wisps, venom drips, frost. */
		private function shotTrail(s:Projectile):void {
			var c:uint = s.fxCol || s.trailCol;
			switch (s.trail) {
				case "ember":
					if (Math.random() < 0.8) parts.push(new Particle(s.x, s.y, (Math.random() - 0.5) * 2, 1 + Math.random() * 2, 0.28, Sprites.glow(Math.random() < 0.5 ? 0xffb040 : c)));
					break;
				case "smoke":
					if (Math.random() < 0.7) parts.push(new Particle(s.x, s.y, (Math.random() - 0.5) * 1.2, -0.6, 0.35, Sprites.glow(Sprites.shade(c, 0.45))));
					if (Math.random() < 0.3) parts.push(new Particle(s.x, s.y, 0, 0, 0.18, Sprites.glow(c)));
					break;
				case "spark":
					parts.push(new Particle(s.x, s.y, 0, 0, 0.16, Sprites.glow(c)));
					if (Math.random() < 0.35) parts.push(new Particle(s.x + (Math.random() - 0.5) * 0.5, s.y + (Math.random() - 0.5) * 0.5, (Math.random() - 0.5) * 3, (Math.random() - 0.5) * 3, 0.3, Sprites.spark(0xffffff)));
					break;
				case "wisp":
					if (Math.random() < 0.8) parts.push(new Particle(s.x, s.y, Math.sin(s.age * 20) * 1.5, Math.cos(s.age * 20) * 1.5, 0.3, Sprites.glow(Sprites.tint(c, 0.4))));
					break;
				case "drip":
					if (Math.random() < 0.6) parts.push(new Particle(s.x, s.y, 0, 2.5, 0.3, Sprites.spark(c)));
					break;
				case "frost":
					if (Math.random() < 0.6) parts.push(new Particle(s.x, s.y, (Math.random() - 0.5) * 1.5, (Math.random() - 0.5) * 1.5, 0.3, Sprites.glow(Sprites.tint(c, 0.6))));
					break;
				default:
					if (Math.random() < 0.55) parts.push(new Particle(s.x, s.y, 0, 0, 0.14, Sprites.glow(s.trailCol)));
			}
		}

		/** Where a weapon shot strikes: a burst in its colour, bigger the better the weapon, a ring for the best. */
		private function impactFx(s:Projectile):void {
			if (!opt("parts") || parts.length > 380) return;
			var n:int = 3 + s.fxTier;
			var bd:BitmapData = Sprites.spark(s.fxCol);
			for (var i:int = 0; i < n; i++) {
				var a:Number = Math.random() * Math.PI * 2, sp:Number = 2 + Math.random() * (3 + s.fxTier * 0.4);
				parts.push(new Particle(s.x, s.y, Math.cos(a) * sp, Math.sin(a) * sp, 0.2 + Math.random() * 0.2, bd));
			}
			if (s.fxTier >= 4) {
				var gl:BitmapData = Sprites.glow(Sprites.tint(s.fxCol, 0.5));
				var m:int = 6 + s.fxTier;
				for (i = 0; i < m; i++) {
					var b:Number = i * Math.PI * 2 / m;
					parts.push(new Particle(s.x, s.y, Math.cos(b) * 5, Math.sin(b) * 5, 0.18, gl));
				}
			}
		}

		/** A seeking shot's target: the nearest living enemy within reach, checked a few times a second. */
		private function seekFor(s:Projectile):void {
			if (s.age < s.seekNext) return;
			s.seekNext = s.age + 0.08;
			var best:Enemy = null, bd:Number = 7 * 7;
			for each (var e:Enemy in enemies) {
				if (e.dead || e.def.prop || e.immune) continue;
				var dx:Number = e.x - s.x, dy:Number = e.y - s.y, d:Number = dx * dx + dy * dy;
				if (d < bd) { bd = d; best = e; }
			}
			if (best) { s.seekX = best.x; s.seekY = best.y; }
		}

		private function damageEnemy(e:Enemy, s:Projectile):void {
			hurtEnemy(e, s.dmg, s.effect, s.x, s.y);
		}

		/** A bleeding weapon's wound: each tick (every 0.5s for 3s) deals this share of the hit that opened it. */
		public static const BLEED:Number = 0.125;

		/** Player damage to an enemy: defense, crits (Luck/Might), weapon passives. */
		public function hurtEnemy(e:Enemy, raw:int, effect:String, hx:Number, hy:Number):void {
			if (e.dead) return;
			var p:Player = player;
			// poison ticks and an Acid Ooze's blobs: like a passive's shard, but they eat through armour
			// (a bleeding or poisoning weapon's own hits, "venom", count as hits: they start the bleed below)
			var dot:Boolean = effect == "shard" || effect == "poisontick" || effect == "acid";
			e.playerHit = true;
			if (e.immune) {
				if (opt("dmg") && Math.random() < 0.15) floatText(e.x, e.y - e.r - 0.6, "Immune", 0xff80c0);
				return;
			}
			raw = int(raw * p.damageMult);
			// War Cry: shaken monsters take a quarter more
			if (e.vulnT > 0) raw = int(raw * 1.25);
			// a mark (Bonebind Snare's roots, the Warden's Lantern) and a Hexbound Wand's hex (10% more from everyone)
			if (e.markT > 0) raw = int(raw * (1 + e.markMul));
			if (e.hexT > 0) raw = int(raw * 1.1);
			if (effect == "hex") e.hexT = 3;
			// the Prismatic Wand's green shots heal you
			if (effect == "heal2" && p.hp > 0) p.hp = Math.min(p.maxHp, p.hp + 2);
			// Tidebound (a Starforged Drowned Plate): +15% while you stand in water
			if (!dot && p.hasSf("tidebound") && world.inWater(p.x, p.y)) raw = int(raw * 1.15);
			if (p.leech > 0 && !dot) p.hp = Math.min(p.maxHp, p.hp + p.leech);
			if (e.hp < e.maxHp * 0.3) raw = int(raw * (1 + p.rank("executioner") * 0.08));
			// Predator (bosses) and Ambush (untouched monsters)
			if (e.isBoss && p.rank("predator") > 0) raw = int(raw * (1 + p.rank("predator") * 0.03));
			if (e.hp >= e.maxHp && p.rank("ambush") > 0) raw = int(raw * (1 + p.rank("ambush") * 0.1));
			var crit:Boolean = Math.random() < p.critChance;
			if (p.critNext && !dot) {
				// Shadowstep: the first hit out of the shadows always crits, and harder
				p.critNext = false;
				crit = true;
				raw = int(raw * 1.5);
				floatText(e.x, e.y - e.r - 1.1, "Backstab!", 0xc0a0ff);
			}
			if (crit) raw = int(raw * p.critMult * (e.isBoss && p.rank("apex") > 0 ? 1.15 : 1));
			if (!dot) p.shotsHit++;
			// Piercing Shot ignores defense
			// (Titanbreaker's blades ignore 15 of it)
			var edef:int = effect == "sunder" ? Math.max(0, e.defense - 15) : e.defense;
			var d:int = effect == "true" || effect == "venom" || effect == "poisontick" || effect == "acid" ? Math.max(1, raw) : Math.max(1, raw - edef, int(raw * 0.15));
			// Ignite (a Starforged Flamewarden's Signet): a crit burns for 2s, 20% of the hit again
			if (crit && !dot && p.hasSf("ignite")) { e.poisonDmg = Math.max(e.poisonT > 0 ? e.poisonDmg : 0, int(d * 0.05) + 1); e.poisonT = Math.max(e.poisonT, 2); }
			// a remote copy's health is only our guess: the host gets the full hit and caps it itself
			if (!e.remote && d > e.hp) d = Math.ceil(e.hp);
			e.hp = Math.max(0, e.hp - d);
			e.hitT = 0.08;
			Sfx.play("hit", 0.6, 0.06);
			// a small shove away from the hit (monsters this game runs; bosses stand firm)
			if (!e.isBoss && !e.remote && e.hp > 0) {
				var kx:Number = e.x - hx, ky:Number = e.y - hy, kd:Number = Math.sqrt(kx * kx + ky * ky) || 1;
				var push:Number = crit ? 0.14 : 0.07;
				if (world.canStand(e.x + kx / kd * push, e.y + ky / kd * push, e.r * 0.8, true)) { e.x += kx / kd * push; e.y += ky / kd * push; }
			}
			if (e.isBoss) p.bossDmg += d;
			if (e.remote) sync.hit(e, d, effect == "slow" ? 3 : 0, 0, effect == "hex");
			if (opt("dmg")) floatText(e.x, e.y - e.r - 0.6, crit ? d + "!" : String(d), crit ? 0xffe040 : 0xff4040);
			if (effect == "slow") e.slowT = 3;
			if (effect == "poison" && e.hp > 0) {
				if (e.poisonT <= 0) floatText(e.x, e.y - e.r - 1.1, "Poisoned", 0x90f070);
				// (a fresh dose never weakens one still working)
				e.poisonDmg = Math.max(e.poisonT > 0 ? e.poisonDmg : 0, p.poisonDmg);
				e.poisonT = 4;
			}
			// a bleeding (bow) or poisoning (dagger) weapon: each hit opens a wound that bleeds an eighth of it every half
			// second for 3s (a fresh wound never weakens one still bleeding; Data.weaponExtra counts it for the server)
			if (effect == "venom" && e.hp > 0) {
				if (e.poisonT <= 0) floatText(e.x, e.y - e.r - 1.1, p.weapon && p.weapon.sub == "bow" ? "Bleeding" : "Poisoned", p.weapon && p.weapon.sub == "bow" ? 0xff4050 : 0x90f070);
				e.poisonDmg = Math.max(e.poisonT > 0 ? e.poisonDmg : 0, int(d * BLEED) + 1);
				e.poisonT = Math.max(e.poisonT, 3);
			}
			// Starforged / Primordial passives (not from passive-spawned shards)
			if (!dot) {
				switch (p.weapon ? p.weapon.passive : null) {
					case "lifesteal":
						p.hp = Math.min(p.maxHp, p.hp + 4);
						break;
					case "frost":
						if (Math.random() < 0.12 * (p.weapon.sfb || 1)) e.slowT = 2;
						break;
					case "shards":
						if (Math.random() < 0.06) {
							var fr:Vector.<BitmapData> = Sprites.projectile("star", 0xd8e040, 3);
							for (var k:int = 0; k < 8; k++) {
								shots.push(new Projectile(e.x, e.y, k * Math.PI / 4, 9, 0.5, int(raw * 0.6), false, 0.25, fr, true, p.name, "shard", true));
							}
						}
						break;
				}
			}
			sparks(hx, hy, e.def.col, 2);
			// remote copies die when the host says so
			if (e.hp <= 0 && !e.remote) killEnemy(e);
		}

		/** Area damage (Necromancer skull). Returns number of enemies hit. */
		public function blastAt(x:Number, y:Number, radius:Number, dmg:int, effect:String = null):int {
			shake(0.15, 4);
			var n:int = 0;
			for each (var e:Enemy in enemies.concat()) {
				var dx:Number = e.x - x, dy:Number = e.y - y;
				if (!e.dead && dx * dx + dy * dy < radius * radius) {
					hurtEnemy(e, dmg, effect, e.x, e.y);
					n++;
				}
			}
			return n;
		}

		/** Poison ticks and War Cry fading on the monsters you hit. */
		private function updateAfflictions(dt:Number):void {
			for each (var e:Enemy in enemies.concat()) {
				if (e.vulnT > 0) e.vulnT -= dt;
				if (e.markT > 0) e.markT -= dt;
				if (e.hexT > 0) e.hexT -= dt;
				if (e.poisonT <= 0 || e.dead) continue;
				e.poisonT -= dt;
				e.poisonTick -= dt;
				if (e.poisonTick > 0) continue;
				e.poisonTick = 0.5;
				hurtEnemy(e, e.poisonDmg, "poisontick", e.x, e.y);
				// (a bow's wound drips red, poison bubbles green)
				if (opt("parts") && parts.length < 400) parts.push(new Particle(e.x + (Math.random() - 0.5) * 0.6, e.y - 0.3, 0, -1, 0.5, Sprites.glow(player.weapon && player.weapon.sub == "bow" && player.weapon.effect == "venom" ? 0xff3040 : 0x90f070)));
			}
		}

		/** Frost Nova: enemy bullets close to (x, y) shatter. Returns how many. */
		/** Time Stop: enemy bullets within r of (x, y) freeze for secs. Returns how many. */
		public function freezeShots(x:Number, y:Number, r:Number, secs:Number):int {
			var n:int = 0;
			for each (var s:Projectile in shots) {
				if (!s.enemy) continue;
				var dx:Number = s.x - x, dy:Number = s.y - y;
				if (dx * dx + dy * dy < r * r) { s.frozenT = Math.max(s.frozenT, secs); n++; }
			}
			return n;
		}

		public function clearEnemyShots(x:Number, y:Number, r:Number):int {
			var n:int = 0;
			for (var i:int = shots.length - 1; i >= 0; i--) {
				var s:Projectile = shots[i];
				if (!s.enemy) continue;
				var dx:Number = s.x - x, dy:Number = s.y - y;
				if (dx * dx + dy * dy < r * r) {
					if (opt("parts") && parts.length < 400) parts.push(new Particle(s.x, s.y, 0, -0.6, 0.35, Sprites.glow(0xc0f0ff)));
					shots.splice(i, 1);
					n++;
				}
			}
			return n;
		}

		/** Huntress trap: lands at the target, arms, then bursts (Snare: vines and slowing shards; Explosive: fire). */
		/** mark: rooted monsters take that much more damage (Bonebind Snare); cloud: it leaves poison (Witch's Brew). */
		public function throwTrap(fx:Number, fy:Number, tx:Number, ty:Number, dmg:int, kind:String = "snare", mark:Number = 0, cloud:Boolean = false):void {
			traps.push({x: tx, y: ty, t: 0.5, life: 6, dmg: dmg, kind: kind, mark: mark, cloud: cloud});
			burst(tx, ty, 0xc0a060, 8);
		}

		private function updateTraps(dt:Number):void {
			for (var i:int = traps.length - 1; i >= 0; i--) {
				var t:Object = traps[i];
				t.t -= dt;
				t.life -= dt;
				var fire:Boolean = t.life <= 0;
				if (t.t <= 0 && !fire) {
					for each (var e:Enemy in enemies) {
						var dx:Number = e.x - t.x, dy:Number = e.y - t.y;
						if (dx * dx + dy * dy < 2.2 * 2.2) { fire = true; break; }
					}
				}
				if (fire && t.kind == "boom") {
					abil.show("boom", t.x, t.y, 0, 0, 3, false);
					blastAt(t.x, t.y, 3, t.dmg);
					shake(0.3, 6);
					traps.splice(i, 1);
					continue;
				}
				if (fire) {
					// Snare: vines root everything close, then the trap bursts
					var rooted:int = stunAround(t.x, t.y, 2.6, 1.6);
					if (t.mark > 0) for each (var me:Enemy in enemies) {
						var mdx:Number = me.x - t.x, mdy:Number = me.y - t.y;
						if (!me.dead && mdx * mdx + mdy * mdy < 2.6 * 2.6) { me.markT = 1.6; me.markMul = t.mark; }
					}
					if (t.cloud) abil.addZone(t.x, t.y, 2.4, 3, int(t.dmg * 0.25), 0, true);
					abil.show("vines", t.x, t.y, 0, 0, 2.6, false);
					if (rooted > 0) floatText(t.x, t.y - 1, "Rooted x" + rooted, 0x80e060);
					var fr:Vector.<BitmapData> = Sprites.projectile("dart", 0xe0c070, 3);
					for (var k:int = 0; k < 16; k++) {
						shots.push(new Projectile(t.x, t.y, k * Math.PI / 8, 8, 0.45, t.dmg, false, 0.25, fr, true, player.name, "slow"));
					}
					burst(t.x, t.y, 0xe0c070, 18);
					traps.splice(i, 1);
				}
			}
		}

		/** High Stakes capstone: the drop is doubled or lost on a coin flip. */
		private function highStakes(items:Array, x:Number, y:Number):Array {
			if (Math.random() < 0.5) {
				var copy:Array = [];
				for each (var it:Object in items) copy.push(Save.clone(it));
				floatText(x, y - 1.5, "DOUBLED!", 0xffd040);
				msg("High Stakes: you won! The drop was doubled.", 0xffd040);
				ring(x, y, 0xffd040, 26);
				Sfx.play("coin");
				return items.concat(copy);
			}
			floatText(x, y - 1.5, "LOST!", 0xff5050);
			msg("High Stakes: you lost. The drop crumbled to dust.", 0xff8080);
			abil.puff(x, y, 0x605850, 18, 3);
			return [];
		}

		/** The host says a monster died (online). */
		public function remoteKill(e:Enemy):void { killEnemy(e, true); }
		/** Host: another player's hit finished a monster. */
		public function hostKill(e:Enemy):void { killEnemy(e); }

		/** Remove a monster without killing it (the host despawned it). */
		/** What a lair's rules can do in this game (when it's the host: offline). */
		private var lairApiObj:Object;
		private function lairApi():Object {
			if (!lairApiObj) {
				var self:Game = this;
				lairApiObj = {
					spawn: function(id:String, x:Number, y:Number, zone:int, force:Boolean):Enemy {
						if (!force) return self.spawnEnemy(id, x, y, zone);
						if (!Data.ENEMIES[id]) return null;
						var e:Enemy = new Enemy(id, x, y, zone);
						self.enemies.push(e);
						return e;
					},
					remove: function(e:Enemy):void { if (!e.dead) { e.dead = true; self.dropEnemy(e); } },
					say: function(text:String, color:uint, banner:Boolean):void { if (banner) self.showBanner(text, color, 3); self.msg(text, color); },
					done: function(x:Number, y:Number):void { self.lairCleared(x, y); },
					players: []
				};
			}
			lairApiObj.players = [player];
			return lairApiObj;
		}

		/** A portal's own gate, if its dungeon has one drawn (portal_<id>: tools/bossart/portal_shaded.py); "" for the plain ring. */
		private function gateOf(p:Object):String {
			var id:String = p.kind == "dungeon" && Data.DUNGEONS[p.idx] ? Data.DUNGEONS[p.idx].id : p.kind == "elder" ? "elder" : "";
			return id && Sprites.has("portal_" + id) ? "portal_" + id : "";
		}

		/** What still shields a lair's master ("WARDED: 3 Ice Obelisks left"). */
		private function lairShieldText():String {
			var n:int = 0, name:String = "";
			for each (var e:Enemy in enemies) if (!e.dead && (e.lairShield || e.def.lairShield)) { n++; name = e.def.name; }
			return n ? "WARDED: " + n + " " + name + (n == 1 ? "" : "s") + " left" : "WARDED";
		}

		/** A lair is cleared (here, or the server says so): the way home opens. */
		public function lairCleared(x:Number, y:Number):void {
			if (!world.lair) world.lair = {done: true};
			world.lair.done = true;
			msg("Dungeon cleared! A portal back to the Nexus has opened.", Ui.GOLD);
			addPortal(world, x, y + 2, "nexus", 0, 0xffffff, 0, 0, true, x, y);
			questEvent("dungeon");
			player.dungeons++;
		}

		public function dropEnemy(e:Enemy):void {
			var i:int = enemies.indexOf(e);
			if (i >= 0) { enemies[i] = enemies[enemies.length - 1]; enemies.length--; }
			if (world.boss == e) world.boss = otherEvent(e);
		}

		/** remote: the kill came from the world host, so it doesn't roll shared things (portals) again. */
		private function killEnemy(e:Enemy, remote:Boolean = false):void {
			if (e.dead) return;
			e.dead = true;
			// a lair's rules (its host runs them: online the server, which tells everyone when it's cleared)
			if (!remote && world.lair && sync.isHost) Lairs.killed(world, e, lairApi());
			// a quick squash-and-fade where it fell
			if (e.def.seq && e.def.seq.death) corpses.push({seq: e.def.spr + "_death", n: e.def.seq.death, flip: e.facingLeft, x: e.x, y: e.y, t: 0, big: true});
			else if (corpses.length < 40) corpses.push({bd: e.sprite, x: e.x, y: e.y, t: 0, big: e.isBoss});
			if (sandbox && e.defId == "custom_test") {
				showBanner("Victory!  " + sandbox.name + " is down.", Ui.GOLD, 4);
				msg("You won the test fight in " + Math.round(time) + "s of play. R fights it again.", Ui.GOLD);
			}
			if (!remote) sync.killed(e);
			Sfx.play(e.isBoss ? Sfx.voiceOf(e.def) : "kill", e.isBoss ? 1 : 0.6, 0.04);
			if (e.isBoss) Sfx.play("boom", 0.7, 0.2);
			if (e.def.splits) soundAt(e.x, e.y, "squish");
			var p:Player = player;
			// kills by other players: you share the XP if you're close, but loot and credit need a hit of your own
			var mine:Boolean = e.playerHit;
			var dx:Number = e.x - p.x, dy:Number = e.y - p.y;
			var near:Boolean = dx * dx + dy * dy < 15 * 15;
			if (mine) {
				if (e.def.prop) questEvent("pieces");
				else if (!e.def.crate) questEvent("kills");
				if (e.elite) questEvent("elites");
				if (e.isBoss && e.def.setpiece && world.kind == "realm") questEvent("event:" + e.defId);
				if (world.kind == "realm" && e.zone == World.GOD_ZONE) questEvent("godkills");
				if (world.kind == "realm" && e.zone == World.GOD_ZONE) p.godKills++;
				if (e.def.final || e.def.finale) { questEvent("elder"); p.elders++; }
				else if (e.def.dungeon && !e.def.guardian && !(e.def.trio && aliveWith("trio") > 0) && !(world.theme && world.theme.lair)) { questEvent("dungeon"); p.dungeons++; }
				else if (e.isBoss) questEvent("events");
				p.kills++;
				// Shifting Sands (a Starforged Sandglass Ring): each kill quickens your fire
				if (p.hasSf("shifting")) p.shifted();
			}
			if (mine && !e.def.treasure && !e.def.crate) addStreak(e);
			// Clarity: mana back from every kill
			if (mine && p.rank("clarity") > 0 && !e.def.crate) p.mp = Math.min(p.maxMp, p.mp + 3 * p.rank("clarity"));
			if (mine && p.rank("bloodlust") > 0 && !e.def.crate) {
				p.bloodStacks = Math.min(5, p.bloodStacks + 1);
				p.bloodT = 5;
			}
			if (e.def.crate) crateBroken(e, mine, remote);
			var xpMult:Number = 1 + Math.min(0.5, streakN / 100) + (e.elite ? 2 : 0);
			if (mine || near) {
				// (Ascendant Wisdom: more XP; Ascendant Bond: more for the pet)
				// (an Abyss run's level 1 hero grows three times as fast)
				p.gainXp(int(e.def.xp * xpMult * (1 + Data.ascRank(Save.data.asc, "wisdom") * 0.04 + leaderXp()) * (runSnap ? 3 : 1)), this);
				// your pet grows with the XP you earn
				if (!e.def.crate && !e.def.prop) petGainXp(Data.petKillXp(e.def.xp * xpMult, Save.data.asc));
			}
			if (e.elite && !remote && e.elite == "Splitting") splitElite(e);
			if (e.def.splits && !remote) splitSlime(e);
			if (e.elite && mine) { addGold(int(e.def.xp / 2) + 20); floatText(e.x, e.y - 1.2, "Elite slain!", eliteCol(e.elite)); }
			if (e.def.goblin) goblinDown(e, mine);
			burst(e.x, e.y, e.def.col, e.isBoss ? 60 : 12);
			if (dx * dx + dy * dy < 12 * 12) p.addSurge(this);

			// currencies (account-wide gold and Aether)
			var g:int = mine ? e.def.gold || int(e.def.xp / 6) : 0;
			g = int(g * (1 + p.rank("scavenger") * 0.08 + p.rank("goldrush") * 0.1) * (1 + Data.ascRank(Save.data.asc, "wealth") * 0.05));
			if (g > 0) addGold(g);
			if (mine && e.def.onrane) addOnrane(e.def.onrane);
			if (mine && e.isBoss) floatText(e.x, e.y - 1.6, "+" + g + " gold  +" + (e.def.onrane || 0) + " Aether", Ui.GOLD);

			if (e.def.crystal) {
				var left:int = crystalsLeft();
				if (left > 0) msg("Elder Crystal destroyed! " + left + " remaining.", 0xff80c0);
				else if (world.boss && world.boss.invuln) {
					world.boss.invuln = false;
					showBanner("The Dark Elder is vulnerable!", 0xff4080, 3);
					say(world.boss.def.name, "No! My crystals...!");
				}
			}
			if (e.def.treasure) {
				questEvent("treasure");
				msg("You cracked open the treasure chest!" + (g > 0 ? " (+" + g + " gold)" : ""), Ui.GOLD);
				burst(e.x, e.y, Ui.GOLD, 30);
			}
			if (e.isBoss) {
				shake(0.7, 10);
				p.bossKills++;
				if (world.boss == e) world.boss = otherEvent(e);
				// the boss's arena goes with it
				if (e.props) for each (var pr:Enemy in e.props) if (!pr.dead) { pr.dead = true; sync.removed(pr); dropEnemy(pr); }
				if (e.def.guardian) {
					guardianDown(e);
				} else if (e.def.trio && aliveWith("trio") > 0) {
					kingDown(e);
				} else if (e.def.finale && world.kind == "dungeon") {
					// a closing realm's finale (the Drowned Throne, the Foundry, the Void Rift): Azrakor's chamber
					// opens beside the way home, as the Citadel's does
					showBanner(e.def.name + " has been defeated!", Ui.GOLD, 4);
					addPortal(world, e.x - 1.5, e.y + 2, "elder", 0, 0xc060ff, 0, 0, true, e.x, e.y);
					addPortal(world, e.x + 1.5, e.y + 2, "nexus", 0, 0xffffff, 0, 0, true, e.x, e.y);
					say(SOVEREIGN, "You have broken my champion... Come, then. Face me!");
					msg("A portal to the Dark Elder's Chamber has opened (and one back to the Nexus).", 0xc060ff);
				} else if (e.def.dungeon && world.theme && world.theme.lair) {
					// (a lair says itself when it's cleared: Lairs.killed, lairCleared)
				} else if (e.def.dungeon) {
					showBanner(e.def.name + " has been defeated!", Ui.GOLD, 4);
					msg("Dungeon cleared! A portal back to the Nexus has opened.", Ui.GOLD);
					addPortal(world, e.x, e.y + 2, "nexus", 0, 0xffffff, 0, 0, true, e.x, e.y);
				} else if (e.def.raid) {
					var rdw:Object = world.raid;
					// one of a bonded pair or trio: the rest take its strength (online the server says so)
					var bondLine:String = null;
					if (e.bonded && !remote) for each (var bp:Enemy in e.bonded) if (!bp.dead) bondLine = e.def.bond;
					if (rdw && world.raidStage >= rdw.stages.length - 1 && aliveBosses() == 0) {
						showBanner(rdw.name + " conquered!", rdw.color, 5);
						msg("Raid complete! A portal back to the Nexus has opened.", Ui.GOLD);
						addPortal(world, e.x, e.y + 2, "nexus", 0, 0xffffff, 0, 0, true, e.x, e.y);
						questEvent("dungeon");
					} else if (bondLine) {
						showBanner(bondLine, rdw ? rdw.color : Ui.GOLD, 3.5);
						msg(bondLine, rdw ? rdw.color : Ui.GOLD);
					} else showBanner(e.def.name + " has fallen!", rdw ? rdw.color : Ui.GOLD, 3);
				} else if (e.def.final) {
					showBanner(e.def.name + " has been defeated!", Ui.GOLD, 5);
					say(SOVEREIGN, "This... is not... the end...");
					msg("Eldritch loot has dropped! Take the portal back to the Nexus when you're ready.", 0xff6060);
					addPortal(world, e.x, e.y + 2, "nexus", 0, 0xffffff, 0, 0, true, e.x, e.y);
				} else {
					world.eventsDone++;
					world.eventT = Math.min(world.eventT > 0 ? world.eventT : 1e9, 20 + Math.random() * 10);
					// events often leave a dungeon portal behind
					// its own lair (Lairs.as); a boss without one leaves one of the old event dungeons
					var li:int = e.def.lair ? Data.dungeonIndex(e.def.lair) : -1;
					if (!remote && (li >= 0 || Math.random() < Data.DUNGEON_DROP_CHANCE)) {
						var di:int = li >= 0 ? li : int(Math.random() * Data.EVENT_DUNGEONS);
						if (li < 0 && e.def.hardDungeon && Math.random() < 0.35) di = Data.dungeonIndex(e.def.hardDungeon);
						addPortal(world, e.x + 1.5, e.y, "dungeon", di, Data.DUNGEONS[di].color, PORTAL_TIME, 0, true, e.x, e.y);
						msg(e.def.name + " dropped a portal to " + Data.theName(Data.DUNGEONS[di].name) + "! (30s)", Data.DUNGEONS[di].color);
						tip("dungeon", "Stand on the dungeon portal and press Enter before it closes!");
					}
					say(SOVEREIGN, e.def.name + " has been killed! [" + world.eventsDone + "/" + Data.EVENTS_PER_REALM + "][Realm: " + world.name + "]");
					if (world.eventsDone >= Data.EVENTS_PER_REALM) {
						say(SOVEREIGN, "Enough! You have slain my champions. The realm is closing... come to me!");
						showBanner("The realm is closing!", 0xff5050, 4);
						world.closeT = 15;
					}
				}
			} else if (world.kind == "realm" && liveEvents().length < Data.MAX_EVENTS && e.def.drop > 0) {
				world.eventT -= 1.2; // killing speeds up the next event
			}
			// RotMG-style: some monsters drop a portal to their own dungeon
			if (!remote && world.kind == "realm" && e.def.portal && Math.random() < e.def.portalChance) {
				var pi:int = Data.dungeonIndex(e.def.portal);
				if (pi >= 0) {
					var dd:Object = Data.DUNGEONS[pi];
					addPortal(world, e.x, e.y, "dungeon", pi, dd.color, PORTAL_TIME);
					msg(e.def.name + " dropped a portal to " + Data.theName(dd.name) + "! (30s)", dd.color);
					Sfx.play("portal", 0.6);
					tip("dungeon", "Stand on the dungeon portal and press Enter before it closes!");
				}
			}
			var lootZone:int = Math.max(0, Math.min(World.GOD_ZONE, e.zone));
			// online, the server rolls drops and sends each player theirs (see serverDrop)
			var roll:Boolean = mine && !serverLoot && !e.noLoot;
			var items:Array = roll ? Data.rollLoot(e.def, lootZone, p.cls, p.frt + lootLuck() + modeLuck) : [];
			// elites drop twice; the treasure goblin spills its whole sack
			if (roll && e.elite) items = items.concat(Data.rollLoot(e.def, lootZone, p.cls, p.frt + lootLuck() + modeLuck + 50));
			// a Star Shard's only source: the last boss of a multi-boss dungeon
			if (roll && Math.random() < Data.SHARD_CHANCE) {
				var kingsLeft:int = 0;
				for each (var ko:Enemy in enemies) if (ko != e && !ko.dead && ko.def.trio && ko.def.shard) kingsLeft++;
				if (Data.shardKill(e.def, kingsLeft)) items.push(Data.makeSor());
			}
			if (roll && e.def.goblin) items = items.concat(goblinLoot(lootZone));
			if (mine && e.def.crate) items = items.concat(crateLoot(lootZone));
			if (roll && e.def.mimic) items = items.concat(mimicLoot());
			var hoard:Array = siteCleared(e, mine);
			if (hoard && roll) items = items.concat(hoard);
			dropLoot(items, e.x, e.y, e.def.name);
		}

		/** Loot bags for items that dropped at (x, y): rare-drop alerts, High Stakes and all. */
		private function dropLoot(items:Array, x:Number, y:Number, from:String):void {
			// (online the server flips High Stakes' coin: see serverDrop)
			if (items.length && !serverLoot && player.highStakes && player.rank("highstakes") > 0) items = highStakes(items, x, y);
			if (items.length) {
				// more than one bag's worth spills into extra bags beside it
				var spill:Array = items.splice(LootBag.MAX);
				for (var sb:int = 0; spill.length && sb < 3; sb++) bags.push(new LootBag(x + 0.9 * (sb + 1), y + 0.4 * (sb % 2), spill.splice(0, LootBag.MAX)));
				var bag:LootBag = new LootBag(x, y, items);
				bags.push(bag);
				tip("bag", "Walk over a loot bag and click its items (they rise above your bag) to take them.");
				// rare drop alerts
				for each (var ki:Object in items) if (ki.kind == "key") {
					showBanner(ki.name + " dropped!", ki.color, 4);
					msg("A raid key dropped: " + ki.name + "! Use it in the Nexus to open the raid.", ki.color);
					Sfx.play("rare");
					ring(x, y, ki.color, 30);
				}
				if (bag.spr == "bag_godly") {
					// a 1 in 5,000 drop: make a scene
					for each (var gi:Object in items) if (gi.rarity == "gd") {
						reveal(gi, from);
						msg("*** You found a Godly item: " + gi.name + "! (1 in 1,000) ***", Data.RARITY_COLORS.gd);
						if (net.online) net.chat("I just found a Godly " + gi.name + "!!!");
					}
					Sfx.play("rare"); Sfx.play("level");
					shake(0.8, 10);
					burst(x, y, Data.RARITY_COLORS.gd, 60);
					ring(x, y, Data.RARITY_COLORS.gd, 40);
					questEvent("legendary");
				}
				if (bag.spr == "bag_relic" || bag.spr == "bag_legendary") questEvent("legendary");
				if (bag.spr == "bag_relic") {
					// Primordial: its own reveal too
					for each (var ri:Object in items) if (ri.rarity == "ar") { reveal(ri, from); break; }
					msg("*** A Primordial item dropped from " + from + "! ***", Data.RARITY_COLORS.ar);
					Sfx.play("rare"); Sfx.play("level");
					shake(0.6, 8);
					burst(x, y, Data.RARITY_COLORS.ar, 45);
					ring(x, y, Data.RARITY_COLORS.ar, 34);
				} else if (bag.spr == "bag_legendary" || bag.spr == "bag_fabled") {
					var kind:String = bag.spr == "bag_relic" ? Data.RARITY_NAMES.ar : bag.spr == "bag_legendary" ? Data.RARITY_NAMES.lg : Data.RARITY_NAMES.fb;
					var kc:uint = bag.spr == "bag_relic" ? Data.RARITY_COLORS.ar : bag.spr == "bag_legendary" ? Data.RARITY_COLORS.lg : Data.RARITY_COLORS.fb;
					showBanner(kind + " drop!", kc, 3);
					msg((/^[AEIOU]/.test(kind) ? "An " : "A ") + kind + " bag dropped from " + from + "!", kc);
					Sfx.play("rare");
					burst(x, y, kc, 30);
				} else if (bag.spr != "bag_brown") Sfx.play("loot", 0.7);
				if (bag.spr != "bag_brown") questEvent("rare");
			}
		}

		/** Online, the server rolls each player's drops: these are yours. */
		public function serverDrop(x:Number, y:Number, items:Array, from:String, hs:String = ""):void {
			if (hs == "won") { floatText(x, y - 1.5, "DOUBLED!", 0xffd040); msg("High Stakes: you won! The drop was doubled.", 0xffd040); ring(x, y, 0xffd040, 26); Sfx.play("coin"); }
			else if (hs == "lost") { floatText(x, y - 1.5, "LOST!", 0xff5050); msg("High Stakes: you lost. The drop crumbled to dust.", 0xff8080); abil.puff(x, y, 0x605850, 18, 3); }
			if (items && items.length) dropLoot(items, x, y, from);
		}

		private function removeEnemyAt(i:int):void {
			sync.removed(enemies[i]);
			enemies[i] = enemies[enemies.length - 1];
			enemies.length--;
		}

		/** Gear your class can use that beats what you wear in that slot (a higher tier, or the slot is empty): the loot filter's "upgrades". */
		private function isUpgrade(it:Object):Boolean {
			if (!Data.canUse(it, player.cls.id)) return false;
			var worn:Object = player[it.kind];
			return !worn || int(it.tier) > int(worn.tier);
		}

		private function updateBags(dt:Number):void {
			nearBag = null;
			var best:Number = 1.6;
			var lootFilter:int = int(Save.data.lootFilter || 0);
			for (var i:int = bags.length - 1; i >= 0; i--) {
				var b:LootBag = bags[i];
				if (!b.vault) b.life -= dt;
				b.age += dt;
				if (!b.vault && (b.life <= 0 || b.items.length == 0)) {
					bags[i] = bags[bags.length - 1];
					bags.length--;
					continue;
				}
				// (the loot filter hides bags too poor to bother with)
				if (!b.shown(lootFilter, isUpgrade)) continue;
				var dx:Number = b.x - player.x, dy:Number = b.y - player.y;
				var d:Number = Math.sqrt(dx * dx + dy * dy);
				// loot bags open when you stand on them; vault chests from a step away
				if (d < best && d < (b.vault ? 1.6 : 1.0)) { best = d; nearBag = b; }
			}
			// (the chat moves up out of the way of the bag's slots, and back down when you step off)
			if ((nearBag != null) != chatOverBag) { chatOverBag = nearBag != null; refreshChat(); }
			// Settings: drink stat potions you still need straight from the bag you stand on
			autoPotT -= dt;
			if (Save.data.autoPots && nearBag && !nearBag.vault && autoPotT <= 0 && !tradeWin) {
				for (var k:int = 0; k < nearBag.items.length; k++) {
					var it:Object = nearBag.items[k];
					if (!it || it.kind != "stat" || player.stats[it.sub] >= player.cls.max[it.sub]) continue;
					if (player.drinkStat(it.sub, this)) {
						nearBag.items.splice(k, 1);
						nearBag.refresh();
						saveCharacter();
						hud.refresh();
						Sfx.play("glug", 0.5);
					}
					autoPotT = 0.3;
					break;
				}
			}
		}
		private var autoPotT:Number = 0;

		private function updateParticles(dt:Number):void {
			for (var i:int = parts.length - 1; i >= 0; i--) {
				var p:Particle = parts[i];
				p.x += p.vx * dt;
				p.y += p.vy * dt;
				p.vx *= 0.9;
				p.vy *= 0.9;
				p.life -= dt;
				if (p.life <= 0) {
					parts[i] = parts[parts.length - 1];
					parts.length--;
				}
			}
		}

		private function updateFloaters(dt:Number):void {
			for each (var f:Floater in floaters) {
				if (!f.tf.visible) continue;
				f.life -= dt;
				f.y -= dt * 1.4;
				f.x += f.vx * dt;
				// pop in big, settle quickly
				var age:Number = 0.9 - f.life;
				var sc:Number = f.size * (1 + Math.max(0, 0.14 - age) / 0.14 * 0.7);
				f.tf.scaleX = f.tf.scaleY = sc;
				if (f.life <= 0) f.tf.visible = false;
				else if (f.life < 0.3) f.tf.alpha = f.life / 0.3;
			}
		}

		/** Everyone monsters care about here: you, plus other real players online. */
		private function playerSpots():Array {
			var out:Array = [player];
			if (net.online) for each (var rp:RemotePlayer in net.players) out.push(rp);
			return out;
		}

		// ------------------------------------------------------------ boss helpers
		private var pending:Array = [];
		private var markers:Array = [];

		/** Runs fn after secs of game time (multi-wave boss attacks). Cleared on leaving the world. */
		public function later(secs:Number, fn:Function):void {
			pending.push({t: secs, fn: fn, w: world});
		}

		/** A telegraphed blast: a circle on the ground fills up, then boom(). */
		public function addMarker(x:Number, y:Number, r:Number, delay:Number, col:uint, boom:Function, style:String = null):void {
			markers.push({x: x, y: y, r: r, t: 0, d: delay, col: col, fn: boom, w: world, style: style});
		}

		/** Astraeon's constellation: a line of starlight from (x1, y1) to (x2, y2) that burns after delay (wide w). */
		public function beam(x1:Number, y1:Number, x2:Number, y2:Number, w:Number, delay:Number, col:uint, dmg:int, src:String, attack:String):void {
			var self:Game = this;
			var mk:Object = {x: (x1 + x2) / 2, y: (y1 + y2) / 2, x1: x1, y1: y1, x2: x2, y2: y2, r: w, t: 0, d: delay, col: col, w: world, style: "beam"};
			mk.fn = function():void {
				var len:Number = Math.sqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1));
				for (var k:int = 0; k <= int(len); k += 2) burst(x1 + (x2 - x1) * k / Math.max(1, len), y1 + (y2 - y1) * k / Math.max(1, len), col, 4);
				soundAt(mk.x, mk.y, "holy", 0.6, 0.15);
				if (player.hp <= 0 || player.invulnT > 0) return;
				if (segDist(player.x, player.y, x1, y1, x2, y2) < w + Player.R) {
					player.takeHit(dmg, src, self, null, attack);
					floatText(player.x, player.y - 1.2, "Caught in the constellation!", col);
				}
			};
			markers.push(mk);
		}

		/** How far (x, y) is from the segment (x1, y1)-(x2, y2). */
		public static function segDist(x:Number, y:Number, x1:Number, y1:Number, x2:Number, y2:Number):Number {
			var dx:Number = x2 - x1, dy:Number = y2 - y1;
			var l2:Number = dx * dx + dy * dy;
			var t:Number = l2 > 0 ? Math.max(0, Math.min(1, ((x - x1) * dx + (y - y1) * dy) / l2)) : 0;
			var px:Number = x1 + dx * t - x, py:Number = y1 + dy * t - y;
			return Math.sqrt(px * px + py * py);
		}

		/** The fallen star's gravity: for secs everyone within r of (x, y) is dragged toward it at pull tiles a second. */
		private var gravT:Number = 0, gravX:Number = 0, gravY:Number = 0, gravPull:Number = 0, gravR:Number = 0, gravW:World = null;
		public function gravity(x:Number, y:Number, pull:Number, secs:Number, r:Number, by:Enemy):void {
			if (gravT <= 0 || gravW != world) { showBanner("The fallen star's gravity drags you in!", 0xffd060, 2.5); Sfx.play("boss"); }
			gravT = secs; gravX = x; gravY = y; gravPull = pull; gravR = r; gravW = world;
			addMarker(x, y, Math.min(6, r * 0.4), secs, 0xffd060, null, "vortex");
		}

		private function updateGravity(dt:Number):void {
			if (gravT <= 0) return;
			gravT -= dt;
			if (gravW != world || player.hp <= 0) { gravT = 0; return; }
			var dx:Number = gravX - player.x, dy:Number = gravY - player.y;
			var d:Number = Math.sqrt(dx * dx + dy * dy);
			if (d > gravR || d < 0.8) return;
			// (stronger the closer you are, like the real thing)
			var step:Number = Math.min(d - 0.8, gravPull * (1.6 - 0.6 * d / gravR) * dt);
			var nx:Number = player.x + dx / d * step, ny:Number = player.y + dy / d * step;
			if (world.canStand(nx, player.y, Player.R, false)) player.x = nx;
			if (world.canStand(player.x, ny, Player.R, false)) player.y = ny;
			if (opt("parts") && parts.length < 300 && Math.random() < 0.5) {
				var pa:Number = Math.random() * Math.PI * 2, pr:Number = 2 + Math.random() * 6;
				parts.push(new Particle(gravX + Math.cos(pa) * pr, gravY + Math.sin(pa) * pr, -Math.cos(pa) * pr * 1.4, -Math.sin(pa) * pr * 1.4, 0.6, Sprites.glow(0xffe8a0)));
			}
		}

		/**
		 * The supernova: shelters (pools of starlight, r wide) open round the star; after delay
		 * it bursts, and everyone not standing in one takes dmg.
		 */
		public function supernova(x:Number, y:Number, shelters:Array, r:Number, delay:Number, col:uint, dmg:int, src:String, attack:String, by:Enemy):void {
			var self:Game = this;
			showBanner("SUPERNOVA! Stand in the starlight!", 0xfff0a0, Math.min(3.5, delay));
			Sfx.play("boss");
			shake(0.4, 5);
			for each (var sp:Array in shelters) markers.push({x: sp[0], y: sp[1], r: r, t: 0, d: delay, col: 0xfffbe8, w: world, style: "shelter"});
			var mk:Object = {x: x, y: y, r: 12, t: 0, d: delay, col: col, w: world, style: "supernova"};
			mk.fn = function():void {
				flash(0.9);
				shake(1.2, 14);
				soundAt(x, y, "boom", 1, 0.1);
				burst(x, y, col, 60);
				ring(x, y, 0xffffff, 60);
				if (player.hp <= 0 || player.invulnT > 0) return;
				for each (var s2:Array in shelters) {
					var dx:Number = player.x - s2[0], dy:Number = player.y - s2[1];
					if (dx * dx + dy * dy < (r + Player.R) * (r + Player.R)) { floatText(player.x, player.y - 1.2, "Sheltered!", 0xfff0a0); return; }
				}
				player.takeHit(dmg, src, self, null, attack);
				floatText(player.x, player.y - 1.2, "Burned by the supernova!", col);
			};
			markers.push(mk);
		}

		/**
		 * A blood brand (Archon Vesper): a mark that follows who for delay seconds, then bursts. Everyone else
		 * within r of them takes dmg; the branded one only a third of it. Carrying it means leaving the group.
		 */
		public function brand(who:Object, r:Number, delay:Number, col:uint, dmg:int, src:String, eff:String, attack:String):void {
			var self:Game = this;
			var mk:Object = {x: who.x, y: who.y, r: r, t: 0, d: delay, col: col, w: world, style: "brand", follow: who};
			mk.fn = function():void {
				burst(mk.x, mk.y, col, 30);
				ring(mk.x, mk.y, col, 26);
				groundFx("spikes", mk.x, mk.y, r, col);
				soundAt(mk.x, mk.y, "boom", 1, 0.1);
				var dx:Number = player.x - mk.x, dy:Number = player.y - mk.y;
				if (player.hp > 0 && player.invulnT <= 0 && (who == player || dx * dx + dy * dy < r * r)) {
					player.takeHit(who == player ? int(dmg / 3) : dmg, src, self, who == player ? null : eff, attack);
					if (who != player) floatText(player.x, player.y - 1.2, "Caught in the brand!", 0xff4060);
				}
				if (dx * dx + dy * dy < 64) shake(0.25, 5);
			};
			markers.push(mk);
			if (who == player) {
				showBanner("BLOOD BRAND: get away from your allies!", col, delay);
				Sfx.play("boss");
			} else if (who.name) msg(who.name + " carries the blood brand: stay away from them!", col);
		}

		/** Astraeon's eclipse: the arena goes dark for secs, lit only by his falling stars (drawEclipse). */
		private var eclipseT:Number = 0, eclipseLen:Number = 0, eclipseW:World = null, eclipseBoss:Enemy = null;
		private var eclipseBmp:BitmapData = null;

		public function eclipse(secs:Number, by:Enemy):void {
			if (eclipseT <= 0 || eclipseW != world) { eclipseLen = secs; showBanner("ECLIPSE: only the falling stars light the dark!", 0xffd060, 3); Sfx.play("boss"); }
			else eclipseLen = Math.max(eclipseLen, (eclipseLen - eclipseT) + secs);
			eclipseT = Math.max(eclipseT, secs);
			eclipseW = world;
			eclipseBoss = by;
		}

		/** How dark the eclipse is right now (0 to 1): it falls over a second and lifts over a second. */
		public function eclipseDark():Number {
			if (eclipseT <= 0 || eclipseW != world) return 0;
			return Math.min(1, (eclipseLen - eclipseT) / 1.0, eclipseT / 1.0);
		}

		private var eclShape:Shape = new Shape();
		private var eclMtx:Matrix = new Matrix();

		private function eclipseLight(x:Number, y:Number, R:Number, strength:Number):void {
			var sx:Number = scrX(x, y), sy:Number = scrY(x, y);
			if (sx < -R || sy < -R || sx > vw + R || sy > vh + R) return;
			eclMtx.createGradientBox(R * 2, R * 2, 0, sx - R, sy - R);
			var g:* = eclShape.graphics;
			g.clear();
			g.beginGradientFill("radial", [0, 0, 0], [strength, strength * 0.6, 0], [0, 120, 255], eclMtx);
			g.drawCircle(sx, sy, R);
			g.endFill();
			eclipseBmp.draw(eclShape, null, null, "erase");
		}

		/** The eclipse: a dark sheet over the world with holes burnt in it by the falling stars. */
		private function drawEclipse():void {
			var dk:Number = eclipseDark();
			if (dk <= 0) return;
			if (!eclipseBmp || eclipseBmp.width != vw || eclipseBmp.height != vh) {
				if (eclipseBmp) eclipseBmp.dispose();
				eclipseBmp = new BitmapData(vw, vh, true, 0);
			}
			eclipseBmp.fillRect(eclipseBmp.rect, (uint(0xf0 * dk) << 24) | 0x040210);
			// a faint glow round yourself (enough to see your feet), and the fallen star's own light
			eclipseLight(player.x, player.y, TS * 2.4, 0.55);
			if (eclipseBoss && !eclipseBoss.dead) eclipseLight(eclipseBoss.x, eclipseBoss.y - 0.5, TS * 2.2, 0.5);
			// every telegraph shows through; a falling star lights up the ground round it as it comes down
			for each (var m:Object in markers) {
				if (m.w != world) continue;
				var f:Number = Math.min(1, m.t / m.d);
				if (m.style == "star") eclipseLight(m.x, m.y, TS * (m.r * 2.2 + 2.5 * f), 0.5 + 0.5 * f);
				else eclipseLight(m.x, m.y, TS * (m.r + 0.8), 0.8);
			}
			// and where they landed, the ground burns bright for a moment
			for each (var gf:Object in gfx) if (gf.w == world) eclipseLight(gf.x, gf.y, TS * (gf.r + 2.5), 0.9 * Math.max(0, 1 - gf.t / 0.9));
			canvas.copyPixels(eclipseBmp, eclipseBmp.rect, new Point(0, 0), null, null, true);
		}

		/** Players within r of (x, y): you and, online, the others in your world (chain lightning picks its jumps from these). */
		public function playersNear(x:Number, y:Number, r:Number):Array {
			var out:Array = [];
			if (player.hp > 0 && (player.x - x) * (player.x - x) + (player.y - y) * (player.y - y) < r * r) out.push(player);
			if (net.online) for each (var rp:RemotePlayer in net.players)
				if ((rp.x - x) * (rp.x - x) + (rp.y - y) * (rp.y - y) < r * r) out.push(rp);
			return out;
		}

		/** Arcs of chain lightning: a jagged bolt from one strike to the next, when its strike lands. */
		private var arcs:Array = [];

		public function chainArc(x0:Number, y0:Number, x1:Number, y1:Number, col:uint, delay:Number):void {
			if (arcs.length > 30) arcs.shift();
			arcs.push({x0: x0, y0: y0, x1: x1, y1: y1, col: col, t: -delay, w: world, seed: int(Math.random() * 100000)});
		}

		private function drawArcs():void {
			for (var i:int = arcs.length - 1; i >= 0; i--) {
				var a:Object = arcs[i];
				a.t += frameDt;
				if (a.w != world || a.t > 0.35) { arcs.splice(i, 1); continue; }
				if (a.t < 0) continue;
				var gr:* = markShape.graphics;
				gr.clear();
				var sx0:Number = scrX(a.x0, a.y0), sy0:Number = scrY(a.x0, a.y0) - TS * 0.6;
				var sx1:Number = scrX(a.x1, a.y1), sy1:Number = scrY(a.x1, a.y1);
				var steps:int = 8, fade:Number = 1 - a.t / 0.35;
				for (var pass:int = 0; pass < 2; pass++) {
					gr.lineStyle(pass ? 2 : 5, pass ? 0xffffff : a.col, pass ? fade : fade * 0.7);
					gr.moveTo(sx0, sy0);
					for (var k:int = 1; k <= steps; k++) {
						var f:Number = k / steps;
						var j:Number = k == steps ? 0 : (((a.seed * (k + 3) * 2654435761) >>> 8) % 1000 / 1000 - 0.5) * TS * 0.9;
						gr.lineTo(sx0 + (sx1 - sx0) * f + j, sy0 + (sy1 - sy0) * f + j * 0.5);
					}
				}
				markMtx.tx = 0; markMtx.ty = 0;
				canvas.draw(markShape, markMtx);
			}
		}

		/** Effects left on the ground by a blow landing: "spikes" (crystal spikes bursting up), "pillar" (a column of light), "tentacles". */
		private var gfx:Array = [];

		public function groundFx(kind:String, x:Number, y:Number, r:Number, col:uint):void {
			if (gfx.length > 40) gfx.shift();
			var spikes:Array = [];
			// spikes scattered over the blast, the tallest in the middle
			var n:int = Math.min(26, 5 + int(r * r * 1.6));
			for (var i:int = 0; i < n; i++) {
				var a:Number = Math.random() * Math.PI * 2, d:Number = Math.sqrt(Math.random()) * r * 0.9;
				spikes.push({x: Math.cos(a) * d, y: Math.sin(a) * d, h: (1 - d / r * 0.6) * (0.7 + Math.random() * 0.6), w: 0.12 + Math.random() * 0.1, lag: Math.random() * 0.12});
			}
			spikes.sortOn("y", Array.NUMERIC);
			gfx.push({k: kind, x: x, y: y, r: r, col: col, t: 0, sp: spikes, w: world});
		}

		/** Spikes rise fast, hold, then sink back into the ground. */
		private function drawGroundFx():void {
			for (var i:int = gfx.length - 1; i >= 0; i--) {
				var f:Object = gfx[i];
				f.t += frameDt;
				if (f.w != world || f.t > 0.9) { gfx.splice(i, 1); continue; }
				var gr:* = markShape.graphics;
				gr.clear();
				if (f.k == "pillar") {
					// a column of void light bursting up out of the ground
					var pg:Number = f.t < 0.12 ? f.t / 0.12 : Math.max(0, 1 - (f.t - 0.12) / 0.6);
					var pw:Number = f.r * TS * 0.55 * (0.6 + pg * 0.4), ph:Number = TS * 5 * Math.min(1, f.t / 0.12);
					gr.beginFill(f.col, 0.55 * pg);
					gr.drawRect(-pw, -ph, pw * 2, ph);
					gr.endFill();
					gr.beginFill(0xfff0ff, 0.8 * pg);
					gr.drawRect(-pw * 0.25, -ph, pw * 0.5, ph);
					gr.endFill();
					gr.lineStyle(2, f.col, pg);
					gr.drawEllipse(-pw * 1.6, -pw * 0.5, pw * 3.2, pw);
					markMtx.tx = scrX(f.x, f.y); markMtx.ty = scrY(f.x, f.y) + TS * 0.3;
					canvas.draw(markShape, markMtx);
					continue;
				}
				if (f.k == "tentacles") {
					// tentacles burst out of the ground, lash, and sink back
					var tg:Number = f.t < 0.15 ? f.t / 0.15 : f.t < 0.55 ? 1 : Math.max(0, 1 - (f.t - 0.55) / 0.3);
					for (var tk:int = 0; tk < 3; tk++) {
						var tx0:Number = (tk - 1) * f.r * TS * 0.5, th:Number = TS * (1.6 + (tk % 2) * 0.6) * f.r * tg;
						var lean:Number = (tk - 1) * TS * 0.4 + Math.sin(f.t * 9 + tk) * TS * 0.25;
						gr.lineStyle(Math.max(2, TS * 0.32 * tg), 0x2c1e52, 1);
						gr.moveTo(tx0, 0);
						gr.curveTo(tx0 - lean, -th * 0.6, tx0 + lean, -th);
						gr.lineStyle(Math.max(1, TS * 0.1 * tg), 0x54409a, 1);
						gr.moveTo(tx0 - 2, -2);
						gr.curveTo(tx0 - lean - 2, -th * 0.6, tx0 + lean - 2, -th + 2);
					}
					gr.lineStyle(2, f.col, tg);
					gr.drawEllipse(-f.r * TS, -f.r * TS * 0.3, f.r * TS * 2, f.r * TS * 0.6);
					markMtx.tx = scrX(f.x, f.y); markMtx.ty = scrY(f.x, f.y) + TS * 0.3;
					canvas.draw(markShape, markMtx);
					continue;
				}
				for each (var sp:Object in f.sp) {
					var t:Number = f.t - sp.lag;
					if (t <= 0) continue;
					var grow:Number = t < 0.1 ? t / 0.1 : t < 0.5 ? 1 : Math.max(0, 1 - (t - 0.5) / 0.3);
					if (grow <= 0) continue;
					var bx:Number = sp.x * TS, by:Number = sp.y * TS * 0.6;
					var hh:Number = sp.h * TS * 1.5 * grow, ww:Number = sp.w * TS;
					gr.lineStyle(1, 0x200006, 0.9);
					gr.beginFill(f.col, 0.95);
					gr.moveTo(bx - ww, by); gr.lineTo(bx, by - hh); gr.lineTo(bx + ww, by); gr.lineTo(bx - ww, by);
					gr.endFill();
					gr.lineStyle(1, 0xffe0d0, 0.85);
					gr.moveTo(bx - ww * 0.2, by - 1); gr.lineTo(bx, by - hh * 0.9);
				}
				markMtx.tx = scrX(f.x, f.y); markMtx.ty = scrY(f.x, f.y) + TS * 0.3;
				canvas.draw(markShape, markMtx);
			}
		}

		/** A sound from somewhere in the world: quieter the further away it is (silent past 14 tiles). */
		public function soundAt(x:Number, y:Number, name:String, vol:Number = 1, gap:Number = 0.08):void {
			var dx:Number = x - player.x, dy:Number = y - player.y;
			var d:Number = Math.sqrt(dx * dx + dy * dy);
			if (d < 14) Sfx.play(name, vol * (1 - d / 14 * 0.85), gap);
			// a great hammer coming down: the ground shakes (harder the closer you are) and the dust flies
			if (name == "slam" && d < 22) {
				shake(0.45, Math.max(2, 9 * (1 - d / 22)));
				burst(x, y, 0xff7a1a, 18);
			}
		}

		/** Spider webs left on the ground: they slow you while you stand in them. */
		private var webs:Array = [];

		public function addWeb(x:Number, y:Number, r:Number, secs:Number):void {
			webs.push({x: x, y: y, r: r, t: secs, t0: secs, w: world});
			if (webs.length > 30) webs.shift();
		}

		/** Area damage from a blast (only your own character; others check in their games). */
		public function areaHit(x:Number, y:Number, r:Number, dmg:int, src:String, eff:String, col:uint, attack:String = ""):void {
			burst(x, y, col, 14);
			ring(x, y, col, 18);
			var dx:Number = player.x - x, dy:Number = player.y - y;
			if (dx * dx + dy * dy < r * r && player.invulnT <= 0 && player.hp > 0) player.takeHit(dmg, src, this, eff, attack);
			var sx:Number = (player.x - x), sy:Number = (player.y - y);
			if (sx * sx + sy * sy < 64) shake(0.15, 3);
		}

		public function countAlive(id:String):int {
			var n:int = 0;
			for each (var e:Enemy in enemies) if (!e.dead && e.defId == id) n++;
			return n;
		}

		private function updateBossHelpers(dt:Number):void {
			var i:int;
			for (i = pending.length - 1; i >= 0; i--) {
				var pd:Object = pending[i];
				if (pd.w != world) { pending.splice(i, 1); continue; }
				pd.t -= dt;
				if (pd.t <= 0) { pending.splice(i, 1); pd.fn(); }
			}
			for (i = markers.length - 1; i >= 0; i--) {
				var m:Object = markers[i];
				if (m.w != world) { markers.splice(i, 1); continue; }
				m.t += dt;
				if (m.follow) { m.x = m.follow.x; m.y = m.follow.y; }
				if (m.t >= m.d) { markers.splice(i, 1); if (m.fn != null) m.fn(); }
			}
			if (eclipseT > 0) { eclipseT -= dt; if (eclipseW != world) eclipseT = 0; }
			updateGravity(dt);
			for (i = webs.length - 1; i >= 0; i--) {
				var wb:Object = webs[i];
				wb.t -= dt;
				if (wb.w != world || wb.t <= 0) { webs.splice(i, 1); continue; }
				var wx:Number = player.x - wb.x, wy:Number = player.y - wb.y;
				if (wx * wx + wy * wy < wb.r * wb.r && player.hp > 0) {
					if (player.status.slowed <= 0) floatText(player.x, player.y - 1, "Webbed!", 0xe8e8f0);
					player.status.slowed = Math.max(player.status.slowed, 0.3);
				}
			}
			Projectile.homeX = player.x;
			Projectile.homeY = player.y;
		}

		private var markShape:Shape = new Shape();
		private var markMtx:Matrix = new Matrix();

		/** Ground circles for incoming blasts: an outline that fills as it gets closer. */
		private function drawMarkers():void {
			for each (var wb:Object in webs) {
				var wsx:Number = scrX(wb.x, wb.y), wsy:Number = scrY(wb.x, wb.y) + TS * 0.3;
				if (wsx < -100 || wsy < -100 || wsx > vw + 100 || wsy > vh + 100) continue;
				var wr:Number = wb.r * TS, fade:Number = Math.min(1, wb.t / 0.6);
				var wg:* = markShape.graphics;
				wg.clear();
				// spokes and two rings of silk
				wg.lineStyle(1, 0xf0f0f8, 0.75 * fade);
				for (var sk:int = 0; sk < 8; sk++) {
					var sa:Number = sk * Math.PI / 4;
					wg.moveTo(0, 0); wg.lineTo(Math.cos(sa) * wr, Math.sin(sa) * wr * 0.6);
				}
				for (var rk:int = 1; rk <= 3; rk++) {
					var rf:Number = rk / 3;
					wg.moveTo(wr * rf, 0);
					for (var sk2:int = 1; sk2 <= 8; sk2++) {
						var sa2:Number = sk2 * Math.PI / 4;
						wg.lineTo(Math.cos(sa2) * wr * rf, Math.sin(sa2) * wr * rf * 0.6);
					}
				}
				markMtx.tx = wsx; markMtx.ty = wsy;
				canvas.draw(markShape, markMtx);
			}
			for each (var m:Object in markers) {
				var sx:Number = scrX(m.x, m.y), sy:Number = scrY(m.x, m.y);
				if (sx < -100 || sy < -100 || sx > vw + 100 || sy > vh + 100) continue;
				var f:Number = Math.min(1, m.t / m.d);
				var rx:Number = m.r * TS, ry:Number = rx * 0.6;
				var gr:* = markShape.graphics;
				gr.clear();
				if (m.style == "vortex") {
					// a gravity well: rings spiralling in toward its middle, tighter as it closes
					for (var vk:int = 0; vk < 4; vk++) {
						var vf:Number = ((vk / 4 + time * 0.8) % 1);
						var vr:Number = 1 - vf;
						gr.lineStyle(2, vk % 2 ? 0xffe0ff : m.col, 0.25 + vf * 0.6);
						gr.drawEllipse(-rx * vr, -ry * vr, rx * 2 * vr, ry * 2 * vr);
					}
					for (var vs:int = 0; vs < 6; vs++) {
						var va:Number = vs * Math.PI / 3 - time * 2.5;
						gr.lineStyle(2, m.col, 0.7);
						gr.moveTo(Math.cos(va) * rx, Math.sin(va) * ry);
						gr.curveTo(Math.cos(va + 0.6) * rx * 0.6, Math.sin(va + 0.6) * ry * 0.6, Math.cos(va + 1.2) * rx * 0.15, Math.sin(va + 1.2) * ry * 0.15);
					}
					gr.lineStyle();
					gr.beginFill(0x06000c, 0.35 + f * 0.4);
					gr.drawEllipse(-rx * 0.18, -ry * 0.18, rx * 0.36, ry * 0.36);
					gr.endFill();
					markMtx.tx = sx; markMtx.ty = sy + TS * 0.3;
					canvas.draw(markShape, markMtx);
					continue;
				}
				if (m.style == "beam") {
					// a line of starlight between two stars: thin and faint, then blazing as it's about to burn
					var bx1:Number = scrX(m.x1, m.y1) - sx, by1:Number = scrY(m.x1, m.y1) - sy;
					var bx2:Number = scrX(m.x2, m.y2) - sx, by2:Number = scrY(m.x2, m.y2) - sy;
					gr.lineStyle(m.r * TS * 2 * (0.3 + f * 0.7), m.col, 0.12 + f * 0.3);
					gr.moveTo(bx1, by1); gr.lineTo(bx2, by2);
					gr.lineStyle(1 + f * 2, 0xffffff, 0.4 + f * 0.6);
					gr.moveTo(bx1, by1); gr.lineTo(bx2, by2);
					markMtx.tx = sx; markMtx.ty = sy + TS * 0.3;
					canvas.draw(markShape, markMtx);
					continue;
				}
				if (m.style == "shelter") {
					// a pool of starlight: the only safe place from the supernova (a column of light rising from it)
					var pulse:Number = 0.5 + 0.5 * Math.sin(time * 6);
					gr.lineStyle(6, 0xffe080, 0.35 + pulse * 0.25);
					gr.drawEllipse(-rx * 1.15, -ry * 1.15, rx * 2.3, ry * 2.3);
					gr.lineStyle(3, 0xffffff, 0.8 + pulse * 0.2);
					gr.beginFill(0xfff6c0, 0.4 + f * 0.3);
					gr.drawEllipse(-rx, -ry, rx * 2, ry * 2);
					gr.endFill();
					gr.lineStyle();
					// a tall column of light, so you can find it across the arena
					gr.beginFill(0xfff6c0, 0.18 + pulse * 0.12);
					gr.drawRect(-rx * 0.85, -TS * 8, rx * 1.7, TS * 8);
					gr.endFill();
					gr.beginFill(0xffffff, 0.35 + pulse * 0.2);
					gr.drawRect(-rx * 0.35, -TS * 8, rx * 0.7, TS * 8);
					gr.endFill();
					for (var shk:int = 0; shk < 6; shk++) {
						var sha:Number = time * 1.5 + shk * Math.PI / 3;
						gr.beginFill(0xffffff, 0.9);
						gr.drawCircle(Math.cos(sha) * rx * 0.8, Math.sin(sha) * ry * 0.8 - (time * 30 + shk * 12) % (TS * 3), 1.6);
						gr.endFill();
					}
					markMtx.tx = sx; markMtx.ty = sy + TS * 0.3;
					canvas.draw(markShape, markMtx);
					continue;
				}
				if (m.style == "supernova") {
					// the star swelling before it bursts: rings racing outward and back, faster as it nears
					for (var nk:int = 0; nk < 5; nk++) {
						var nf:Number = ((nk / 5 + time * (0.5 + f * 1.5)) % 1);
						gr.lineStyle(3, nk % 2 ? 0xffffff : m.col, (1 - nf) * (0.3 + f * 0.6));
						gr.drawEllipse(-rx * nf, -ry * nf, rx * 2 * nf, ry * 2 * nf);
					}
					gr.lineStyle();
					gr.beginFill(0xffffff, 0.2 + f * 0.5);
					gr.drawEllipse(-TS * (1 + f * 2), -TS * 0.6 * (1 + f * 2), TS * 2 * (1 + f * 2), TS * 1.2 * (1 + f * 2));
					gr.endFill();
					markMtx.tx = sx; markMtx.ty = sy + TS * 0.3;
					canvas.draw(markShape, markMtx);
					continue;
				}
				if (m.style == "clock") {
					// the temporal cascade: a clock face of red light, its hand sweeping round to the hour it falls
					gr.lineStyle(2, m.col, 0.75 + f * 0.25);
					gr.beginFill(m.col, 0.06 + f * 0.2);
					gr.drawEllipse(-rx, -ry, rx * 2, ry * 2);
					gr.endFill();
					gr.lineStyle(1, 0xffd0d4, 0.6);
					gr.drawEllipse(-rx * 0.78, -ry * 0.78, rx * 1.56, ry * 1.56);
					for (var ck:int = 0; ck < 12; ck++) {
						var ca:Number = ck * Math.PI / 6;
						gr.lineStyle(ck % 3 == 0 ? 2 : 1, ck % 3 == 0 ? 0xffffff : m.col, 0.9);
						gr.moveTo(Math.cos(ca) * rx * 0.84, Math.sin(ca) * ry * 0.84);
						gr.lineTo(Math.cos(ca) * rx, Math.sin(ca) * ry);
					}
					var hand:Number = -Math.PI / 2 + f * Math.PI * 2;
					gr.lineStyle(2, 0xffffff, 0.95);
					gr.moveTo(0, 0); gr.lineTo(Math.cos(hand) * rx * 0.72, Math.sin(hand) * ry * 0.72);
					gr.lineStyle(1, 0xffffff, 0.7);
					gr.moveTo(0, 0); gr.lineTo(0, -ry * 0.45);
					gr.lineStyle();
					gr.beginFill(m.col, 0.18 + f * 0.3);
					gr.drawEllipse(-rx * f, -ry * f, rx * 2 * f, ry * 2 * f);
					gr.endFill();
					markMtx.tx = sx; markMtx.ty = sy + TS * 0.3;
					canvas.draw(markShape, markMtx);
					continue;
				}
				if (m.style == "star") {
					// a falling star: a ring on the ground and the star streaking down onto it
					gr.lineStyle(2, m.col, 0.9);
					gr.beginFill(m.col, 0.1 + f * 0.15);
					gr.drawEllipse(-rx, -ry, rx * 2, ry * 2);
					gr.endFill();
					gr.lineStyle();
					gr.beginFill(0xfff4d0, 0.2 + f * 0.3);
					gr.drawEllipse(-rx * f, -ry * f, rx * 2 * f, ry * 2 * f);
					gr.endFill();
					var fall:Number = (1 - f) * TS * 9;
					var hx:Number = fall * 0.45, hy2:Number = -fall;
					gr.lineStyle(4, m.col, 0.35);
					gr.moveTo(hx + TS * 1.4, hy2 - TS * 3.2); gr.lineTo(hx, hy2);
					gr.lineStyle(2, 0xffffff, 0.8);
					gr.moveTo(hx + TS * 0.9, hy2 - TS * 2.1); gr.lineTo(hx, hy2);
					gr.lineStyle();
					gr.beginFill(0xffffff, 0.95);
					gr.drawCircle(hx, hy2, 3 + f * 2);
					gr.endFill();
					gr.beginFill(m.col, 0.5);
					gr.drawCircle(hx, hy2, 6 + f * 3);
					gr.endFill();
					markMtx.tx = sx; markMtx.ty = sy + TS * 0.3;
					canvas.draw(markShape, markMtx);
					continue;
				}
				if (m.style == "brand") {
					// a blood brand: a ring of blood round its carrier, beating faster as it nears bursting,
					// and the sigil over their head
					var beat:Number = 0.5 + 0.5 * Math.sin(time * (6 + f * 14));
					gr.lineStyle(3, m.col, 0.55 + beat * 0.45);
					gr.beginFill(m.col, 0.06 + f * 0.16);
					gr.drawEllipse(-rx, -ry, rx * 2, ry * 2);
					gr.endFill();
					gr.lineStyle(1, 0xffd0d8, 0.5);
					gr.drawEllipse(-rx * (1 - f), -ry * (1 - f), rx * 2 * (1 - f), ry * 2 * (1 - f));
					for (var bk:int = 0; bk < 8; bk++) {
						var ba:Number = bk * Math.PI / 4 + time * 0.8;
						gr.lineStyle(2, m.col, 0.8);
						gr.moveTo(Math.cos(ba) * rx * 0.88, Math.sin(ba) * ry * 0.88);
						gr.lineTo(Math.cos(ba) * rx * 1.06, Math.sin(ba) * ry * 1.06);
					}
					// the sigil: a diamond with a drop in it, above their head
					var hy:Number = -TS * 1.9 - ry * 0;
					gr.lineStyle(2, 0xffe0e0, 0.9);
					gr.beginFill(m.col, 0.7 + beat * 0.3);
					gr.moveTo(0, hy - 9); gr.lineTo(7, hy); gr.lineTo(0, hy + 9); gr.lineTo(-7, hy); gr.lineTo(0, hy - 9);
					gr.endFill();
					gr.lineStyle();
					gr.beginFill(0x3a0008, 0.9);
					gr.drawCircle(0, hy + 1.5, 2.5);
					gr.endFill();
					markMtx.tx = sx; markMtx.ty = sy + TS * 0.3;
					canvas.draw(markShape, markMtx);
					continue;
				}
				if (m.style == "rune") {
					// a war-cry circle: two rings, turning spokes and runes, brighter as it's about to go
					var rot:Number = time * 1.4;
					gr.lineStyle(3, m.col, 0.6 + f * 0.4);
					gr.beginFill(m.col, 0.08 + f * 0.18);
					gr.drawEllipse(-rx, -ry, rx * 2, ry * 2);
					gr.endFill();
					gr.lineStyle(2, m.col, 0.7);
					gr.drawEllipse(-rx * 0.74, -ry * 0.74, rx * 1.48, ry * 1.48);
					for (var rn:int = 0; rn < 12; rn++) {
						var ra:Number = rot + rn * Math.PI / 6;
						gr.lineStyle(2, rn % 3 == 0 ? 0xffe0d0 : m.col, 0.8);
						gr.moveTo(Math.cos(ra) * rx * 0.74, Math.sin(ra) * ry * 0.74);
						gr.lineTo(Math.cos(ra) * rx, Math.sin(ra) * ry);
						var rb:Number = ra + Math.PI / 12;
						gr.drawRect(Math.cos(rb) * rx * 0.87 - 2, Math.sin(rb) * ry * 0.87 - 2, 4, 4);
					}
					// the inner star
					gr.lineStyle(2, m.col, 0.5 + f * 0.5);
					for (var sk3:int = 0; sk3 <= 5; sk3++) {
						var sa3:Number = -rot * 0.6 + sk3 * Math.PI * 4 / 5;
						if (sk3 == 0) gr.moveTo(Math.cos(sa3) * rx * 0.7, Math.sin(sa3) * ry * 0.7);
						else gr.lineTo(Math.cos(sa3) * rx * 0.7, Math.sin(sa3) * ry * 0.7);
					}
					gr.lineStyle();
					gr.beginFill(m.col, 0.2 + f * 0.25);
					gr.drawEllipse(-rx * f, -ry * f, rx * 2 * f, ry * 2 * f);
					gr.endFill();
					markMtx.tx = sx; markMtx.ty = sy + TS * 0.3;
					canvas.draw(markShape, markMtx);
					continue;
				}
				gr.lineStyle(2, m.col, 0.9);
				gr.beginFill(m.col, 0.12);
				gr.drawEllipse(-rx, -ry, rx * 2, ry * 2);
				gr.endFill();
				gr.lineStyle();
				gr.beginFill(m.col, 0.25 + f * 0.25);
				gr.drawEllipse(-rx * f, -ry * f, rx * 2 * f, ry * 2 * f);
				gr.endFill();
				markMtx.tx = sx; markMtx.ty = sy + TS * 0.3;
				canvas.draw(markShape, markMtx);
			}
		}

		/** A Cloak of Mirrors' mirror image: {x, y, t}, or null. */
		public var decoy:Object = null;
		public function addDecoy(x:Number, y:Number, secs:Number):void {
			decoy = {x: x, y: y, t: secs};
			sync.decoy(x, y, secs);
			burst(x, y, 0xc0a0ff, 16);
		}
		private function updateDecoy(dt:Number):void {
			if (!decoy) return;
			decoy.t -= dt;
			if (decoy.t <= 0) { burst(decoy.x, decoy.y, 0xc0a0ff, 10); decoy = null; return; }
			if (opt("parts") && parts.length < 400 && Math.random() < 0.6)
				parts.push(new Particle(decoy.x + (Math.random() - 0.5) * 0.6, decoy.y - 0.3 - Math.random() * 0.6, 0, -0.6, 0.4, Sprites.glow(Math.random() < 0.5 ? 0xc0a0ff : 0xffffff)));
		}

		/** The nearest player a monster can see (others count online). */
		public function aggroTarget(e:Enemy):Object {
			var best:Object = null, bd:Number = 1e9;
			if (player.hp > 0 && player.invisT <= 0 && !world.isSafe(player.x, player.y) && dyingT <= 0) {
				bd = (player.x - e.x) * (player.x - e.x) + (player.y - e.y) * (player.y - e.y);
				best = player;
			}
			// a Cloak of Mirrors' decoy draws their fire while it lasts
			if (decoy && decoy.t > 0) {
				var dd:Number = (decoy.x - e.x) * (decoy.x - e.x) + (decoy.y - e.y) * (decoy.y - e.y);
				if (dd < bd + 9) { bd = dd; best = decoy; }
			}
			if (net.online) for each (var rp:RemotePlayer in net.players) {
				if (world.isSafe(rp.x, rp.y)) continue;
				var d:Number = (rp.x - e.x) * (rp.x - e.x) + (rp.y - e.y) * (rp.y - e.y);
				if (d < bd) { bd = d; best = rp; }
			}
			return best;
		}

		private function updateSpawns(dt:Number):void {
			spawnT -= dt;
			if (spawnT > 0) return;
			spawnT = 0.6;
			var spots:Array = playerSpots();
			// monsters too far from everyone despawn
			for (var i:int = enemies.length - 1; i >= 0; i--) {
				var e:Enemy = enemies[i];
				if (e.isBoss || e.def.prop) continue;
				var keep:Boolean = false;
				for each (var sp:Object in spots) {
					var ddx:Number = e.x - sp.x, ddy:Number = e.y - sp.y;
					if (ddx * ddx + ddy * ddy < 34 * 34) { keep = true; break; }
				}
				if (!keep) removeEnemyAt(i);
			}
			updateSites(spots);
			// top up around one player at a time
			var who:Object = spots[int(Math.random() * spots.length)];
			if (world.isSafe(who.x, who.y)) who = player;
			var near:int = 0;
			for each (e in enemies) {
				var dx:Number = e.x - who.x, dy:Number = e.y - who.y;
				if (dx * dx + dy * dy < 24 * 24) near++;
			}
			// fewer monsters near the shore so new characters aren't swarmed
			var pz:int = world.zoneAt(who.x, who.y);
			var cap:int = pz == 0 ? 8 : pz == 1 ? 11 : pz == 2 ? 13 : pz == 3 ? 14 : MAX_ENEMIES_NEAR;
			if (near >= cap) return;
			for (var tries:int = 0; tries < 6; tries++) {
				var a:Number = Math.random() * Math.PI * 2;
				var r:Number = 14 + Math.random() * 8;
				var sx:Number = who.x + Math.cos(a) * r;
				var sy:Number = who.y + Math.sin(a) * r;
				var z:int = world.zoneAt(sx, sy);
				if (z < 0 || z > World.GOD_ZONE || !world.canStand(sx, sy, 0.4, true)) continue;
				// sometimes a little pile of crates instead of monsters
				if (z >= World.LOW_ZONE && Math.random() < 0.1) {
					for (var cr:int = 1 + int(Math.random() * 3); cr > 0; cr--) {
						var crx:Number = sx + Math.random() * 3 - 1.5, cry:Number = sy + Math.random() * 3 - 1.5;
						if (world.canStand(crx, cry, 0.45, true)) spawnEnemy("crate", crx, cry, z);
					}
					return;
				}
				var list:Array = Data.ZONE_SPAWNS[z];
				var id:String = list[int(Math.random() * list.length)];
				// small packs near the shore, bigger ones inland
				var count:int = 1 + int(Math.random() * (z <= 1 ? 2 : z == World.GOD_ZONE ? 2 : 3));
				for (var k:int = 0; k < count; k++) {
					var ox:Number = sx + Math.random() * 2 - 1, oy:Number = sy + Math.random() * 2 - 1;
					if (!world.canStand(ox, oy, 0.4, true)) continue;
					var ne:Enemy = spawnEnemy(id, ox, oy, z);
					// now and then a monster spawns as an elite with a special trait
					if (ne && z >= World.LOW_ZONE && Math.random() < 0.035) makeElite(ne);
				}
				return;
			}
		}

		/**
		 * Realm landmarks (host only): a player coming near an uncleared site
		 * wakes its leader and band; if they all wander off unbeaten (everyone
		 * left), the site resets for the next visitor.
		 */
		private function updateSites(spots:Array):void {
			for each (var s:Object in world.sites) {
				if (s.cleared) continue;
				var nearby:Boolean = false;
				for each (var sp:Object in spots) {
					var dx:Number = sp.x - s.x, dy:Number = sp.y - s.y, rr:Number = s.r + 12;
					if (dx * dx + dy * dy < rr * rr) { nearby = true; break; }
				}
				// the band is tied to its leader, wherever the leader has chased you
				var alive:Boolean = s.leader && !s.leader.dead && enemies.indexOf(s.leader) >= 0;
				if (s.active && !alive) {
					// the leader wandered off and despawned: the site rests before its band returns
					s.active = false;
					s.leader = null;
					s.retryAt = time + 90;
				}
				if (s.active || !nearby || time < (s.retryAt || 0)) continue;
				// another player's game may already be running this site's band
				if (siteLeader(s)) continue;
				// never pile a band on top of an already crowded spot
				if (enemiesNear(s.x, s.y, 20) > 18) continue;
				var leader:Enemy = spawnEnemy(s.boss, s.x, s.y, s.zone);
				if (!leader) continue;
				s.active = true;
				s.leader = leader;
				leader.site = s;
				var extra:int = Math.min(3, Math.max(0, spots.length - 1));
				for (var k:int = 0; k < s.n + extra; k++) {
					var a:Number = k * Math.PI * 2 / (s.n + extra) + Math.random() * 0.4;
					var d:Number = 2 + Math.random() * (s.r - 3);
					var gd:Enemy = spawnEnemy(s.guards[k % s.guards.length], s.x + Math.cos(a) * d, s.y + Math.sin(a) * d, s.zone);
					if (gd) gd.site = s;
				}
			}
		}

		private function enemiesNear(x:Number, y:Number, r:Number):int {
			var n:int = 0;
			for each (var e:Enemy in enemies) {
				if (e.dead) continue;
				var dx:Number = e.x - x, dy:Number = e.y - y;
				if (dx * dx + dy * dy < r * r) n++;
			}
			return n;
		}

		/** The living leader of a landmark, or null. */
		private function siteLeader(s:Object):Enemy {
			for each (var e:Enemy in enemies) {
				if (e.dead || e.defId != s.boss) continue;
				var dx:Number = e.x - s.x, dy:Number = e.y - s.y, rr:Number = s.r + 14;
				if (dx * dx + dy * dy < rr * rr) return e;
			}
			return null;
		}

		/** A landmark's leader died: the site is cleared for everyone in the realm. */
		private function siteCleared(e:Enemy, mine:Boolean):Array {
			if (world.kind != "realm") return null;
			for each (var s:Object in world.sites) {
				if (s.cleared || e.defId != s.boss) continue;
				// the host knows its leader; other players' games go by where it fell
				if (e.site != s) {
					if (e.site) continue;
					var dx:Number = e.x - s.x, dy:Number = e.y - s.y, rr:Number = s.r + 30;
					if (dx * dx + dy * dy >= rr * rr) continue;
				}
				s.cleared = true;
				s.active = false;
				var done:int = 0;
				for each (var o:Object in world.sites) if (o.cleared) done++;
				showBanner(s.name + " cleared!", s.color, 3);
				if ((player.x - s.x) * (player.x - s.x) + (player.y - s.y) * (player.y - s.y) < (s.r + 20) * (s.r + 20)) guideEvent("landmark");
				msg(s.name + " cleared! [" + done + "/" + world.sites.length + " landmarks in " + world.name + "]", s.color);
				ring(s.x, s.y, s.color, 30);
				// the leader's hoard: an extra roll of loot and some gold for whoever helped
				if (!mine) return null;
				addGold(25 + s.zone * 25);
				world.eventT -= 8; // clearing landmarks stirs the overlord
				return Data.rollLoot(e.def, Math.max(0, Math.min(World.GOD_ZONE, e.zone)), player.cls, player.frt);
			}
			return null;
		}

		public function spawnEnemy(id:String, x:Number, y:Number, zone:int):Enemy {
			if (!world.canStand(x, y, 0.35, true)) return null;
			var e:Enemy = new Enemy(id, x, y, zone);
			enemies.push(e);
			return e;
		}


		/** The realm's event bosses still alive (up to Data.MAX_EVENTS at once). */
		public function liveEvents():Array {
			var out:Array = [];
			if (world.kind != "realm") return out;
			for each (var e:Enemy in enemies) if (e.eventBoss && !e.dead) out.push(e);
			return out;
		}

		/** Another live event boss to take the boss slot when one falls (null if none). */
		private function otherEvent(gone:Enemy):Enemy {
			for each (var e:Enemy in liveEvents()) if (e != gone) return e;
			return null;
		}

		/** The boss the health panel and quest arrow follow: the nearest living boss, else the area boss. */
		private function focusBoss():Enemy {
			var best:Enemy = null, bestD:Number = 26 * 26;
			for each (var e:Enemy in enemies) {
				if (e.dead || !e.isBoss) continue;
				var d:Number = (e.x - player.x) * (e.x - player.x) + (e.y - player.y) * (e.y - player.y);
				if (d < bestD) { bestD = d; best = e; }
			}
			return best || world.boss;
		}

		private var scaleT:Number = 0;

		/**
		 * Endgame bosses get +80% health for every extra player in the world
		 * (online), or +40% per simulated party member offline. Health only goes
		 * up, keeping the same percentage, so leaving mid-fight doesn't help.
		 */
		private function scaleBosses(dt:Number):void {
			scaleT -= dt;
			if (scaleT > 0) return;
			scaleT = 1;
			var n:Number = 1 + (net.online ? net.players.length : net.party.length * 0.5);
			var mult:Number = 1 + 0.8 * (n - 1);
			for each (var e:Enemy in enemies) {
				if (e.dead || !e.isBoss || !e.def.scales || e.remote || mult <= e.scaleMult + 0.01) continue;
				var frac:Number = e.hp / e.maxHp;
				e.maxHp = e.maxHp / e.scaleMult * mult;
				e.hp = frac * e.maxHp;
				e.scaleMult = mult;
				e.scalePlayers = n;
				sync.rescaled(e);
			}
		}

		private function aliveBosses():int {
			var n:int = 0;
			for each (var e:Enemy in enemies) if (!e.dead && e.isBoss) n++;
			return n;
		}

		/** The wards still standing round one boss (its own set piece; any, if it has none of its own). */
		private function wardsLeft(b:Enemy):int {
			var n:int = 0, pr:Enemy;
			if (b.props && b.props.length) {
				for each (pr in b.props) if (!pr.dead && pr.def.ward) n++;
				return n;
			}
			// (online the server keeps that list: count the wards in its arena)
			for each (pr in enemies) if (!pr.dead && pr.def.ward && (pr.x - b.x) * (pr.x - b.x) + (pr.y - b.y) * (pr.y - b.y) < 15 * 15) n++;
			return n;
		}

		private function aliveWith(flag:String):int {
			var n:int = 0;
			for each (var e:Enemy in enemies) if (!e.dead && e.def[flag]) n++;
			return n;
		}

		/** A guardian fell: open the seal (or the way to the Dark Elder) once all are dead. */
		private function guardianDown(e:Enemy):void {
			var left:int = aliveWith("guardian");
			showBanner(e.def.name + " has fallen!", Ui.GOLD, 3);
			if (left > 0) { msg(left + " guardian" + (left == 1 ? "" : "s") + " remain.", 0xffd75e); return; }
			var th:Object = world.theme;
			if (th && th.toElder) {
				addPortal(world, e.x, e.y + 2, "elder", 0, 0xc060ff);
				say(SOVEREIGN, "You dare slay my lieutenants? Come, then. Face me!");
				showBanner("The way to the Dark Elder is open!", 0xc060ff, 4);
				return;
			}
			for each (var s:Enemy in enemies) {
				if (s.dead || !s.def.sealed) continue;
				s.invuln = false;
				world.boss = s;
				showBanner(s.def.name + " awakens!", 0xff60c0, 4);
				say(s.def.name, "The seals are broken... now you face me!");
				shake(0.6, 8);
			}
		}

		/** One of the three kings fell: the survivors heal a little and hit harder. */
		private function kingDown(e:Enemy):void {
			showBanner(e.def.name + " has fallen!", Ui.GOLD, 3);
			for each (var k:Enemy in enemies) {
				if (k.dead || !k.def.trio) continue;
				k.dmgMult *= 1.25;
				k.hp = Math.min(k.maxHp, k.hp + k.maxHp * 0.15);
				burst(k.x, k.y, 0xff4040, 20);
				if (!world.boss || world.boss.dead) world.boss = k;
			}
			msg("The remaining kings grow stronger!", 0xff6040);
		}

		/** How many other heroes were in the realm when it closed (they come into its finale too). */
		private var finaleCompany:int = 0;

		/** The realm has closed: storm Azrakor's Citadel, then face him in his chamber. */
		private function enterCitadel():void {
			// each realm closes into one of several finales; online, everyone from the realm goes to the same one
			var fid:String = finaleFor(world);
			var seed:uint = net.online && world.seed ? ((world.seed * 2654435761) & 0x7fffffff) | 1 : 0;
			enterDungeon(Data.dungeonIndex(fid), seed);
			var lines:Object = {
				citadel: [SOVEREIGN, "You have slain my champions. Now come to my Citadel... if you can."],
				drowned_throne: ["Nerezza, the Tide Empress", "The realm sinks beneath my waves. Come, drown in my throne room."],
				clockwork_foundry: ["Gearmind Omega", "REALM DECOMMISSIONED. SURVIVORS WILL BE RECYCLED."],
				void_rift: ["Vael'thrax the Void Dragon", "The realm is torn open. Step into the rift, little ones."]
			};
			say(lines[fid][0], lines[fid][1]);
			// (a finale is the realm's last stand, built for a crowd: a hero who came alone should know they can leave)
			var others:int = finaleCompany;
			finaleCompany = 0;
			msg(others > 0 ? "The realm's finale: " + (others + 1) + " heroes here. Stay together!"
				: "The realm's finale is built for a group, and you're on your own. Press " + Keys.name(Keys.k("nexus")) + " any time to go back to the Nexus with full health.", 0xffb080);
		}

		public function bossPhase(phase:int, b:Enemy = null):void {
			if (!b) b = world.boss;
			var nm:String = b ? b.def.name : "The boss";
			var po:Object = b && b.def.phases ? b.def.phases[phase] : null;
			if (po && !(po is Array)) {
				// scripted phase: its own lines, banner and a shake
				if (po.say) say(nm, po.say);
				if (po.banner) showBanner(po.banner, b.def.col, 3);
				if (po.shield) { shake(0.4, 6); burst(b.x, b.y, b.def.col, 30); ring(b.x, b.y, b.def.col, 32); }
				if (po.shield || po.banner) Sfx.play(Sfx.voiceOf(b ? b.def : null), 0.7, 1.5);
				// the Dark Elder's chamber burns as he weakens (the server does the same)
				if (b.def.final) {
					// (every change so far, for anyone arriving mid-fight)
					var burnt:Array = [];
					for (var bk:int = 0; bk <= phase; bk++) burnt = burnt.concat(world.elderPhase(bk));
					if (burnt.length) {
						world.redrawTiles(burnt);
						shake(0.5, 6);
						showBanner(phase == 2 ? "The veins of the chamber ignite!" : "The edge of the chamber burns with void fire!", 0xb040ff, 3);
					}
				}
				if (!(b.def.final && phase == 2)) return;
			}
			if (phase == 1) say(nm, "You dare wound me? Feel my power!");
			else if (phase == 2 && b && b.def.final) {
				// the Dark Elder shields himself with four crystals
				say(nm, "Crystals of the Abyss, shield your master!");
				showBanner("The Dark Elder is immune! Destroy the crystals!", 0xff4080, 4);
				shake(0.5, 7);
				// online the server raises them (and keeps him immune); offline, or hosting, we do
				if (!net.online || sync.hostKey == world.key) {
					b.invuln = true;
					for each (var cp:Array in Data.ELDER_CRYSTALS) {
						var c:Enemy = spawnEnemy("elder_crystal", b.homeX + cp[0], b.homeY + 7 + cp[1], World.ARENA_ZONE);
						if (c) burst(c.x, c.y, 0xff4080, 20);
					}
					if (crystalsLeft() == 0) b.invuln = false;
				}
				tip("crystals", "While the Elder Crystals stand, the Dark Elder takes no damage.");
			}
			else if (phase == 2) say(nm, "ENOUGH! I will end you!");
		}

		private function crystalsLeft():int {
			var n:int = 0;
			for each (var e:Enemy in enemies) if (!e.dead && e.def.crystal) n++;
			return n;
		}

		private function die():void {
			var p:Player = player;
			// an Abyss run's hero is borrowed: falling ends the run, not the hero
			if (runSnap) {
				burst(p.x, p.y, 0xa040ff, 30);
				Sfx.play("hurt", 1);
				endRun(true);
				nexusNow();
				return;
			}
			if (sandbox) {
				showBanner("Defeated! Restarting the fight...", 0xff6060, 2.5);
				burst(p.x, p.y, 0xd02020, 30);
				restartSandbox();
				return;
			}
			dyingT = DYING_TIME;
			burst(p.x, p.y, 0xd02020, 30);
			ring(p.x, p.y, 0xffffff, 20);
			Sfx.play("hurt", 1);
			shake(0.5, 8);
			var save:Object = Save.data;
			var base:int = p.fame;
			var first:Boolean = !save.bestLevel || !save.bestLevel[p.cls.id];
			var bonuses:Array = Data.fameBonuses(p, first);
			var pct:int = 0;
			for each (var fb:Object in bonuses) { fb.fame = int(base * fb.pct / 100); pct += fb.pct; }
			var fame:int = base + int(base * pct / 100);
			var best:Boolean = fame > (save.bestFame || 0);
			if (best) save.bestFame = fame;
			save.deaths = (save.deaths || 0) + 1;
			save.fame = (save.fame || 0) + fame;
			if (!save.bestLevel) save.bestLevel = {};
			if (p.level > (save.bestLevel[p.cls.id] || 0)) save.bestLevel[p.cls.id] = p.level;
			Save.removeChar(p.id);
			// the graveyard keeps the 30 most recent fallen heroes
			if (!(save.graves is Array)) save.graves = [];
			var now:Date = new Date();
			save.graves.unshift({name: p.name, cls: p.cls.id, skin: p.skin, level: p.level, fame: fame, kills: p.kills,
				killer: p.lastHitBy || "the Realm", date: now.fullYear + "-" + (now.month + 1) + "-" + now.date});
			if (save.graves.length > 30) save.graves.length = 30;
			Save.flush();
			// (the server hears at once that this hero fell)
			if (net.online) Online.sendSave();
			deathInfo = {
				name: p.name, cls: p.cls.name, clsId: p.cls.id, level: p.level, fame: fame, best: best, baseFame: base, bonuses: bonuses,
				kills: p.kills, bosses: p.bossKills, killer: p.lastHitBy || "the Realm", time: time,
				killedWith: p.lastHitWith, recap: p.recap(time),
				// new players get some words of comfort and advice
				newbie: p.level < 10 || int(save.deaths || 0) <= 3
			};
		}

		// ------------------------------------------------------------- welcome and news
		private var noticePanel:Sprite;

		/** The first time on this account: a welcome. After an update: what's new (each once). */
		private function showNewsOnce():void {
			var news:Object = Data.NEWS[0];
			if (!Save.data.welcomed) {
				Save.data.welcomed = true;
				Save.data.newsSeen = news.id;
				Save.flush();
				notice("Welcome to Eldmere!",
					"Eldmere is a bullet-hell adventure: dodge everything, loot the bosses, and try not to die (heroes that fall are gone, but your account keeps its gold, fame, vault and unlocks).\n\n" +
					"<b>Start here:</b> the <font color='#ffd75e'>Getting Started</font> list (top left) walks you through your first steps.\n" +
					"<b>Find your way:</b> the signposts by the entrance point to everything in the Nexus.\n" +
					"<b>Controls:</b> WASD to move, the mouse to aim and shoot, SPACE for your ability, F and G for potions, R to come back here.\n" +
					"<b>Stuck?</b> Press K for the Wiki: bosses, loot and a guide to how everything works.", 0x80ff80);
			} else if (Save.data.newsSeen != news.id) {
				Save.data.newsSeen = news.id;
				Save.flush();
				notice(news.title, "\u2022 " + news.lines.join("\n\u2022 "), Ui.GOLD);
			}
		}

		/** A small window with a title, some text and a button to close it. */
		private function notice(title:String, html:String, col:uint):void {
			if (noticePanel && noticePanel.parent) noticePanel.parent.removeChild(noticePanel);
			var sp:Sprite = new Sprite();
			var w:int = 560;
			var t:Sprite = Ui.heading(title, 22, col, w);
			t.y = 14;
			sp.addChild(t);
			var body:TextField = Ui.text(14, 0xdddddd, false, "left", w - 40);
			body.htmlText = html;
			body.x = 20; body.y = 54;
			sp.addChild(body);
			var h:int = body.y + body.height + 64;
			var ok:Sprite = Ui.button("Got it", 140, 34, function():void { if (sp.parent) sp.parent.removeChild(sp); refocus(); }, 15);
			ok.x = (w - 140) / 2; ok.y = h - 48;
			sp.addChild(ok);
			Ui.panel(sp.graphics, 0, 0, w, h, 0x1c1c24, col, 0.97);
			sp.x = int((VIEW_W - w) / 2); sp.y = int((Ui.H - h) / 2) - 20;
			addChild(sp);
			noticePanel = sp;
		}

		/** The server's daily login reward arrived: a banner and the new totals. */
		public function dailyReward(m:Object):void {
			addGold(int(m.addGold));
			if (m.addOnrane) addOnrane(int(m.addOnrane));
			saveCharacter();
			Save.flush();
			showBanner("Daily reward: day " + m.streak + "!", Ui.GOLD, 3.5);
			msg("Day " + m.streak + " in a row: +" + Ui.commas(m.addGold) + " gold" + (m.addOnrane ? " and +" + m.addOnrane + " Aether" : "") +
				". Come back tomorrow for " + (m.streak >= 7 ? "the next week's rewards" : "day " + (m.streak + 1)) + ".", Ui.GOLD);
			Sfx.play("coin");
			refreshStation();
		}

		// ------------------------------------------------------------- actions
		public function addShot(s:Projectile):void {
			shots.push(s);
		}

		public function stunAround(x:Number, y:Number, radius:Number, secs:Number):int {
			var n:int = 0;
			for each (var e:Enemy in enemies) {
				var dx:Number = e.x - x, dy:Number = e.y - y;
				if (dx * dx + dy * dy < radius * radius) {
					if (!e.stun(secs)) continue;
					if (e.remote) sync.hit(e, 0, 0, secs);
					n++;
				}
			}
			return n;
		}

		/** R key / temple button: return to the Nexus (full heal). */
		public function nexus():void {
			if (sandbox) { restartSandbox(); return; }
			travel(nexusNow);
		}

		/** The vault key: straight to your vault, through the Nexus when you're out in the world. */
		public function goVault():void {
			if (sandbox || world == vaultWorld) return;
			if (inNexus) { travel(enterVault); return; }
			travel(function():void {
				nexusNow();
				// (an Abyss run's hero never reaches the vault: the run ends in the Nexus first)
				if (!inRun) enterVault();
			});
		}

		public function nexusNow():void {
			var wasNexus:Boolean = inNexus;
			switchWorld(nexusWorld, nexusWorld.spawnX, nexusWorld.spawnY);
			player.hp = player.maxHp;
			player.mp = player.maxMp;
			player.pt = player.maxPt;
			for (var sk:String in player.status) player.status[sk] = 0;
			saveCharacter();
			if (!wasNexus) showBanner("Nexus", 0xffffff, 2);
			msg("You return to the Nexus. HP and MP restored.", 0xffffff);
		}

		public function slotClick(kind:String, idx:int, shift:Boolean):void {
			if (tradeWin) { msg("Finish or cancel the trade first.", 0xff8080); return; }
			var p:Player = player;
			var item:Object;
			if (kind == "bag") {
				if (!nearBag || idx >= nearBag.items.length) return;
				item = nearBag.items[idx];
				// potions can be drunk straight from the bag: shift+click, or a plain click when your inventory is full
				var drinkable:Boolean = item.kind == "stat" || item.kind == "hp" || item.kind == "mp";
				if (drinkable && (shift || (p.freeSlot() < 0 && item.kind == "stat"))) {
					var drank:Boolean = item.kind == "stat" ? p.drinkStat(item.sub, this) : item.kind == "hp" ? p.drinkHp(this, true) : p.drinkMp(this, true);
					if (drank) {
						nearBag.items.splice(idx, 1);
						nearBag.refresh();
						if (nearBag.vault) saveVault();
						saveCharacter();
					}
					return;
				}
				if (item.kind == "material") tip("sor", "Star Shard: bring it with a Legendary and " + Data.STARFORGE_AETHER + " Aether to the Starforge to make it Starforged.");
				if (item.kind == "hp" && p.hpPots < Player.MAX_POTS) { p.hpPots++; hud.flyItem(item, idx, "hp"); }
				else if (item.kind == "mp" && p.mpPots < Player.MAX_POTS) { p.mpPots++; hud.flyItem(item, idx, "mp"); }
				else {
					var slot:int = p.freeSlot();
					if (slot < 0) { msg("Inventory full! Drag an item onto the ground to drop it.", 0xff8080); return; }
					p.inv[slot] = item;
					hud.flyItem(item, idx, slot);
				}
				nearBag.items.splice(idx, 1);
				nearBag.refresh();
				if (nearBag.vault) saveVault();
				else guideEvent("loot");
			} else if (kind == "inv") {
				item = p.inv[idx];
				if (!item) return;
				if (shift && item.locked) { msg(item.name + " is locked. Right-click it (or Ctrl+click) to unlock it first.", 0xffd75e); return; }
				if (shift && nearMarket && (shopWaiting || net.shopRequest({t: "sell", slot: idx}))) {
					// online the server buys it (and pays the gold); one sale at a time
					shopWaiting = true;
				} else if (shift && nearMarket) {
					var value:int = Data.sellValue(item);
					p.inv[idx] = null;
					addGold(value);
					Save.flush();
					msg("Sold " + item.name + " for " + value + " gold.", Ui.GOLD);
					Sfx.play("coin");
					refreshStation();
				} else if (shift) {
					p.inv[idx] = null;
					dropAtPlayer(item);
				} else {
					p.useItem(idx, this);
				}
			} else if (kind == "pot") {
				if (idx == 0) p.drinkHp(this); else p.drinkMp(this);
			} else if (EQUIP_KINDS.indexOf(kind) >= 0) {
				// click an equipped item to take it off
				item = p[kind];
				if (!item) return;
				var free:int = p.freeSlot();
				if (free < 0) { msg("Your inventory is full.", 0xff8080); return; }
				p[kind] = null;
				p.inv[free] = item;
				p.hp = Math.min(p.hp, p.maxHp);
				p.mp = Math.min(p.mp, p.maxMp);
				msg("Unequipped " + item.name + ".", 0xcccccc);
				saveCharacter();
			}
		}

		// ------------------------------------------------------------- drag and drop
		private static const EQUIP_KINDS:Array = ["weapon", "ability", "armor", "ring"];

		private function itemAt(kind:String, idx:int):Object {
			var p:Player = player;
			if (kind == "inv") return p.inv[idx];
			if (kind == "bag") return nearBag && idx < nearBag.items.length ? nearBag.items[idx] : null;
			if (EQUIP_KINDS.indexOf(kind) >= 0) return p[kind];
			return null;
		}

		/** Drag an item onto the ground (the game view) to drop it, RotMG style. */
		/** Locks or unlocks gear (right-click or Ctrl+click): locked items can't be sold, listed, traded or dropped. */
		public function toggleLock(kind:String, idx:int):void {
			var item:Object = itemAt(kind, idx);
			if (!item || kind == "bag" || kind == "pot") return;
			if (item.locked) delete item.locked; else item.locked = true;
			msg(item.locked ? "Locked " + item.name + ": it can't be sold, listed, traded or dropped." : "Unlocked " + item.name + ".", item.locked ? 0xffd75e : 0xaaaaaa);
			Sfx.play("click", 0.6);
			hud.refresh();
			saveCharacter();
		}

		public function dragToGround(kind:String, idx:int):void {
			if (tradeWin) { msg("Finish or cancel the trade first.", 0xff8080); return; }
			var item:Object = itemAt(kind, idx);
			if (!item) return;
			if (item.locked && !(nearBag && nearBag.vault)) { msg(item.name + " is locked, so it can't be dropped. Right-click it (or Ctrl+click) to unlock it.", 0xffd75e); return; }
			if (isTester && !(nearBag && nearBag.vault)) { msg("Testers can't drop items: what the admin menu makes stays with you.", 0x80e0a0); return; }
			if (kind == "inv") {
				player.inv[idx] = null;
				dropAtPlayer(item);
				if (!nearBag || !nearBag.vault) msg("Dropped " + item.name + ".", 0xcccccc);
				Sfx.play("loot", 0.4);
			} else if (EQUIP_KINDS.indexOf(kind) >= 0) {
				msg("Drag your " + kind + " into your inventory first to drop it.", 0xff8080);
			}
		}

		/** Drag an item from one slot to another: move, swap, equip or put in a bag. */
		public function dragToSlot(sk:String, si:int, dk:String, di:int):void {
			if (tradeWin) { msg("Finish or cancel the trade first.", 0xff8080); return; }
			var p:Player = player;
			var item:Object = itemAt(sk, si);
			if (!item || (sk == dk && si == di)) return;
			var target:Object;
			if (sk == "inv" && dk == "inv") {
				p.inv[si] = p.inv[di];
				p.inv[di] = item;
			} else if (sk == "inv" && EQUIP_KINDS.indexOf(dk) >= 0) {
				if (item.kind != dk) { msg("That doesn't go in your " + dk + " slot.", 0xff8080); return; }
				p.useItem(si, this);
			} else if (EQUIP_KINDS.indexOf(sk) >= 0 && dk == "inv") {
				target = p.inv[di];
				if (!target) {
					p[sk] = null;
					p.inv[di] = item;
					p.hp = Math.min(p.hp, p.maxHp);
					p.mp = Math.min(p.mp, p.maxMp);
				} else if (target.kind == sk) {
					p.useItem(di, this);
				} else {
					msg("Drop it on an empty slot or an item of the same kind.", 0xff8080);
					return;
				}
			} else if (sk == "bag" && dk == "inv") {
				target = p.inv[di];
				p.inv[di] = item;
				if (target) nearBag.items[si] = target;
				else nearBag.items.splice(si, 1);
				nearBag.refresh();
				if (nearBag.vault) saveVault();
			} else if (sk == "inv" && dk == "bag") {
				if (!nearBag) { dragToGround(sk, si); return; }
				if (item.locked && !nearBag.vault) { msg(item.name + " is locked, so it can't be dropped. Right-click it (or Ctrl+click) to unlock it.", 0xffd75e); return; }
				if (isTester && !nearBag.vault) { msg("Testers can't drop items: what the admin menu makes stays with you.", 0x80e0a0); return; }
				p.inv[si] = null;
				dropAtPlayer(item);
			} else {
				return;
			}
			Sfx.play("loot", 0.35);
		}

		private function dropAtPlayer(item:Object):void {
			if (nearBag && nearBag.items.length < LootBag.MAX) {
				nearBag.items.push(item);
				nearBag.refresh();
				if (nearBag.vault) { saveVault(); msg("Stored " + item.name + " in your vault.", Ui.GOLD); }
				else nearBag.life = 45;
			} else if (nearBag && nearBag.vault) {
				player.inv[player.inv.indexOf(null)] = item;
				msg("Your vault is full.", 0xff8080);
			} else {
				bags.push(new LootBag(player.x, player.y, [item]));
			}
		}

		// ------------------------------------------------------------- nexus stations

		private function openStationPanel(st:Object):void {
			if (st.kind == "deco") return;
			// the Guild Hall's stations each open their own page of it
			if (st.mode) { hallMode = st.mode; if (net && net.online) Online.send({t: "ghView"}); }
			if (st.kind == "groupstore" && net && net.online) Online.send({t: "gsView"});
			openStation = st;
			var why:String = STATION_TIPS[st.kind];
			if (why) tip("st_" + st.kind, why);
			refreshStation();
		}

		/** What each Nexus station is for, told the first time you open it. */
		private static const STATION_TIPS:Object = {
			keys: "The Key Merchant sells dungeon keys (a portal right where you stand), potions and Star Shards, for gold.",
			forge: "The Starforge turns a Legendary into its Starforged self (with a Star Shard and Aether).",
			market: "The Marketplace: buy what other players list, and sell your own items for gold. Sales wait for you even when you're offline. Shift-click an item here to sell it to the merchant.",
			quests: "The Quest Board: three daily quests and a weekly one, for gold and Aether. The server counts your progress; claim rewards here.",
			pets: "The Pet Yard: hatch a pet that follows you, heals you and shoots monsters. Feed it gold to level it up.",
			skins: "The Fame Store: spend account fame (earned when heroes die) on skins, dyes, titles and pet skins.",
			raids: "The Raid Table: use a raid key to open a raid, boss fights one after another for a group. The Starfall Vault changes every week.",
			vaultkeeper: "The Vault Keeper sells more vault chests. Your vault is shared by all your heroes of this mode (Regular, Ironman, Hardcore and Group Ironman heroes each have their own).",
			guildhall: "Your guild's shared bank, its weekly goals (finish all three for a new banner), its banners and the guild ranking.",
			groupstore: "Group Storage: shared by every Group Ironman hero in your group. Make a group with /group create Name, then /group invite friends.",
			abyssshop: "The Abyss Shop: spend the Abyss Points you earn clearing waves in the Endless Abyss (its portal is right here)."
		};

		private function closeStation():void {
			openStation = null;
			releaseArmed = false;
			if (stationPanel) {
				stationPanel.visible = false;
				stationPanel.removeChildren();
			}
		}

		/** Rebuilds the open station's panel (after buying / forging). */
		public function refreshStation():void {
			if (marketWin) marketWin.refresh();
			if (petWin) petWin.refresh();
			if (!openStation || !stationPanel) return;
			var sp:Sprite = stationPanel;
			sp.removeChildren();
			sp.graphics.clear();
			var w:int = 440, y:int = 10;
			var title:Sprite = Ui.heading({keys: "Key Merchant", forge: "Starforge", market: "Marketplace", quests: showAch ? "Achievements" : "Quests", pets: "Pet Yard", skins: "Fame Store", raids: "Raid Table", vaultkeeper: "Vault Keeper", guildhall: "Guild Hall", groupstore: "Group Storage", abyssshop: "Abyss Shop"}[openStation.kind],
				21, {keys: 0x80d0ff, forge: 0xc080ff, market: 0x6fe08f, quests: 0xf0d080, pets: 0x60c0ff, skins: 0xff9a2e, raids: 0xff3050, vaultkeeper: Ui.GOLD, guildhall: 0x80ff80, groupstore: 0x7fd8a8, abyssshop: 0xd080ff}[openStation.kind], w);
			title.y = y;
			sp.addChild(title);
			y += 32;
			var info:TextField = Ui.text(13, 0xcccccc, false, "center", w - 20, true);
			info.x = 10;
			sp.addChild(info);
			var i:int;
			if (openStation.kind == "forge") {
				// the Starforge: a Legendary + a Star Shard + Aether = its Starforged self (no more rerolls or Anvil)
				var sors:int = 0;
				for each (var it:Object in player.inv) if (it && it.kind == "material") sors++;
				info.htmlText = "<font color='" + Ui.hex(Data.RARITY_COLORS.sf) + "'><b>Starforge</b></font> a <font color='" + Ui.hex(Data.RARITY_COLORS.lg) + "'><b>Legendary</b></font>: " +
					"the item + 1 Star Shard + " + Data.STARFORGE_AETHER + " Aether.\nIt keeps its name, look and special, and rises to the top of its slot: weapons to the same damage, " +
					"abilities to " + Uniques.SF_POWER + "x power, armour and rings to the same stats (and they gain a passive of their own).\n" +
					"Star Shards come only from the last boss of a multi-boss dungeon.\nYou have <b>" + sors + "</b> Star Shard" + (sors == 1 ? "" : "s") + " and <b>" + onrane + "</b> Aether. Click an item to Starforge it.";
				info.y = y;
				y += info.height + 8;
				var n:int = 0;
				for (i = 0; i < player.inv.length; i++) {
					var item:Object = player.inv[i];
					if (!Uniques.canStarforge(item)) continue;
					sp.addChild(itemButton(item, 20 + (n % 8) * 52, y + int(n / 8) * 52, forgeFn(i)));
					n++;
				}
				if (n == 0) {
					var none:TextField = Ui.text(13, 0x888888, false, "center", w - 20);
					none.x = 10; none.y = y + 10;
					none.text = "No Legendaries in your inventory.";
					sp.addChild(none);
					y += 56;
				} else y += (int((n - 1) / 8) + 1) * 52 + 4;
			} else if (openStation.kind == "raids") {
				info.htmlText = "Use a raid key to open a raid portal here in the Nexus. Raids are boss fights one after another (the Starfall Vault is a trial: four sealed chambers joined only by portals, Astraeon last, the hardest fight in the game), best with friends, " +
					"and raid bosses drop their own unique items. Keys drop rarely from bosses: realm events, dungeon bosses and, most often, the Dark Elder. " +
					"<font color='#ffb040'><b>Heroic</b></font> (two keys): tougher bosses and better loot. The first clear of each raid each week, on each difficulty, " +
					"gives a bonus roll from its final boss, and the fastest clears go on the raid's weekly board." +
					"\n<font color='#ff9a9a'><b>One raid at a time:</b></font> while a raid's portal is open, or anyone is still fighting in one, no other raid can open." +
					(raidBusyText ? "\n<font color='#ff6060'><b>Right now:</b> " + Ui.esc(raidBusyText) + "</font>" : "");
				info.y = y;
				y += info.height + 10;
				for (i = 0; i < Bosses.RAIDS.length; i++) {
					var rd:Object = Bosses.RAIDS[i];
					var rt:TextField = Ui.text(14, rd.color, true, "left", w - 212, true);
					rt.htmlText = rd.name + "\n<font size='11' color='#aaaaaa'>" + raidBossNames(rd) + "</font>" +
						(rd.heroicDesc ? "\n<font size='11' color='#ffb040'>Heroic: " + rd.heroicDesc + "</font>" : "");
					rt.x = 16; rt.y = y;
					sp.addChild(rt);
					var keys:int = keyCount(i);
					if (keys > 0) {
						var rb:Sprite = Ui.button("Use Key (" + keys + ")", 170, 32, raidFn(i), 13);
						rb.x = w - 186; rb.y = y + 2;
						sp.addChild(rb);
						// Heroic: two keys, tougher bosses, better loot
						var hb:Sprite = Ui.button("Heroic (2 keys)", 170, 26, raidFn(i, true), 12);
						hb.x = w - 186; hb.y = y + 38;
						hb.alpha = keys >= 2 ? 1 : 0.45;
						sp.addChild(hb);
					} else {
						var nk:TextField = Ui.text(12, 0x888888, false, "center", 170);
						nk.text = "Needs a key";
						nk.x = w - 186; nk.y = y + 9;
						sp.addChild(nk);
					}
					y += Math.max(keys > 0 ? 70 : 46, rt.height + 8);
				}
			} else if (openStation.kind == "abyssshop") {
				info.htmlText = "Abyss Points come from clearing waves in the Endless Abyss: the deeper the wave, the more it pays (boss waves pay a bonus). " +
					"You have <font color='#d080ff'><b>" + Ui.commas(abyssPts) + "</b></font> Abyss Points.";
				info.y = y;
				y += info.height + 8;
				for each (var ae:Object in Data.ABYSS_SHOP) {
					var an:TextField = Ui.text(14, 0xffffff, true, "left", 300, true);
					an.htmlText = ae.name + "<font size='12' color='#999999'>  " + ae.desc + "</font>";
					an.x = 14; an.y = y + 6;
					sp.addChild(an);
					var ab:Sprite = Ui.button(Ui.commas(ae.price) + " points", 120, 28, abyssBuyFn(ae.id), 13);
					ab.x = w - 134; ab.y = y;
					if (abyssPts < ae.price) ab.alpha = 0.5;
					sp.addChild(ab);
					y += 34;
				}
			} else if (openStation.kind == "keys") {
				info.htmlText = "Dungeon keys open a portal to that dungeon right where you stand (30 seconds; friends can follow). " +
					"The harder the dungeon, the dearer the key. You have <font color='#ffd75e'><b>" + Ui.commas(gold) + "</b></font> gold.";
				info.y = y;
				y += info.height + 8;
				var order:Array = [];
				for (i = 0; i < Data.DUNGEONS.length; i++) if (Data.keyPrice(i) > 0) order.push(i);
				order.sort(function(a:int, b:int):int { return Data.keyPrice(a) - Data.keyPrice(b); });
				for (i = 0; i < order.length; i++) {
					var kd:Object = Data.DUNGEONS[order[i]];
					var kb:Sprite = keyButton(order[i], 205, 34);
					kb.x = 12 + (i % 2) * 211;
					kb.y = y + int(i / 2) * 40;
					sp.addChild(kb);
				}
				y += int((order.length + 1) / 2) * 40 + 4;
			} else if (openStation.kind == "vaultkeeper") {
				var full:Boolean = vaultChests >= VAULT_CHESTS;
				info.htmlText = "Your vault has <b>" + vaultChests + " of " + VAULT_CHESTS + "</b> chests (" + vaultChests * LootBag.MAX + " slots). " +
					"Items in the vault are shared by all your characters and are safe when a character dies." +
					(full ? "" : "\nThe next chest costs <b>" + nextChestCost() + "</b> gold. You have " + gold + ".");
				info.y = y;
				y += info.height + 10;
				if (!full) {
					var vb:Sprite = Ui.button("Buy a chest (" + nextChestCost() + " gold)", 260, 34, buyChest, 14);
					vb.x = (w - 260) / 2; vb.y = y;
					sp.addChild(vb);
					y += 46;
				}
			} else if (openStation.kind == "skins") {
				y = buildSkinPanel(sp, info, y, w);
			} else if (openStation.kind == "pets") {
				y = buildPetPanel(sp, info, y, w);
			} else if (openStation.kind == "guildhall") {
				y = buildGuildHall(sp, info, y, w);
			} else if (openStation.kind == "groupstore") {
				y = buildGroupStore(sp, info, y, w);
			} else if (openStation.kind == "quests" && showAch) {
				var ast0:Object = achState();
				info.htmlText = "Account-wide goals. Each pays out once, automatically.";
				info.y = y;
				y += info.height + 4;
				for each (var ach:Object in Data.ACHIEVEMENTS) {
					var got:Boolean = ast0.done[ach.id];
					var prog:int = Math.min(ach.goal, int(ast0.counts[ach.ev] || 0));
					var ar:TextField = Ui.text(13, got ? 0xffd75e : 0xffffff, true, "left", 300, true);
					ar.htmlText = ach.name + "  <font size='12' color='#999999'>" + ach.desc +
						(got || ach.goal == 1 ? "" : "  " + Ui.commas(prog) + "/" + Ui.commas(ach.goal)) + "</font>";
					ar.x = 14; ar.y = y;
					sp.addChild(ar);
					var rw:TextField = Ui.text(12, got ? 0x777777 : 0xffd75e, true, "right", 120, true);
					rw.text = ach.gold + "g" + (ach.onrane ? "  " + ach.onrane + " on" : "");
					rw.x = w - 134; rw.y = y + 1;
					sp.addChild(rw);
					y += 22;
				}
				y += 6;
				var bk:Sprite = Ui.button("Back to Daily Quests", 200, 30, function():void { showAch = false; refreshStation(); }, 14);
				bk.x = (w - 200) / 2; bk.y = y;
				sp.addChild(bk);
				y += 36;
			} else if (openStation.kind == "quests") {
				info.htmlText = "Complete these with any character. New daily quests in <font color='#ffd75e'>" + questTimeLeft(false) +
					"</font>, a new weekly one in <font color='#d090ff'>" + questTimeLeft(true) + "</font>.";
				info.y = y;
				y += info.height + 6;
				var qlist:Array = questList();
				if (!qlist.length) {
					var wait:TextField = Ui.text(14, 0xaaaaaa, true, "center", w, true);
					wait.text = "Asking the server for today's quests...";
					wait.y = y; sp.addChild(wait); y += 30;
					if (net.online) Online.send({t: "quests"});
				}
				for each (var qe:Object in qlist) {
					var done:Boolean = qe.p >= qe.goal;
					var row:TextField = Ui.text(14, done ? 0x9cff7a : 0xffffff, true, "left", 300, true);
					row.htmlText = (qe.weekly ? "<font color='#d090ff'>WEEKLY  </font>" : "") + qe.text + "  <font color='#aaaaaa'>" + Ui.commas(qe.p) + "/" + Ui.commas(qe.goal) +
						"</font>\n<font size='12' color='#ffd75e'>" + (qe.gold ? Ui.commas(qe.gold) + " gold  " : "") + (qe.onrane ? qe.onrane + " Aether" : "") + "</font>";
					row.x = 16; row.y = y;
					sp.addChild(row);
					if (qe.claimed) {
						var c:TextField = Ui.text(14, 0x888888, true, "center", 110);
						c.text = "Claimed";
						c.x = 316; c.y = y + 8;
						sp.addChild(c);
					} else if (done) {
						var cb:Sprite = Ui.button("Claim", 100, 30, claimFn(qe), 15);
						cb.x = 320; cb.y = y + 4;
						sp.addChild(cb);
					}
					y += row.height > 40 ? row.height + 6 : 44;
				}
				var nDone:int = 0;
				for each (var a2:Object in Data.ACHIEVEMENTS) if (achState().done[a2.id]) nDone++;
				var ab:Sprite = Ui.button("Achievements (" + nDone + "/" + Data.ACHIEVEMENTS.length + ")", 200, 30, function():void { showAch = true; refreshStation(); }, 14);
				ab.x = (w - 200) / 2; ab.y = y + 2;
				sp.addChild(ab);
				y += 38;
			} else if (openStation.kind == "market" && marketMode != "shop") {
				y = buildMarket(sp, info, y, w);
			} else {
				if (openStation.kind == "market") y = marketTabs(sp, y, w);
				info.htmlText = "You have <font color='#ffd75e'><b>" + Ui.commas(gold) + "</b></font> gold.  Shift+click inventory items to sell them.";
				info.y = y;
				y += info.height + 8;
				for (i = 0; i < Data.SHOP.length; i++) {
					var e:Object = Data.SHOP[i];
					var b:Sprite = Ui.button(e.name + "  -  " + Ui.commas(e.price) + "g", 205, 30, buyFn(e), 13);
					b.x = 12 + (i % 2) * 211;
					b.y = y + int(i / 2) * 36;
					sp.addChild(b);
				}
				y += int((Data.SHOP.length + 1) / 2) * 36 + 4;
				if (openStation.kind == "market") y = buildAlchemy(sp, y, w);
			}
			Ui.panel(sp.graphics, 0, 0, w, y + 6, 0x222222, 0x6a6a6a, 0.95);
			sp.x = (VIEW_W - w) / 2;
			sp.y = 60;
			sp.visible = true;
		}

		// ------------------------------------------------------------ guild hall
		/** Where the Guild Hall stands in the Nexus. */
		private static const GUILD_X:Number = 108.5, GUILD_Y:Number = 88.5;
		/** The server's Guild Hall view: {name, fame, place, bank, log, goals, weekBanner, banner, banners, top, canTake, canFly}. */
		private var hallView:Object;
		private var hallMode:String = "goals";

		/** The Group Ironman group's page (the server's "gstore": members and Group Storage). */
		private var groupView:Object = null;
		public function groupArrived(v:Object):void {
			groupView = v;
			if (openStation && openStation.kind == "groupstore") refreshStation();
		}

		private function buildGroupStore(sp:Sprite, info:TextField, y:int, w:int):int {
			var i:int;
			if (!net.online) {
				info.htmlText = "Group Storage is shared on the server: play online to use it.";
				info.y = y; return y + info.height + 8;
			}
			var v:Object = groupView;
			if (!v) {
				info.htmlText = "You're not in a Group Ironman group yet.\n<b>/group create Name</b> starts one (up to 5 accounts), " +
					"<b>/group invite name</b> brings a friend in, and <b>/group accept</b> answers an invite.";
				info.y = y; return y + info.height + 8;
			}
			var mem:Array = [];
			for each (var mb:Object in v.members) mem.push(mb.on ? "<font color='#9cff7a'>" + Ui.esc(mb.name) + "</font>" : Ui.esc(mb.name));
			var hrs:int = Math.ceil(Number(v.open || 0) / 3600000);
			var lock:String = v.members.length >= int(v.max || 5) ? "<font color='#aaaaaa'>Full</font>" :
				hrs > 0 ? "<font color='#ffd75e'>Invites open " + (hrs > 48 ? Math.ceil(hrs / 24) + " more days" : hrs + "h more") + "</font>" : "<font color='#aaaaaa'>Locked</font>";
			info.htmlText = "<b>" + Ui.esc(v.name) + "</b>  (" + mem.join(", ") + ")  " + lock + "\nClick an item to take it. Put items in from your inventory below: everyone in the group shares them.";
			info.y = y; y += info.height + 8;
			for (i = 0; i < v.bank.length; i++) {
				var bx:int = 12 + (i % 8) * 52, by:int = y + int(i / 8) * 52;
				var slot:Object = v.bank[i];
				if (slot) marketItem(sp, slot.item, bx, by, groupTakeFn(i), "Put in by " + slot.by + ". Click to take it");
				else { sp.graphics.beginFill(0x2a2a2a); sp.graphics.drawRoundRect(bx, by, 48, 48, 10, 10); sp.graphics.endFill(); }
			}
			y += Math.ceil(v.bank.length / 8) * 52 + 6;
			var pl:TextField = Ui.text(13, 0xffffff, true, "left", w - 30, true);
			pl.text = "Your inventory (click to put in):";
			pl.x = 14; pl.y = y; sp.addChild(pl);
			y += 22;
			var n:int = 0;
			for (i = 0; i < player.inv.length; i++) {
				var it:Object = player.inv[i];
				if (!it || !it.sid) continue;
				marketItem(sp, it, 12 + (n % 8) * 52, y + int(n / 8) * 52, groupPutFn(i), "Click to put it in Group Storage");
				n++;
			}
			if (!n) {
				var none:TextField = Ui.text(12, 0x888888, false, "left", w - 30);
				none.text = "Nothing to put in (starter gear stays with its hero).";
				none.x = 14; none.y = y; sp.addChild(none);
				y += 24;
			} else y += (int((n - 1) / 8) + 1) * 52 + 6;
			for each (var lg:Object in (v.log || []).slice(0, 3)) {
				var lt:TextField = Ui.text(11, 0x8a8a9a, false, "left", w - 30, true);
				lt.text = lg.text;
				lt.x = 16; lt.y = y;
				sp.addChild(lt);
				y += 16;
			}
			return y;
		}

		private function groupTakeFn(idx:int):Function {
			return function():void {
				if (shopWaiting) return;
				if (net.shopRequest({t: "gsTake", idx: idx})) shopWaiting = true;
			};
		}

		private function groupPutFn(slot:int):Function {
			return function():void {
				if (shopWaiting) return;
				if (net.shopRequest({t: "gsPut", slot: slot})) shopWaiting = true;
			};
		}

		public function hallArrived(v:Object):void {
			hallView = v;
			// the Guild Hall flies your guild's banner
			for each (var st:Object in stations) if (st.flag) st.spr = Sprites.hallFlag(v ? v.banner : "");
			if (openStation && openStation.kind == "guildhall") refreshStation();
		}

		private function buildGuildHall(sp:Sprite, info:TextField, y:int, w:int):int {
			if (stationTip) stationTip.visible = false;
			var i:int;
			if (!net.online || !Online.welcome || !Online.welcome.serverMonsters) {
				info.htmlText = "Guild Halls are on the server: play online with a guild.";
				info.y = y; return y + info.height + 8;
			}
			if (!net.guild) {
				info.htmlText = "You're not in a guild. Make one, or accept an invite, in the Social window. A guild shares a bank, works on weekly goals together and earns banners.";
				info.y = y; return y + info.height + 8;
			}
			var v:Object = hallView;
			if (!v) {
				info.htmlText = "Opening the Guild Hall...";
				info.y = y;
				Online.send({t: "ghView"});
				return y + info.height + 8;
			}
			var tabs:Array = [["goals", "Goals"], ["bank", "Bank"], ["banners", "Banners"], ["rank", "Ranking"]];
			for (i = 0; i < tabs.length; i++) {
				var tb:Sprite = Ui.button((hallMode == tabs[i][0] ? "> " : "") + tabs[i][1], 100, 26, hallTabFn(tabs[i][0]), 13);
				tb.x = 12 + i * 105; tb.y = y;
				tb.alpha = hallMode == tabs[i][0] ? 1 : 0.7;
				sp.addChild(tb);
			}
			y += 34;
			var head:String = "<b><font color='#80ff80'>" + v.name + "</font></b>   guild fame <font color='#ff9a2e'><b>" + Ui.commas(v.fame) + "</b></font>" +
				(v.place ? "  (#" + v.place + ")" : "");
			if (hallMode == "goals") {
				info.htmlText = head + "\nThis week's goals count what every member does. Each one adds guild fame; finish all three to earn this week's banner for good.";
				info.y = y; y += info.height + 8;
				for each (var gl:Object in v.goals) {
					var row:TextField = Ui.text(13, gl.done ? 0x9cff7a : 0xffffff, true, "left", w - 120, true);
					row.htmlText = (gl.done ? "Done: " : "") + gl.text + "  <font color='#aaaaaa'>" + Ui.commas(gl.at) + "/" + Ui.commas(gl.n) + "</font>";
					row.x = 16; row.y = y;
					sp.addChild(row);
					var fm:TextField = Ui.text(12, 0xff9a2e, true, "right", 90, true);
					fm.text = "+" + gl.fame + " fame";
					fm.x = w - 106; fm.y = y + 1;
					sp.addChild(fm);
					y += 20;
					// a progress bar
					sp.graphics.beginFill(0x111111); sp.graphics.drawRect(16, y, w - 32, 6); sp.graphics.endFill();
					sp.graphics.beginFill(gl.done ? 0x9cff7a : 0x80c0ff); sp.graphics.drawRect(16, y, (w - 32) * Math.min(1, gl.at / gl.n), 6); sp.graphics.endFill();
					y += 14;
				}
				var wb:Object = v.weekBanner;
				var flag:Bitmap = new Bitmap(Sprites.get(Sprites.hallFlag(wb.id)));
				flag.x = 16; flag.y = y + 4;
				sp.addChild(flag);
				var wt:TextField = Ui.text(13, wb.col, true, "left", w - 90, true);
				wt.htmlText = "This week's banner: <b>" + wb.name + "</b>" + (v.banners.indexOf(wb.id) >= 0 ? "  <font color='#9cff7a'>(yours!)</font>" : "") +
					"\n<font color='#aaaaaa' size='12'>All three goals: +1,000 guild fame and the banner. Goals change every Monday.</font>";
				wt.x = 24 + flag.width; wt.y = y + 8;
				sp.addChild(wt);
				y += Math.max(flag.height, wt.height) + 12;
				for each (var lg:Object in v.log.slice(0, 4)) {
					var lt:TextField = Ui.text(11, 0x8a8a9a, false, "left", w - 30, true);
					lt.text = lg.text;
					lt.x = 16; lt.y = y;
					sp.addChild(lt);
					y += 16;
				}
			} else if (hallMode == "bank" && Data.modeRestricted(player.mode)) {
				info.htmlText = head + "\n" + Data.findMode(player.mode).name + " heroes can't use the guild bank. Your guildmates can, on their other heroes.";
				info.y = y; y += info.height + 8;
			} else if (hallMode == "bank") {
				info.htmlText = head + "\nClick an item to take it" + (v.canTake ? "" : " (Initiates can't: ask an officer to promote you)") +
					". Put items in from your inventory below; anyone in the guild can see them.";
				info.y = y; y += info.height + 8;
				for (i = 0; i < v.bank.length; i++) {
					var bx:int = 12 + (i % 8) * 52, by:int = y + int(i / 8) * 52;
					var slot:Object = v.bank[i];
					if (slot) marketItem(sp, slot.item, bx, by, hallTakeFn(i), "Put in by " + slot.by + (v.canTake ? ". Click to take it" : ""));
					else { sp.graphics.beginFill(0x2a2a2a); sp.graphics.drawRoundRect(bx, by, 48, 48, 10, 10); sp.graphics.endFill(); }
				}
				y += Math.ceil(v.bank.length / 8) * 52 + 6;
				var pl:TextField = Ui.text(13, 0xffffff, true, "left", w - 30, true);
				pl.text = "Your inventory (click to put in):";
				pl.x = 14; pl.y = y; sp.addChild(pl);
				y += 22;
				var n:int = 0;
				for (i = 0; i < player.inv.length; i++) {
					var it:Object = player.inv[i];
					if (!it || !it.sid) continue;
					marketItem(sp, it, 12 + (n % 8) * 52, y + int(n / 8) * 52, hallPutFn(i), "Click to put it in the guild bank");
					n++;
				}
				if (!n) {
					var none:TextField = Ui.text(12, 0x888888, false, "left", w - 30);
					none.text = "Nothing to put in (starter gear stays with its hero).";
					none.x = 14; none.y = y; sp.addChild(none);
					y += 24;
				} else y += (int((n - 1) / 8) + 1) * 52 + 6;
			} else if (hallMode == "maker") {
				y = buildBannerMaker(sp, info, y, w, head);
			} else if (hallMode == "banners") {
				info.htmlText = head + "\n" + (v.canFly ? "Click a banner to fly it: every member shows it by their name." : "Your guild's leaders choose which banner it flies.") +
					" A new one each week the guild finishes all three goals" + (v.canDesign ? ", or design your own." : ".");
				info.y = y; y += info.height + 8;
				if (v.canDesign) {
					var mk:Sprite = Ui.button(v.custom ? "Banner Maker (edit yours)" : "Banner Maker: design your own", 260, 28, function():void {
						makerParts = Data.parseBanner(hallView.custom) || [9, 7, 3, 1, 13];
						hallMode = "maker";
						refreshStation();
					}, 13);
					mk.x = (w - 260) / 2; mk.y = y;
					sp.addChild(mk);
					y += 36;
				}
				var list:Array = [""].concat(v.banners);
				if (v.custom) list.push(v.custom);
				for (i = 0; i < list.length; i++) {
					var bd:Object = list[i] ? Data.findBanner(list[i]) : null;
					var box:Sprite = new Sprite();
					var on:Boolean = (v.banner || "") == list[i];
					Ui.panel(box.graphics, 0, 0, 100, 96, on ? 0x2e3e2a : 0x2c2c2c, on ? 0x80ff80 : 0x4a4a4a);
					if (bd) {
						var fb:Bitmap = new Bitmap(Sprites.get(Sprites.hallFlag(bd.id)));
						if (fb.height > 64) fb.scaleX = fb.scaleY = 64 / fb.height;
						fb.x = (100 - fb.width) / 2; fb.y = 6;
						box.addChild(fb);
					}
					var bn:TextField = Ui.text(11, bd ? bd.col : 0xaaaaaa, true, "center", 100, true);
					bn.text = bd ? bd.name : "No banner";
					bn.y = 74;
					box.addChild(bn);
					box.x = 12 + (i % 4) * 106; box.y = y + int(i / 4) * 102;
					if (v.canFly) {
						box.buttonMode = true; box.mouseChildren = false;
						box.addEventListener(MouseEvent.CLICK, hallFlyFn(list[i]));
					}
					sp.addChild(box);
				}
				y += Math.ceil(list.length / 4) * 102 + 4;
				if (!v.banners.length) {
					var nb:TextField = Ui.text(12, 0x888888, false, "left", w - 30, true);
					nb.text = "No banners yet: finish all three of a week's goals to earn one.";
					nb.x = 14; nb.y = y; sp.addChild(nb);
					y += 22;
				}
			} else {
				info.htmlText = head + "\nGuilds ranked by guild fame: from weekly goals, and a tenth of the fame of every member's fallen hero.";
				info.y = y; y += info.height + 8;
				for (i = 0; i < v.top.length; i++) {
					var r:Object = v.top[i];
					var rt:TextField = Ui.text(13, r.name == v.name ? 0x80ff80 : i == 0 ? Ui.GOLD : 0xdddddd, true, "left", w - 30, true);
					rt.htmlText = "#" + (i + 1) + "  " + r.name + "  <font color='#ff9a2e'>" + Ui.commas(r.fame) + "</font> <font color='#888888' size='11'>(" + r.members + " members)</font>";
					rt.x = 16; rt.y = y;
					sp.addChild(rt);
					y += 22;
				}
			}
			return y;
		}

		private function hallTabFn(mode:String):Function {
			return function():void { hallMode = mode; Online.send({t: "ghView"}); refreshStation(); };
		}

		private function hallTakeFn(idx:int):Function {
			return function():void {
				if (shopWaiting) return;
				if (hallView && !hallView.canTake) { msg("Initiates can put items in the guild bank, but not take them out.", 0xff8080); return; }
				if (net.shopRequest({t: "ghTake", idx: idx})) shopWaiting = true;
			};
		}

		private function hallPutFn(slot:int):Function {
			return function():void {
				if (shopWaiting) return;
				if (net.shopRequest({t: "ghPut", slot: slot})) shopWaiting = true;
			};
		}

		/** The Banner Maker's design while it's being made: [background, pattern, pattern colour, emblem, emblem colour]. */
		private var makerParts:Array = [9, 7, 3, 1, 13];

		private function buildBannerMaker(sp:Sprite, info:TextField, y:int, w:int, head:String):int {
			info.htmlText = head + "\nDesign your guild's own banner. Saving it flies it straight away: every member shows it by their name, " +
				"and the Guild Hall flies it. You can change it any time.";
			info.y = y; y += info.height + 8;
			var parts:Array = makerParts;
			// a big preview of the cloth
			var cell:int = 13;
			var big:BitmapData = new BitmapData(Data.BANNER_W * cell, Data.BANNER_H * cell, false, 0);
			for (var cy:int = 0; cy < Data.BANNER_H; cy++) for (var cx:int = 0; cx < Data.BANNER_W; cx++)
				big.fillRect(new Rectangle(cx * cell, cy * cell, cell, cell), Data.bannerCell(parts, cx, cy));
			var pv:Bitmap = new Bitmap(big);
			pv.x = 16; pv.y = y;
			sp.graphics.beginFill(0x111111); sp.graphics.drawRect(13, y - 3, big.width + 6, big.height + 6); sp.graphics.endFill();
			sp.addChild(pv);
			// how it looks on the Guild Hall's pole and by a name
			var pole:Bitmap = new Bitmap(Sprites.get(Sprites.hallFlag(Data.bannerCode(parts))));
			pole.x = w - pole.width - 20; pole.y = y;
			sp.addChild(pole);
			var tag:Bitmap = new Bitmap(Sprites.bannerFlag(Data.bannerCode(parts)));
			tag.scaleX = tag.scaleY = 2;
			tag.x = w - pole.width - 20; tag.y = y + pole.height + 8;
			sp.addChild(tag);
			var tn:TextField = Ui.text(12, 0xffe36e, true, "left", 120, true);
			tn.text = player.name;
			tn.x = tag.x + tag.width + 4; tn.y = tag.y + 4;
			sp.addChild(tn);
			// pattern and emblem pickers
			var px:int = 16 + big.width + 14;
			var rows:Array = [["Pattern", 1, Data.BANNER_PATTERNS], ["Emblem", 3, Data.BANNER_EMBLEMS]];
			for (var r:int = 0; r < rows.length; r++) {
				var ry:int = y + 8 + r * 58;
				var lab:TextField = Ui.text(12, 0xaaaaaa, true, "left", 100, true);
				lab.text = rows[r][0];
				lab.x = px; lab.y = ry;
				sp.addChild(lab);
				var prev:Sprite = Ui.button("<", 26, 24, makerStepFn(rows[r][1], -1, rows[r][2].length), 13);
				prev.x = px; prev.y = ry + 18;
				sp.addChild(prev);
				var nm:TextField = Ui.text(13, 0xffffff, true, "center", 70, true);
				nm.text = rows[r][2][parts[rows[r][1]]];
				nm.x = px + 28; nm.y = ry + 21;
				sp.addChild(nm);
				var next:Sprite = Ui.button(">", 26, 24, makerStepFn(rows[r][1], 1, rows[r][2].length), 13);
				next.x = px + 100; next.y = ry + 18;
				sp.addChild(next);
			}
			y += big.height + 14;
			// colour swatches for the cloth, the pattern and the emblem
			var cols:Array = [["Cloth", 0], ["Pattern", 2], ["Emblem", 4]];
			for (var k:int = 0; k < cols.length; k++) {
				var cl:TextField = Ui.text(12, 0xaaaaaa, true, "left", 70, true);
				cl.text = cols[k][0];
				cl.x = 16; cl.y = y + 3;
				sp.addChild(cl);
				for (var c:int = 0; c < Data.BANNER_COLORS.length; c++) {
					var sw:Sprite = new Sprite();
					var on:Boolean = parts[cols[k][1]] == c;
					sw.graphics.lineStyle(on ? 2 : 1, on ? 0xffffff : 0x111111);
					sw.graphics.beginFill(Data.BANNER_COLORS[c]);
					sw.graphics.drawRect(0, 0, 18, 18);
					sw.graphics.endFill();
					sw.x = 84 + c * 21; sw.y = y;
					sw.buttonMode = true;
					sw.addEventListener(MouseEvent.CLICK, makerSetFn(cols[k][1], c));
					sp.addChild(sw);
				}
				y += 24;
			}
			y += 6;
			var rnd:Sprite = Ui.button("Random", 100, 30, function():void {
				makerParts = [int(Math.random() * 16), int(Math.random() * Data.BANNER_PATTERNS.length), int(Math.random() * 16),
					1 + int(Math.random() * (Data.BANNER_EMBLEMS.length - 1)), int(Math.random() * 16)];
				refreshStation();
			}, 13);
			rnd.x = 16; rnd.y = y;
			sp.addChild(rnd);
			var back:Sprite = Ui.button("Back", 90, 30, function():void { hallMode = "banners"; refreshStation(); }, 13);
			back.x = 124; back.y = y;
			sp.addChild(back);
			var save:Sprite = Ui.button("Save and fly it", 170, 30, function():void {
				Online.send({t: "ghDesign", code: Data.bannerCode(makerParts)});
				hallMode = "banners";
				refreshStation();
			}, 14);
			save.x = w - 186; save.y = y;
			sp.addChild(save);
			return y + 38;
		}

		private function makerStepFn(i:int, d:int, n:int):Function {
			return function():void { makerParts[i] = (makerParts[i] + d + n) % n; refreshStation(); };
		}

		private function makerSetFn(i:int, c:int):Function {
			return function(e:MouseEvent):void { makerParts[i] = c; refreshStation(); };
		}

		private function hallFlyFn(id:String):Function {
			return function(e:MouseEvent):void { Online.send({t: "ghBanner", id: id}); };
		}

		// ------------------------------------------------------------ player marketplace
		/** Which Marketplace tab is open: shop (the merchant), buy, sell or mine. */
		private var marketMode:String = "shop";
		/** The server's Marketplace: {list: [{id, item, price, seller, mine, left}], earned, returns, sales, fee, max}. */
		private var marketView:Object;
		private var marketPage:int = 0;
		private var marketKind:String = "all";
		private var marketSel:int = -1;
		private var marketPrice:TextField;
		private var stationTip:Tooltip;

		/** The server sent the Marketplace (after opening it, or after a sale). */
		public function marketArrived(v:Object):void {
			marketView = v;
			if (openStation && openStation.kind == "market") refreshStation();
			if (marketWin) marketWin.refresh();
		}

		public function get marketData():Object { return marketView; }

		/** The full Marketplace window (Browse, Sell or My listings), opened at the Marketplace. */
		public function openMarket(tab:String):void {
			if (!net.online || !Online.welcome || !Online.welcome.serverMonsters) { msg("The player market is on the server: play online to buy and sell.", 0xff8080); return; }
			if (Data.modeRestricted(player.mode)) { msg(Data.findMode(player.mode).name + " heroes can't buy or sell on the player market.", 0xff8080); return; }
			closeMarket();
			requestMarket();
			marketWin = new MarketWindow(this, tab);
			marketWin.x = int((Ui.W - MarketWindow.W) / 2);
			marketWin.y = int((Ui.H - MarketWindow.H) / 2);
			addChild(marketWin);
		}

		public function closeMarket():void {
			if (marketWin && marketWin.parent) { removeChild(marketWin); refocus(); }
			marketWin = null;
		}

		public function requestMarket():void { if (net.online) Online.send({t: "mkView"}); }

		public function marketBuy(row:Object):void {
			if (shopWaiting) return;
			if (gold < row.price) { msg("You need " + Ui.commas(row.price) + " gold.", 0xff8080); return; }
			if (player.inv.indexOf(null) < 0) { msg("Make room in your inventory first.", 0xff8080); return; }
			if (net.shopRequest({t: "mkBuy", id: row.id})) shopWaiting = true;
		}

		public function marketList(slot:int, price:int):Boolean {
			if (shopWaiting) return false;
			var it:Object = player.inv[slot];
			if (!it) return false;
			if (it.locked) { msg(it.name + " is locked. Right-click it (or Ctrl+click) to unlock it first.", 0xffd75e); return false; }
			if (net.shopRequest({t: "mkList", slot: slot, price: price})) { shopWaiting = true; return true; }
			return false;
		}

		public function marketCancel(row:Object):void {
			if (shopWaiting) return;
			if (net.shopRequest({t: "mkCancel", id: row.id})) shopWaiting = true;
		}

		public function marketCollect():void {
			if (shopWaiting) return;
			if (net.shopRequest({t: "mkCollect"})) shopWaiting = true;
		}

		private function marketTabs(sp:Sprite, y:int, w:int):int {
			var tabs:Array = [["shop", "Shop"], ["buy", "Browse"], ["sell", "Sell"], ["mine", "My listings"]];
			for (var i:int = 0; i < tabs.length; i++) {
				var b:Sprite = Ui.button((marketMode == tabs[i][0] ? "> " : "") + tabs[i][1], 100, 26, marketTabFn(tabs[i][0]), 13);
				b.x = 12 + i * 105; b.y = y;
				b.alpha = marketMode == tabs[i][0] ? 1 : 0.7;
				sp.addChild(b);
			}
			return y + 34;
		}

		private function marketTabFn(mode:String):Function {
			return function():void {
				if (mode != "shop") { openMarket(mode); return; }
				marketMode = mode;
				marketPage = 0;
				if (mode != "shop" && net.online) Online.send({t: "mkView"});
				refreshStation();
			};
		}

		/** An item icon that shows its tooltip on hover. */
		private function marketItem(sp:Sprite, item:Object, x:int, y:int, onClick:Function, hint:String):Sprite {
			var b:Sprite = itemButton(item, x, y, onClick);
			b.addEventListener(MouseEvent.ROLL_OVER, function(ev:*):void {
				if (!stationTip) { stationTip = new Tooltip(); stationTip.mouseEnabled = stationTip.mouseChildren = false; }
				stationTip.show(item, hint, Data.isGear(item) && Data.canUse(item, player.cls.id) ? player[item.kind] : null);
				addChild(stationTip);
				var gp:Point = b.localToGlobal(new Point(52, 0));
				var lp:Point = globalToLocal(gp);
				stationTip.x = Math.min(VIEW_W - stationTip.width - 4, lp.x);
				stationTip.y = Math.max(4, Math.min(Ui.H - stationTip.height - 4, lp.y));
				stationTip.visible = true;
			});
			b.addEventListener(MouseEvent.ROLL_OUT, function(ev:*):void { if (stationTip) stationTip.visible = false; });
			sp.addChild(b);
			return b;
		}

		private static const MARKET_KINDS:Array = [["all", "All"], ["weapon", "Weapons"], ["ability", "Abilities"], ["armor", "Armor"], ["ring", "Rings"], ["other", "Other"]];

		private function buildMarket(sp:Sprite, info:TextField, y:int, w:int):int {
			if (stationTip) stationTip.visible = false;
			y = marketTabs(sp, y, w);
			var v:Object = marketView;
			if (!net.online || !Online.welcome || !Online.welcome.serverMonsters) {
				info.htmlText = "The player market is on the server: play online to buy and sell.";
				info.y = y; return y + info.height + 8;
			}
			if (!v) {
				info.htmlText = "Opening the market...";
				info.y = y;
				Online.send({t: "mkView"});
				return y + info.height + 8;
			}
			var i:int, row:Object, k:int;
			if (Data.modeRestricted(player.mode)) {
				info.htmlText = Data.findMode(player.mode).name + " heroes can't buy or sell on the player market. The Shop tab (the merchant) is still open to you.";
				info.y = y; return y + info.height + 8;
			}
			if (marketMode == "buy") {
				// filters by kind
				for (i = 0; i < MARKET_KINDS.length; i++) {
					var fb:Sprite = Ui.button(MARKET_KINDS[i][1], 68, 22, marketKindFn(MARKET_KINDS[i][0]), 11);
					fb.x = 12 + i * 70; fb.y = y;
					fb.alpha = marketKind == MARKET_KINDS[i][0] ? 1 : 0.55;
					sp.addChild(fb);
				}
				y += 30;
				var list:Array = [];
				for each (row in v.list) {
					var kd:String = row.item.kind;
					if (marketKind == "all" || kd == marketKind || (marketKind == "other" && ["weapon", "ability", "armor", "ring"].indexOf(kd) < 0)) list.push(row);
				}
				info.htmlText = list.length ? "You have <font color='#ffd75e'><b>" + Ui.commas(gold) + "</b></font> gold. Hover an item to inspect it."
					: "Nothing for sale here yet. List something under Sell!";
				info.y = y; y += info.height + 6;
				var per:int = 6, pages:int = Math.max(1, Math.ceil(list.length / per));
				if (marketPage >= pages) marketPage = pages - 1;
				for (k = marketPage * per; k < Math.min(list.length, (marketPage + 1) * per); k++) {
					row = list[k];
					marketItem(sp, row.item, 12, y, function():void {}, "Sold by " + row.seller);
					var nm:TextField = Ui.text(14, Data.RARITY_COLORS[row.item.rarity] || 0xffffff, true, "left", 220, true);
					nm.htmlText = row.item.name + "\n<font size='12' color='#999999'>by " + row.seller + "</font>";
					nm.x = 68; nm.y = y + 6;
					sp.addChild(nm);
					var pr:TextField = Ui.text(14, 0xffd75e, true, "right", 90, true);
					pr.text = Ui.commas(row.price) + "g";
					pr.x = 236; pr.y = y + 14;
					sp.addChild(pr);
					var bb:Sprite = Ui.button(row.mine ? "Yours" : "Buy", 80, 30, row.mine ? function():void {} : marketBuyFn(row), 14);
					bb.x = w - 92; bb.y = y + 9;
					if (row.mine || gold < row.price) bb.alpha = 0.45;
					sp.addChild(bb);
					y += 54;
				}
				if (pages > 1) y = marketPager(sp, y, w, pages);
			} else if (marketMode == "sell") {
				info.htmlText = "Pick an item from your inventory, set a price, and list it. Anyone can buy it, even while you're offline. " +
					"The Marketplace keeps <font color='#ffd75e'>" + int(v.fee * 100) + "%</font> of each sale. Up to " + v.max + " listings, for a week each.";
				info.y = y; y += info.height + 6;
				var n:int = 0;
				for (i = 0; i < player.inv.length; i++) {
					var it:Object = player.inv[i];
					if (!it || !it.sid) continue;
					var ib:Sprite = marketItem(sp, it, 12 + (n % 8) * 52, y + int(n / 8) * 52, marketSelFn(i), "Click to sell this");
					if (marketSel == i) { ib.graphics.lineStyle(3, 0x6fe08f); ib.graphics.drawRoundRect(-2, -2, 52, 52, 12, 12); }
					n++;
				}
				if (!n) {
					var none:TextField = Ui.text(12, 0x888888, false, "left", w - 30);
					none.text = "Nothing in your inventory can be sold (starter gear can't).";
					none.x = 14; none.y = y; sp.addChild(none);
					y += 24;
				} else y += (int((n - 1) / 8) + 1) * 52 + 6;
				var sel:Object = marketSel >= 0 ? player.inv[marketSel] : null;
				if (sel && sel.sid) {
					var sl:TextField = Ui.text(13, 0xffffff, true, "left", 200, true);
					sl.text = "Price for " + sel.name + ":";
					sl.x = 14; sl.y = y + 4; sp.addChild(sl);
					if (!marketPrice) { marketPrice = Ui.input(110, "", 9, 14); marketPrice.restrict = "0-9"; }
					marketPrice.x = 220; marketPrice.y = y;
					sp.addChild(marketPrice);
					var lb:Sprite = Ui.button("List", 80, 28, marketListFn(), 14);
					lb.x = w - 92; lb.y = y - 2;
					sp.addChild(lb);
					y += 32;
					var gets:TextField = Ui.text(12, 0x9a9a9a, false, "left", w - 30, true);
					var pv:int = int(marketPrice.text);
					gets.text = pv > 0 ? "You'll get " + Ui.commas(int(pv * (1 - v.fee))) + " gold when it sells." : "Type a price in gold.";
					gets.x = 14; gets.y = y; sp.addChild(gets);
					y += 22;
				}
			} else {
				// your listings, and what's waiting for you
				info.htmlText = "Waiting for you: <font color='#ffd75e'><b>" + Ui.commas(v.earned) + "</b> gold</font>" +
					(v.returns ? " and <b>" + v.returns + "</b> returned item" + (v.returns == 1 ? "" : "s") : "") + ".";
				info.y = y; y += info.height + 6;
				if (v.earned > 0 || v.returns > 0) {
					var cb:Sprite = Ui.button("Collect", 120, 28, function():void {
						if (shopWaiting) return;
						if (net.shopRequest({t: "mkCollect"})) shopWaiting = true;
					}, 14);
					cb.x = (w - 120) / 2; cb.y = y; sp.addChild(cb);
					y += 36;
				}
				for each (var sale:Object in v.sales || []) {
					var st:TextField = Ui.text(12, 0x9cff7a, false, "left", w - 30, true);
					st.text = "Sold " + sale.name + " for " + Ui.commas(sale.price) + "g (you got " + Ui.commas(sale.got) + "g)";
					st.x = 14; st.y = y; sp.addChild(st);
					y += 18;
				}
				var mine:int = 0;
				for each (row in v.list) {
					if (!row.mine) continue;
					mine++;
					marketItem(sp, row.item, 12, y, function():void {}, "Your listing");
					var mn:TextField = Ui.text(14, Data.RARITY_COLORS[row.item.rarity] || 0xffffff, true, "left", 240, true);
					mn.htmlText = row.item.name + "\n<font size='12' color='#999999'>" + Ui.commas(row.price) + "g  -  " + Math.ceil(row.left / 86400000) + " days left</font>";
					mn.x = 68; mn.y = y + 6; sp.addChild(mn);
					var xb:Sprite = Ui.button("Cancel", 80, 30, marketCancelFn(row), 14);
					xb.x = w - 92; xb.y = y + 9; sp.addChild(xb);
					y += 54;
				}
				if (!mine) {
					var nm2:TextField = Ui.text(12, 0x888888, false, "left", w - 30);
					nm2.text = "You have nothing for sale.";
					nm2.x = 14; nm2.y = y; sp.addChild(nm2);
					y += 22;
				}
			}
			return y;
		}

		private function marketPager(sp:Sprite, y:int, w:int, pages:int):int {
			var pv:Sprite = Ui.button("<", 36, 24, function():void { marketPage = (marketPage + pages - 1) % pages; refreshStation(); }, 14);
			pv.x = w / 2 - 80; pv.y = y; sp.addChild(pv);
			var pt:TextField = Ui.text(13, 0xcccccc, true, "center", 80, true);
			pt.text = (marketPage + 1) + " / " + pages;
			pt.x = w / 2 - 40; pt.y = y + 3; sp.addChild(pt);
			var nx:Sprite = Ui.button(">", 36, 24, function():void { marketPage = (marketPage + 1) % pages; refreshStation(); }, 14);
			nx.x = w / 2 + 44; nx.y = y; sp.addChild(nx);
			return y + 30;
		}

		private function marketKindFn(kind:String):Function { return function():void { marketKind = kind; marketPage = 0; refreshStation(); }; }
		private function marketSelFn(slot:int):Function { return function():void { marketSel = slot; refreshStation(); if (marketPrice && stage) stage.focus = marketPrice; }; }
		private function marketBuyFn(row:Object):Function {
			return function():void {
				if (shopWaiting) return;
				if (gold < row.price) { msg("You need " + Ui.commas(row.price) + " gold.", 0xff8080); return; }
				if (player.inv.indexOf(null) < 0) { msg("Make room in your inventory first.", 0xff8080); return; }
				if (net.shopRequest({t: "mkBuy", id: row.id})) shopWaiting = true;
			};
		}
		private function marketCancelFn(row:Object):Function {
			return function():void {
				if (shopWaiting) return;
				if (net.shopRequest({t: "mkCancel", id: row.id})) shopWaiting = true;
			};
		}
		private function marketListFn():Function {
			return function():void {
				if (shopWaiting || marketSel < 0) return;
				if (player.inv[marketSel] && player.inv[marketSel].locked) { msg("That item is locked. Right-click it (or Ctrl+click) to unlock it first.", 0xffd75e); return; }
				var price:int = int(marketPrice ? marketPrice.text : "0");
				if (price < 1) { msg("Type a price in gold first.", 0xff8080); return; }
				if (net.shopRequest({t: "mkList", slot: marketSel, price: price})) { shopWaiting = true; marketSel = -1; if (marketPrice) marketPrice.text = ""; }
			};
		}

		// ------------------------------------------------------------ raids
		/** A heroic raid's portal index: this plus the raid's. */
		public static const RAID_HEROIC:int = 100;

		private function raidBossNames(rd:Object):String {
			var parts:Array = [];
			for each (var st:Array in rd.stages) {
				var nm:String = Data.ENEMIES[st[0]].name;
				parts.push(st.length > 1 ? st.length + "x " + nm : nm);
			}
			var out:String = parts.join("  >  ");
			if (rd.twists) {
				var tw:Object = Bosses.vaultTwist(WikiWindow.week());
				out += "\n<font color='#80e0ff'><b>This week: " + tw.name + ".</b> " + tw.desc + "</font>";
			}
			return out;
		}

		private function raidFn(i:int, heroic:Boolean = false):Function {
			return function():void {
				if (heroic) {
					// two keys of this raid
					var ks:Array = [];
					for (var hk:int = 0; hk < player.inv.length && ks.length < 2; hk++) if (Data.keyRaid(player.inv[hk]) == i) ks.push(hk);
					if (ks.length < 2) { msg("A Heroic raid takes two of its keys.", 0xffb040); return; }
					if (!inNexus) return;
					openRaid(i, player.inv[ks[0]], player.inv[ks[1]]);
					player.inv[ks[0]] = null;
					player.inv[ks[1]] = null;
					saveCharacter();
					return;
				}
				for (var k:int = 0; k < player.inv.length; k++) {
					if (Data.keyRaid(player.inv[k]) != i) continue;
					if (useRaidKey(player.inv[k])) { player.inv[k] = null; saveCharacter(); }
					return;
				}
			};
		}

		/** Raid keys of this raid in your inventory. */
		private function keyCount(i:int):int {
			var n:int = 0;
			for each (var it:Object in player.inv) if (Data.keyRaid(it) == i) n++;
			return n;
		}

		/** Using a raid key: opens its raid in the Nexus. Returns true when the key was used up. */
		public function useRaidKey(item:Object):Boolean {
			var i:int = Data.keyRaid(item);
			if (i < 0) return false;
			if (!inNexus) { msg("Raid keys open their portal in the Nexus. Bring it there and click it.", item.color); return false; }
			openRaid(i, item);
			return true;
		}

		/** Why no raid can open right now (the server's word: raidState), or "". */
		public var raidBusyText:String = "";

		/** The server says whether a raid can be opened (the Raid Table shows it). */
		public function raidState(busy:String):void {
			raidBusyText = busy;
			if (openStation && openStation.kind == "raids") refreshStation();
		}

		/** The server opened a raid (anyone's, anywhere): the news, a sound, and the way there. */
		public function raidOpened(name:String, col:uint, by:String, heroic:Boolean, secs:int, here:Boolean):void {
			showBanner((heroic ? "HEROIC RAID: " : "RAID: ") + name.toUpperCase() + " IS OPEN!", col, 4);
			msg("✦ " + by + " opened " + name + " in the Nexus! The portal by the Raid Table closes in " + secs + " seconds." + (here ? "" : " (Press " + Keys.name(Keys.k("nexus")) + " to go to the Nexus.)"), col);
			Sfx.play("fanfare");
			if (here && inNexus) { Sfx.play("portal"); shake(0.35, 6); }
		}

		/** Opens a raid portal next to the table (everyone in the Nexus sees it). */
		public function openRaid(i:int, key:Object = null, key2:Object = null, heroic:Boolean = false):void {
			var rd:Object = Bosses.RAIDS[i];
			heroic = heroic || key2 != null;
			var nm:String = Bosses.raidName(i, heroic);
			Save.flush();
			var seed:uint = 1 + uint(Math.random() * 0x7ffffffe);
			// the server takes the key (two for Heroic), checks no other raid is under way (one at a time),
			// then opens the portal by the Raid Table for everyone and tells the whole server (raidOpened)
			if (serverLoot) {
				Online.send({t: "portalKey", sid: key ? key.sid : "", sid2: key2 ? key2.sid : "", h: heroic ? 1 : 0, k: "raid", i: i, s: seed});
				msg("Opening " + nm + "...", rd.color);
				closeStation();
				hud.refresh();
				return;
			}
			var px:Number = 113.5, py:Number = 107.5;
			// (a heroic raid's portal carries it in its index: RAID_HEROIC + the raid)
			var pi:int = heroic ? RAID_HEROIC + i : i;
			addPortal(nexusWorld, px, py, "raid", pi, rd.color, PORTAL_TIME, seed, false);
			if (net.online) net.sendWorld("all", {t: "portal", x: px, y: py, k: "raid", i: pi, c: rd.color, l: PORTAL_TIME, s: seed});
			showBanner(nm + " is open!", heroic ? 0xffb040 : rd.color, 3);
			msg(player.name + " opened a portal to " + nm + "! (30 seconds)", rd.color);
			// everyone on the server hears about it, wherever they are
			if (net.online) Online.send({t: "raidOpen", name: nm, color: rd.color});
			Sfx.play("portal");
			closeStation();
			hud.refresh();
		}

		/**
		 * Raids are dungeons of their own: guarded halls, then three boss stages
		 * behind seals that open as each stage falls.
		 */
		private function enterRaid(i:int, seed:uint, heroic:Boolean = false):void {
			var rd:Object = Bosses.RAIDS[i];
			if (!rd) return;
			dropWorldLabels(dungeonWorld);
			dungeonWorld = new World("dungeon", Bosses.raidName(i, heroic), rd.theme, seed);
			dungeonWorld.key = "raid:" + i + ":" + seed + (heroic ? ":h" : "");
			dungeonWorld.heroic = heroic;
			dungeonWorld.raid = rd;
			dungeonWorld.raidStage = -1;
			dungeonWorld.raidT = 1;
			switchWorld(dungeonWorld, dungeonWorld.spawnX, dungeonWorld.spawnY);
			var dw:World = dungeonWorld;
			whenHost(function():void { populateRaid(dw); });
			player.invulnT = 3;
			player.bossDmg = 0;
			lightningT = 6;
			showBanner(Bosses.raidName(i, heroic), heroic ? 0xffb040 : rd.color, 4);
			msg(rd.intro, rd.color);
			if (heroic) msg("HEROIC: its bosses are far tougher and fiercer, and its loot is better." + (rd.heroicDesc ? " " + rd.heroicDesc : ""), 0xffb040);
			Sfx.play("portal");
		}

		/** Host: the raid's guards, elite like the hardest dungeons (and then some). */
		private function populateRaid(w:World):void {
			if (world != w) return;
			var th:Object = w.raid.theme;
			for each (var rm:Object in w.mobRooms) {
				// (a trial dungeon's halls have their own guards, and they hold its seal)
				var mobs:Array = rm.k != undefined && th.trialMobs ? th.trialMobs[rm.k] : th.mobs;
				for (var k:int = 0; k < rm.n; k++) {
					var e:Enemy = spawnEnemy(mobs[int(Math.random() * mobs.length)], rm.x + (Math.random() - 0.5) * rm.w, rm.y + (Math.random() - 0.5) * rm.h, th.tier);
					if (!e) continue;
					if (rm.k != undefined) e.trialRoom = rm.k;
					e.maxHp *= th.hard;
					e.hp = e.maxHp;
					e.dmgMult = 1 + (th.hard - 1) * 0.6;
					if (w.heroic) Bosses.heroicEnemy(e, false, th);
				}
			}
			for each (var tp:Object in w.trialProps || []) {
				var te:Enemy = spawnEnemy(tp.id, tp.x, tp.y, th.tier);
				if (te) { te.maxHp *= th.hard; te.hp = te.maxHp; }
			}
			msg("Raid: everything here is far tougher than anywhere else. Bring friends.", 0xff8080);
			saveCharacter();
		}

		// ------------------------------------------------------------ the Starfall Trial
		/** Chambers up to n are beaten: each one's portal on opens (where its master stood). */
		public function trialCleared(n:int, fresh:Boolean):void {
			var w:World = world;
			if (!w.trialExits || n <= w.trialCleared) return;
			for (var k:int = w.trialCleared; k < n; k++) {
				if (k + 1 >= w.trialExits.length) continue;
				var ex:Array = w.trialExits[k];
				addPortal(w, ex[0], ex[1], "trial", k, w.raid ? w.raid.color : 0xffd060, 0, 0, false, ex[0], ex[1]);
				if (fresh) {
					showBanner("A portal to " + w.raid.places[k + 1] + " opens!", w.raid.color, 3.5);
					msg("The chamber is beaten. Step through its portal to " + w.raid.places[k + 1] + " when you're ready: the next master wakes as you arrive.", w.raid.color);
					Sfx.play("portal");
					ring(ex[0], ex[1], w.raid.color, 30);
				}
			}
			w.trialCleared = n;
		}

		/** Trial dungeon k's guards are all dead: the seal to its master's arena breaks. */
		public function trialSeal(k:int, fresh:Boolean):void {
			var w:World = world;
			if (!w.trialArenas || !w.openGate(k) || !fresh) return;
			showBanner("The seal breaks! " + Data.ENEMIES[w.raid.stages[k][0]].name + " awaits.", w.raid.color, 3.5);
			msg("The guards are dead and the seal to " + w.raid.places[k] + " breaks. Its master wakes when you step into the arena.", w.raid.color);
			Sfx.play("portal");
			shake(0.5, 6);
		}

		/** Through chamber k's portal: online the server moves us (trialWarp), offline we go at once. */
		private function trialStep(k:int):void {
			var w:World = world;
			if (!w.trialArrive || k + 1 >= w.trialArrive.length || k >= w.trialCleared) return;
			if (net && net.online && !sync.isHost) { sync.trial(k); return; }
			var to:Array = w.trialArrive[k + 1];
			trialWarp(to[0], to[1], k + 1);
		}

		/** Landing in trial chamber k. */
		public function trialWarp(x:Number, y:Number, k:int):void {
			var w:World = world;
			if (!player || isNaN(x) || isNaN(y) || !w.raid) return;
			player.x = x; player.y = y;
			camX = x; camY = y;
			player.invulnT = Math.max(player.invulnT, 2);
			fadeA = 1; fadeTarget = 0;
			Sfx.play("portal");
			if (w.raid.places[k]) showBanner(w.raid.places[k], w.raid.color, 3);
			flash(0.3);
		}

		/** Host: start a stage, and when its bosses fall open the next seal and wake the next stage. */
		private function updateRaid(dt:Number):void {
			var w:World = world;
			var rd:Object = w.raid;
			if (!rd) return;
			if (rd.trial && w.trialArenas) {
				// a trial dungeon whose guards are all dead: its seal breaks
				for (var sk:int = 0; sk < w.gates.length; sk++) {
					if (!w.gates[sk] || !w.gates[sk].length) continue;
					var held:Boolean = false;
					for each (var ge:Enemy in enemies) if (!ge.dead && ge.trialRoom == sk) { held = true; break; }
					if (!held) trialSeal(sk, true);
				}
			}
			if (w.raidStage >= rd.stages.length) return;
			// (a stage ends when its bosses, and any objectives it has, are all down)
			if (w.raidStage >= 0) for each (var e:Enemy in enemies) if (!e.dead && (e.isBoss || e.def.stageFoe)) return;
			if (rd.trial) {
				// a trial: the beaten chamber's portal opens, and the next master waits for you in its arena
				if (w.raidStage >= 0 && w.trialCleared <= w.raidStage) trialCleared(w.raidStage + 1, true);
				if (w.raidStage + 1 < rd.stages.length && !w.inTrialArena(w.raidStage + 1, player.x, player.y)) { w.raidT = 2; return; }
			}
			w.raidT -= dt;
			if (w.raidT > 0) return;
			if (w.raidStage == rd.stages.length - 1) { w.raidStage++; return; }
			w.raidStage++;
			w.raidT = 2;
			var n:int = w.raidStage;
			var st:Array = rd.stages[n];
			var spots:Array = w.stageSpots[n] || [];
			var made:Array = [];
			for (var k:int = 0; k < st.length; k++) {
				var at:Array = spots[k] || spots[0] || [100.5, 100.5];
				var b:Enemy = spawnEnemy(st[k], at[0], at[1], World.DUNGEON_ZONE);
				if (b) made.push(b);
				if (b && k == 0 && b.isBoss) w.boss = b;
				// (the server does the same, with guards at their side on Honour Guard weeks)
				if (b && rd.twists) Bosses.twistEnemy(b, Bosses.vaultTwist(WikiWindow.week()), true);
				if (b && w.heroic) Bosses.heroicEnemy(b, true, rd.theme);
				// a chamber master's set-piece pieces (the structure itself rises in SetPieceDecor)
				if (b && b.def.setpiece) {
					b.props = [];
					for each (var sp:Object in Bosses.setPieceSpots(st[k], at[0], at[1], w)) {
						var pr:Enemy = spawnEnemy(sp.what, sp.x, sp.y, World.DUNGEON_ZONE);
						if (pr) b.props.push(pr);
					}
				}
			}
			// bosses fought together: each knows the others
			for each (var bb:Enemy in made) if (bb.def.bond) {
				bb.bonded = [];
				for each (var bo:Enemy in made) if (bo != bb && bo.def.bond) bb.bonded.push(bo);
			}
			raidStageReached(n);
			if (net.online) net.sendWorld("all", {t: "rstage", n: n});
		}

		/** Stage n has begun: every seal before it is open (also run by other players' games). */
		public function raidStageReached(n:int):void {
			var w:World = world;
			if (!w.raid) return;
			w.raidStage = Math.max(w.raidStage, n);
			var opened:Boolean = false;
			for (var k:int = 0; k < n; k++) if (w.openGate(k)) opened = true;
			if (opened) {
				showBanner("The way to " + w.raid.places[n] + " opens!", w.raid.color, 3.5);
				msg("A seal breaks. The way to " + w.raid.places[n] + " is open.", w.raid.color);
				Sfx.play("portal");
				shake(0.5, 6);
			} else raidStageBanner(n, w.raid);
			if (n == 0 && w.raid.twists) {
				var tw:Object = Bosses.vaultTwist(WikiWindow.week());
				msg("This week in the Vault: " + tw.name + ". " + tw.desc + " The fastest clears earn the Twistbreaker title.", 0x80e0ff);
			}
		}

		// ------------------------------------------------------------ atmosphere
		private var atmo:Shape;
		private var flashShape:Shape;
		private var atmoCol:uint = 0, atmoA:Number = 0;
		private var drawnCol:uint = 1, drawnA:Number = -1;

		/** A white flash over the view (lightning, big hits). */
		public function flash(a:Number):void {
			if (!opt("shake")) a *= 0.5;
			flashShape.alpha = Math.max(flashShape.alpha, a);
			flashShape.visible = true;
		}

		/** The colour the light takes in each place: warm beach, dim forests, violet Godlands, red raids... */
		private function atmoTarget():Array {
			if (world.raid && world.raidTint >= 0) return [Sprites.shade(world.raidTint, 0.45), 0.2];
			if (world.raid && world.chambers) {
				var tk:int = world.chamberAt(player.x, player.y);
				if (tk >= 0) return [[0x501000, 0x003038, 0x300038, 0x1a0c38][tk], tk == 3 ? 0.14 : 0.2];
			}
			if (world.raid) return world.raid.id == "storm" ? [0x001030, 0.18] : [0x500010, 0.16];
			if (world.kind == "dungeon") return [0x000010, 0.12];
			if (world.kind == "arena") return [0x300008, 0.12];
			// a Realm Siege: the sky over the whole realm burns
			if (world.kind == "realm" && siegePanel && siegePanel.active) return [0x3a0800, 0.22];
			if (world.kind == "abyss") return [0x1a0030, 0.2];
			if (world.kind != "realm") return [0x000000, 0];
			switch (world.zoneAt(player.x, player.y)) {
				case World.SHORE_ZONE: return [0xfff0c0, 0.04];
				case World.MID_ZONE: return [0x002010, 0.08];
				case World.HIGH_ZONE: return [0x302000, 0.06];
				case World.GOD_ZONE: return [0x2a0040, 0.15];
			}
			return [0x000000, 0];
		}

		private function updateAtmosphere(dt:Number):void {
			var t:Array = atmoTarget();
			var k:Number = Math.min(1, dt * 1.5);
			atmoA += (t[1] - atmoA) * k;
			atmoCol = mixCol(atmoCol, t[0], k);
			if (Math.abs(atmoA - drawnA) > 0.002 || atmoCol != drawnCol) {
				drawnA = atmoA; drawnCol = atmoCol;
				atmo.graphics.clear();
				if (atmoA > 0.003) {
					atmo.graphics.beginFill(atmoCol, atmoA);
					atmo.graphics.drawRect(0, 0, VIEW_W, VIEW_H);
					atmo.graphics.endFill();
				}
			}
			if (flashShape.visible) {
				flashShape.alpha -= dt * 1.8;
				if (flashShape.alpha <= 0) { flashShape.alpha = 0; flashShape.visible = false; }
			}
		}

		private static function mixCol(a:uint, b:uint, t:Number):uint {
			var r:int = ((a >> 16) & 255) + (((b >> 16) & 255) - ((a >> 16) & 255)) * t;
			var g:int = ((a >> 8) & 255) + (((b >> 8) & 255) - ((a >> 8) & 255)) * t;
			var bl:int = (a & 255) + ((b & 255) - (a & 255)) * t;
			return (r << 16) | (g << 8) | bl;
		}

		// ------------------------------------------------------------ ambient particles
		/** Weather and motes drifting through the view: {x, y, vx, vy, life, max, bd: [3 fades]}. */
		private var amb:Array = [];
		private var ambAcc:Number = 0;
		private static var ambBits:Object = {};

		/** A small dot or streak in three fading strengths. */
		private static function ambBit(kind:String, col:uint):Array {
			var key:String = kind + col;
			if (ambBits[key]) return ambBits[key];
			var out:Array = [];
			for each (var a:Number in [1, 0.6, 0.3]) {
				var w:int = kind == "rain" ? 2 : kind == "leaf" ? 5 : kind == "glint" || kind == "ember" ? 6 : kind == "snow" ? 3 : 4;
				var h:int = kind == "rain" ? 12 : kind == "leaf" ? 4 : kind == "glint" || kind == "ember" ? 6 : kind == "snow" ? 3 : 4;
				var bd:BitmapData = new BitmapData(w, h, true, 0);
				var c:uint = (uint(a * (kind == "rain" ? 150 : 230)) << 24) | col;
				if (kind == "glint") { bd.fillRect(new Rectangle(2, 0, 2, 6), c); bd.fillRect(new Rectangle(0, 2, 6, 2), c); }
				else if (kind == "ember") {
					// a soft glow with a bright core
					bd.fillRect(new Rectangle(1, 0, 4, 6), (uint(a * 90) << 24) | col);
					bd.fillRect(new Rectangle(0, 1, 6, 4), (uint(a * 90) << 24) | col);
					bd.fillRect(new Rectangle(2, 2, 2, 2), (uint(a * 255) << 24) | Sprites.tint(col, 0.5));
				}
				else if (kind == "snow") { bd.fillRect(new Rectangle(1, 0, 1, 3), c); bd.fillRect(new Rectangle(0, 1, 3, 1), c); }
				else bd.fillRect(bd.rect, c);
				out.push(bd);
			}
			ambBits[key] = out;
			return out;
		}

		/** Winter in the realm (1 December to 6 January, like the server's Grimsnow season): snow falls. */
		public static function winterNow():Boolean {
			var d:Date = new Date(), md:int = (d.month + 1) * 100 + d.date;
			return md >= 1201 || md <= 106;
		}

		/** What drifts through the air here: [kind, colours, per second]. */
		private function ambientKind():Array {
			if (world.raid) return world.raid.id == "storm" ? ["rain", [0xb0c8ff], 70] : ["ash", [0xa01020, 0x501010], 14];
			var snow:Boolean = winterNow();
			if (world.kind == "nexus") return snow ? ["snow", [0xffffff, 0xe0f0ff], 10] : ["mote", [0xffe080, 0xfff0c0], 4];
			if (world.kind == "arena") return ["ember", [0xff3040, 0xff8040], 10];
			// (Grimsnow brings a blizzard; the Warlord and the Pumpkin King bring fire)
			if (world.kind == "realm" && siegePanel && siegePanel.active) return siegePanel.wb.indexOf("Grimsnow") >= 0 ? ["snow", [0xffffff, 0xd8ecff, 0xb0d8ff], 45] : ["ember", [0xff7a1a, 0xff3010, 0xffb040], 16];
			if (world.kind == "realm" && snow && world.zoneAt(player.x, player.y) != World.GOD_ZONE) return ["snow", [0xffffff, 0xe0f0ff], 14];
			if (world.kind == "abyss") return ["ember", [0xa040ff, 0xd080ff, 0x6020c0], 16];
			if (world.kind == "dungeon") {
				var th:Object = world.theme;
				if (th && th.hazard == "lava") return ["ember", [0xff6020, 0xffa040], 12];
				if (th && th.hazard == "water") return ["mote", [0x80c0ff, 0xc0e0ff], 6];
				return ["mote", [0xa0a0b0, 0x707080], 5];
			}
			switch (world.zoneAt(player.x, player.y)) {
				case World.SHORE_ZONE: return ["mote", [0xfff0d0], 3];
				case World.LOW_ZONE: return ["leaf", [0x8ac040, 0xc0d050, 0x5a9a30], 5];
				case World.MID_ZONE: return ["leaf", [0x4a8a30, 0xd08030, 0x8a6020], 7];
				case World.HIGH_ZONE: return ["mote", [0xd0c090, 0xa09060], 6];
				case World.GOD_ZONE: return ["ember", [0xc060ff, 0xff70d0, 0xff9040], 18];
			}
			return null;
		}

		private function updateAmbient(dt:Number):void {
			var i:int;
			for (i = amb.length - 1; i >= 0; i--) {
				var a:Object = amb[i];
				a.life -= dt;
				if (a.life <= 0) { amb[i] = amb[amb.length - 1]; amb.length--; continue; }
				a.x += a.vx * dt; a.y += a.vy * dt;
				if (a.sway) a.x += Math.sin(time * 2 + a.sway) * dt * 0.6;
			}
			if (!opt("parts")) return;
			var k:Array = ambientKind();
			// water glints and bubbling lava near you (a few random tiles each frame)
			for (var tries:int = 0; tries < 4 && amb.length < 200; tries++) {
				var gx:int = int(viewX + (Math.random() - 0.5) * vw / TS), gy:int = int(viewY + (Math.random() - 0.5) * vh / TS);
				var gt:int = world.tileAt(gx, gy);
				if (gt == World.WATER && Math.random() < 0.3) amb.push({x: gx + Math.random(), y: gy + Math.random(), vx: 0.15, vy: 0, life: 0.7, max: 0.7, bd: ambBit("glint", 0xffffff)});
				else if (gt == World.LAVA) {
					if (Math.random() < 0.5) amb.push({x: gx + Math.random(), y: gy + Math.random(), vx: 0, vy: 0, life: 0.45, max: 0.45, bd: ambBit("glint", 0xffd040)});
					else amb.push({x: gx + Math.random(), y: gy + Math.random(), vx: (Math.random() - 0.5) * 0.4, vy: -1 - Math.random(), life: 1.2, max: 1.2, sway: Math.random() * 6,
						bd: ambBit("mote", Math.random() < 0.5 ? 0xff7020 : 0xffb040)});
				}
			}
			if (!k) return;
			ambAcc += dt * k[2];
			var cap:int = k[0] == "rain" || k[0] == "snow" ? 160 : 90;
			while (ambAcc >= 1) {
				ambAcc -= 1;
				if (amb.length >= cap) continue;
				var col:uint = k[1][int(Math.random() * k[1].length)];
				var p:Object = {x: viewX + (Math.random() - 0.5) * vw / TS * 1.1, y: viewY + (Math.random() - 0.5) * vh / TS * 1.1, bd: ambBit(k[0] == "ash" ? "mote" : k[0], col)};
				switch (k[0]) {
					case "rain": p.vx = -3; p.vy = 20; p.life = p.max = 0.45; p.y -= 3; break;
					case "leaf": p.vx = 0.4 + Math.random() * 0.6; p.vy = 0.9 + Math.random() * 0.6; p.life = p.max = 3 + Math.random() * 2; p.sway = Math.random() * 6; break;
					case "ember": p.vx = (Math.random() - 0.5) * 0.6; p.vy = -0.8 - Math.random() * 0.8; p.life = p.max = 2 + Math.random() * 1.5; p.sway = Math.random() * 6; break;
					case "ash": p.vx = (Math.random() - 0.5) * 0.4; p.vy = 0.5 + Math.random() * 0.4; p.life = p.max = 3 + Math.random() * 2; p.sway = Math.random() * 6; break;
					case "snow": p.vx = 0.3 + Math.random() * 0.4; p.vy = 1.0 + Math.random() * 0.8; p.life = p.max = 3 + Math.random() * 2; p.sway = Math.random() * 6; break;
					default: p.vx = (Math.random() - 0.5) * 0.4; p.vy = (Math.random() - 0.5) * 0.4; p.life = p.max = 2.5 + Math.random() * 2;
				}
				amb.push(p);
			}
		}

		// ---- cloud shadows: soft dark shapes drifting over the realms and the Nexus
		private static var cloudBds:Array;
		/** Where each cloud sits in a 64-tile square that repeats across the world. */
		private static const CLOUDS:Array = [[3, 5, 0], [27, 14, 1], [49, 3, 2], [14, 33, 2], [40, 41, 0], [58, 27, 1], [22, 55, 1], [51, 58, 2]];
		private static const CLOUD_PERIOD:Number = 64;

		private static function makeCloud(seed:int):BitmapData {
			var sh:Shape = new Shape();
			var r:Number = seed * 7 + 3;
			var rnd:Function = function():Number { r = (r * 9301 + 49297) % 233280; return r / 233280; };
			sh.graphics.beginFill(0x000000);
			for (var i:int = 0; i < 7; i++) {
				var a:Number = i / 7 * Math.PI * 2 + rnd();
				sh.graphics.drawEllipse(150 + Math.cos(a) * 70 * rnd() - 60, 95 + Math.sin(a) * 30 * rnd() - 38, 120 + rnd() * 50, 76 + rnd() * 24);
			}
			sh.graphics.endFill();
			var bd:BitmapData = new BitmapData(330, 200, true, 0);
			bd.draw(sh, null, new ColorTransform(1, 1, 1, 0.15));
			bd.applyFilter(bd, bd.rect, new Point(), new flash.filters.BlurFilter(28, 28, 2));
			return bd;
		}

		private function drawCloudShadows():void {
			if (world.kind != "realm" && world.kind != "nexus") return;
			if (!cloudBds) cloudBds = [makeCloud(1), makeCloud(2), makeCloud(3)];
			var t:Number = getTimer() / 1000;
			var drift:Number = t * 0.55;
			for each (var c:Array in CLOUDS) {
				// nearest repeat of this cloud to the camera
				var wx:Number = c[0] + drift, wy:Number = c[1] + drift * 0.35;
				wx += Math.round((viewX - wx) / CLOUD_PERIOD) * CLOUD_PERIOD;
				wy += Math.round((viewY - wy) / CLOUD_PERIOD) * CLOUD_PERIOD;
				var bd:BitmapData = cloudBds[c[2]];
				pt.x = int(scrX(wx, wy) - bd.width / 2);
				pt.y = int(scrY(wx, wy) - bd.height / 2);
				if (pt.x > vw || pt.y > vh || pt.x < -bd.width || pt.y < -bd.height) continue;
				canvas.copyPixels(bd, bd.rect, pt, null, null, true);
			}
		}

		private function drawAmbient():void {
			for each (var a:Object in amb) {
				var f:Number = a.life / a.max;
				// fade in over the first fifth of its life and out over the last third
				var lvl:int = f > 0.8 ? (f > 0.9 ? 2 : 1) : f > 0.33 ? 0 : f > 0.15 ? 1 : 2;
				var bd:BitmapData = a.bd[lvl];
				pt.x = scrX(a.x, a.y) - (bd.width >> 1);
				pt.y = scrY(a.x, a.y) - (bd.height >> 1);
				if (pt.x < -8 || pt.y < -8 || pt.x > vw + 8 || pt.y > vh + 8) continue;
				canvas.copyPixels(bd, bd.rect, pt, null, null, true);
			}
		}

		// ------------------------------------------------------------ kill streaks
		private var streakN:int = 0;
		public function get killStreak():int { return streakN; }
		private var streakT:Number = 0;
		private var streakTf:TextField;
		private var streakBar:Shape;
		private static const STREAK_TIME:Number = 3.5;
		private static const STREAK_NAMES:Object = {5: "Killing Spree", 10: "Rampage", 20: "Unstoppable", 35: "Godlike", 50: "Legendary", 75: "Mythical", 100: "Beyond Mortal"};

		/** Loot luck from your streak: +1% per kill, up to +30%. */
		private function streakBonus():int { return Math.min(30, streakN); }

		private function addStreak(e:Enemy):void {
			streakN++;
			streakT = STREAK_TIME;
			var nm:String = STREAK_NAMES[streakN];
			if (nm) {
				showBanner(nm + "!  x" + streakN, streakN >= 35 ? 0xff60ff : streakN >= 10 ? 0xff8040 : Ui.GOLD, 2);
				Sfx.play("level", 0.6);
				ring(player.x, player.y, streakN >= 35 ? 0xff60ff : Ui.GOLD, 22);
			}
		}

		private function updateStreak(dt:Number):void {
			if (streakN > 0) {
				streakT -= dt;
				if (streakT <= 0) endStreak();
			}
			var show:Boolean = streakN >= 3;
			streakTf.visible = show;
			streakBar.visible = show;
			if (!show) return;
			var txt:String = "x" + streakN + " STREAK  <font size='14' color='#e0e0e0'>+" + streakBonus() + "% loot</font>";
			if (streakTf.htmlText.indexOf("x" + streakN + " ") < 0) streakTf.htmlText = txt;
			streakTf.textColor = streakN >= 35 ? 0xff80ff : streakN >= 10 ? 0xffa060 : Ui.GOLD;
			var gr:* = streakBar.graphics;
			gr.clear();
			gr.beginFill(0x000000, 0.5); gr.drawRect(0, 0, 120, 4); gr.endFill();
			gr.beginFill(streakN >= 10 ? 0xffa060 : 0xffd75e); gr.drawRect(0, 0, 120 * Math.max(0, streakT / STREAK_TIME), 4); gr.endFill();
		}

		private function endStreak():void {
			if (streakN >= 10) {
				var gold:int = streakN * 5;
				addGold(gold);
				var best:int = int(Save.data.bestStreak || 0);
				var record:Boolean = streakN > best;
				if (record) { Save.data.bestStreak = streakN; Save.flush(); }
				msg("Streak over: " + streakN + " kills (+" + gold + " gold)" + (record ? "  New personal best!" : ""), record ? 0xff80ff : Ui.GOLD);
			}
			streakN = 0;
			streakT = 0;
		}

		// ------------------------------------------------------------ elites
		private static const ELITES:Array = ["Swift", "Armored", "Frenzied", "Giant", "Splitting", "Vampiric"];
		private var eliteLabels:Array = [];
		private var eliteTags:Array = [];

		public static function eliteCol(id:String):uint {
			return {Swift: 0x60e0ff, Armored: 0xc8c8d8, Frenzied: 0xff5040, Giant: 0xffb040, Splitting: 0x80ff60, Vampiric: 0xff3080}[id] || 0xffffff;
		}

		/** Host: turns a fresh monster into an elite with one trait (more health, double loot). */
		private function makeElite(e:Enemy, id:String = null):void {
			id = id || ELITES[int(Math.random() * ELITES.length)];
			e.elite = id;
			e.maxHp *= 2.5;
			switch (id) {
				case "Swift": e.spdMult = 1.7; break;
				case "Armored": e.defense += 15; e.maxHp *= 1.4; break;
				case "Frenzied": e.dmgMult *= 1.4; e.spdMult = 1.25; break;
				case "Giant": e.maxHp *= 2; e.dmgMult *= 1.2; break;
			}
			e.hp = e.maxHp;
		}

		/** Host: Vampiric elites heal over time. */
		private function updateElites(dt:Number):void {
			for each (var e:Enemy in enemies) {
				if (e.elite == "Vampiric" && !e.dead && !e.remote && e.hp < e.maxHp) e.hp = Math.min(e.maxHp, e.hp + e.maxHp * 0.03 * dt);
			}
		}

		/** A Splitting elite bursts into three ordinary copies. */
		/** Slimes burst into smaller slimes when they die. */
		private function splitSlime(e:Enemy):void {
			var sp:Object = e.def.splits;
			for (var k:int = 0; k < sp.n; k++) {
				var a:Number = k * Math.PI * 2 / sp.n + Math.random();
				spawnEnemy(sp.what, e.x + Math.cos(a) * 0.8, e.y + Math.sin(a) * 0.8, e.zone);
			}
		}

		private function splitElite(e:Enemy):void {
			for (var k:int = 0; k < 3; k++) {
				var a:Number = k * Math.PI * 2 / 3;
				spawnEnemy(e.defId, e.x + Math.cos(a) * 1.2, e.y + Math.sin(a) * 1.2, e.zone);
			}
			burst(e.x, e.y, eliteCol("Splitting"), 20);
		}

		// ------------------------------------------------------------ shrines
		private var buffTf:TextField;
		public static const BLESSINGS:Object = {
			might: ["Shrine of Might", "+30% damage", 0xff4040],
			haste: ["Shrine of Haste", "+35% speed", 0x40e0ff],
			fortune: ["Shrine of Fortune", "+25% loot luck", 0xffd040],
			vigor: ["Shrine of Vigor", "regenerate 4% HP a second", 0x50e070],
			arcana: ["Shrine of Arcana", "regenerate 10% MP a second", 0xb060ff]
		};

		/** Loot luck on top of gear Luck: your kill streak, the Shrine of Fortune and your pet. */
		/** Ironman and Hardcore heroes' extra loot luck (online the server adds it to its own rolls). */
		private function get modeLuck():int { return Data.findMode(player.mode).luck; }

		/**
		 * Every source of loot luck, as [what, how much] (the stats panel's breakdown). The
		 * first four the game reports (the server holds them to LUCK_REPORTED_MAX together);
		 * the rest the server adds itself.
		 */
		public function luckParts():Array {
			var p:Player = player;
			var out:Array = [["Luck on gear and skills", p.frt], ["Kill streak", streakBonus()],
				["Blessings", p.buffs.fortune > 0 ? 25 : 0], ["Pet", Data.petLuck(pet)]];
			var md:Object = p.mode ? Data.findMode(p.mode) : null;
			if (md && md.luck) out.push([md.name + " hero", int(md.luck)]);
			if (net && net.online) {
				if (Online.welcome && Online.welcome.vip) out.push(["VIP", 15]);
				out.push(["Ascendant Fortune", Data.ascRank(Save.data.asc, "fortune") * 3]);
				out.push(["Realm Leaders", leaderLuck()]);
				if (Player.deepBoons) out.push(["Abyss boons", Data.deepBoonLuck(Player.deepBoons)]);
			}
			return out;
		}
		/** Most loot luck the server takes from what the game reports (gear, streak, shrine and pet together). */
		public static const LUCK_REPORTED_MAX:int = 160;
		/** Your total loot luck (what the server rolls your drops with). */
		public function totalLuck():int {
			var parts:Array = luckParts(), n:int = 0;
			for (var i:int = 0; i < parts.length; i++) n += i < 4 ? 0 : int(parts[i][1]);
			var rep:int = 0;
			for (i = 0; i < 4; i++) rep += int(parts[i][1]);
			return n + Math.max(0, Math.min(LUCK_REPORTED_MAX, rep));
		}
		/** The Realm Leaders' loot luck, when your guild leads (the server says so, wherever you are). */
		private function leaderLuck():int { return leaders && leaders.me ? int(leaders.luck) : 0; }
		/** The Realm Leaders' extra XP (0.1 = +10%). */
		public function leaderXp():Number { return leaders && leaders.me ? Number(leaders.xp) / 100 : 0; }

		/** The server says who leads the realms (and when it changes hands, everyone hears). */
		public function setLeaders(l:Object):void {
			var was:Boolean = leaders && leaders.me;
			leaders = l;
			if (l && l.me && !was) { Sfx.play("fanfare"); showBanner("Your guild leads the realms!", 0xffd75e, 4); }
		}

		private function lootLuck():int { return streakBonus() + (player.buffs.fortune > 0 ? 25 : 0) + Data.petLuck(pet); }

		// ------------------------------------------------------------ crates and mimics
		/** A crate breaks; one in eight was a Mimic all along (the world host decides). */
		private function crateBroken(e:Enemy, mine:Boolean, remote:Boolean):void {
			burst(e.x, e.y, 0xa0703a, 14);
			if (remote || Math.random() > 0.12) return;
			var m:Enemy = spawnEnemy("mimic", e.x, e.y, e.zone);
			if (!m) return;
			m.maxHp = m.hp = Data.mimicHp(e.zone);
			m.dmgMult = Data.mimicDmg(e.zone);
			showBanner("It's a Mimic!", 0xff4040, 2.5);
			shake(0.3, 6);
			Sfx.play("boss", 0.6);
		}

		/** What's in a crate: mostly a little gold, sometimes potions. */
		private function crateLoot(zone:int):Array {
			var r:Number = Math.random();
			if (r < 0.55 || serverLoot) {
				// (online the server rolls the crate's items; the gold is counted here)
				if (r >= 0.55) return [];
				var gold:int = (8 + int(Math.random() * 18)) * (Math.max(0, zone) + 1);
				addGold(gold);
				floatText(player.x, player.y - 1.4, "+" + gold + " gold", Ui.GOLD);
				return [];
			}
			if (r < 0.85) return [Data.makePotion(Math.random() < 0.5 ? "hp" : "mp")];
			return [Data.makePotion("stat", Data.randomStat())];
		}

		/** Mimics guard the good stuff. */
		private function mimicLoot():Array {
			var out:Array = [Data.makePotion("stat", Data.randomStat())];
			if (Math.random() < 0.4) out.push(Data.makeForSlot(player.cls, int(Math.random() * 4), 7, null));
			return out;
		}

		// ------------------------------------------------------------ loot beams
		private static const BEAM_BAGS:Array = ["bag_white", "bag_fabled", "bag_legendary", "bag_relic", "bag_godly"];
		private static var beams:Object = {};

		/** A soft column of light (two frames that pulse). */
		private static function lootBeam(col:uint, frame:int):BitmapData {
			var key:String = col + "_" + frame;
			if (beams[key]) return beams[key];
			var w:int = 18, h:int = 170;
			var bd:BitmapData = new BitmapData(w, h, true, 0);
			var peak:Number = frame ? 0.85 : 0.7;
			for (var y:int = 0; y < h; y++) {
				var f:Number = y / h;
				var a:Number = peak * (0.15 + 0.85 * f);
				bd.fillRect(new Rectangle(0, y, w, 1), (uint(a * 60) << 24) | col);
				bd.fillRect(new Rectangle(4, y, w - 8, 1), (uint(a * 140) << 24) | col);
				bd.fillRect(new Rectangle(7, y, w - 14, 1), (uint(a * 230) << 24) | Sprites.tint(col, 0.6));
			}
			beams[key] = bd;
			return bd;
		}

		// ------------------------------------------------------------ treasure goblin
		private var goblinT:Number = 90 + Math.random() * 120;

		/** Host: now and then a Treasure Goblin pops up near a player and runs. It escapes after 30 seconds. */
		private function updateGoblin(dt:Number):void {
			for (var i:int = enemies.length - 1; i >= 0; i--) {
				var g:Enemy = enemies[i];
				if (!g.def.goblin || g.dead) continue;
				g.age += dt;
				if (g.age > 30) {
					burst(g.x, g.y, 0xffe060, 30);
					msg("The Treasure Goblin escaped with its loot!", 0xc0a040);
					removeEnemyAt(i);
				}
				return;
			}
			if (world.closeT > 0) return;
			goblinT -= dt;
			if (goblinT > 0) return;
			goblinT = 150 + Math.random() * 150;
			var spots:Array = playerSpots();
			var who:Object = spots[int(Math.random() * spots.length)];
			for (var tries:int = 0; tries < 20; tries++) {
				var a:Number = Math.random() * Math.PI * 2, r:Number = 9 + Math.random() * 4;
				var gx:Number = who.x + Math.cos(a) * r, gy:Number = who.y + Math.sin(a) * r;
				var z:int = world.zoneAt(gx, gy);
				if (z < World.LOW_ZONE || z > World.GOD_ZONE || !world.canStand(gx, gy, 0.4, true)) continue;
				var gob:Enemy = spawnEnemy("loot_goblin", gx, gy, z);
				if (!gob) return;
				gob.maxHp = gob.hp = 800 + z * 900;
				showBanner("A Treasure Goblin appears!", 0xffe060, 2.5);
				msg("A Treasure Goblin is nearby! Catch it before it escapes (30s).", 0xffe060);
				Sfx.play("rare", 0.7);
				return;
			}
		}

		private function goblinDown(e:Enemy, mine:Boolean):void {
			showBanner("Treasure Goblin slain!", 0xffe060, 3);
			ring(e.x, e.y, 0xffe060, 36);
			burst(e.x, e.y, 0xffe060, 40);
			Sfx.play("rare");
			if (mine) {
				var gold:int = e.def.gold * (Math.max(0, e.zone) + 1);
				addGold(gold);
				floatText(e.x, e.y - 1.6, "+" + gold + " gold", Ui.GOLD);
			}
		}

		/** The goblin's sack: potions, a Runed item for your class, a good chance of a Star Shard. */
		private function goblinLoot(zone:int):Array {
			var out:Array = [];
			var cls:Object = player.cls;
			out.push(Data.makeForSlot(cls, int(Math.random() * 4), 7, null));
			out.push(Data.makePotion("stat", Data.randomStat()));
			out.push(Data.makePotion("stat", Data.randomStat()));
			if (Math.random() < 0.25) out.push(Data.makeForSlot(cls, int(Math.random() * 4), 7, null));
			for each (var it:Object in Data.rollLoot(Data.ENEMIES.loot_goblin, zone, player.cls, player.frt + 40)) out.push(it);
			return out;
		}

		/** The Star Throne's sky: shooting stars streak past, and motes of starlight drift up off the islands. */
		private var shootT:Number = 0;
		private function updateStarSky(dt:Number):void {
			if (!world.skyRect || !world.inSky(int(player.x), int(player.y)) || !opt("parts") || parts.length > 340) return;
			shootT -= dt;
			if (shootT <= 0) {
				shootT = 0.5 + Math.random() * 1.4;
				var sx:Number = player.x + (Math.random() - 0.5) * 26, sy:Number = player.y - 9 - Math.random() * 4;
				var va:Number = 0.6 + Math.random() * 0.5, sp:Number = 12 + Math.random() * 8;
				var head:BitmapData = Sprites.glow(0xfff6d0), tail:BitmapData = Sprites.glow(0xc8b0ff);
				for (var k:int = 0; k < 7; k++) parts.push(new Particle(sx - Math.cos(va) * k * 0.35, sy - Math.sin(va) * k * 0.35, Math.cos(va) * sp, Math.sin(va) * sp, 0.7 - k * 0.07, k == 0 ? head : tail));
			}
			if (Math.random() < 0.35) {
				var mx:Number = player.x + (Math.random() - 0.5) * 22, my:Number = player.y + (Math.random() - 0.5) * 14;
				if (world.walkable(mx, my)) parts.push(new Particle(mx, my, 0, -0.5 - Math.random() * 0.5, 1.2, Sprites.glow(Math.random() < 0.5 ? 0xffe8a0 : 0xd8c8ff)));
			}
		}

		/** Heart of the Storm: lightning keeps striking near you (dodge the circles). */
		private var lightningT:Number = 0;
		private function updateLightning(dt:Number):void {
			if (!world.raid || world.raid.id != "storm" || player.hp <= 0) return;
			lightningT -= dt;
			if (lightningT > 0) return;
			lightningT = 1.4 + Math.random() * 1.2;
			var lx:Number = player.x + (Math.random() - 0.5) * 6, ly:Number = player.y + (Math.random() - 0.5) * 6;
			var self:Game = this;
			addMarker(lx, ly, 1.6, 1.1, 0xffff80, function():void {
				self.areaHit(lx, ly, 1.6, 120, "Lightning", "paralyzed", 0xffff80, "lightning strike");
				self.flash(0.22);
				Sfx.play("hit", 0.5);
			});
		}

		public function raidStageBanner(n:int, rd:Object = null):void {
			rd = rd || world.raid;
			if (!rd || !rd.stages[n]) return;
			var nm:String = Data.ENEMIES[rd.stages[n][0]].name;
			showBanner((n == rd.stages.length - 1 ? "Final stage: " : "Stage " + (n + 1) + ": ") + nm, rd.color, 3.5);
			if (Data.ENEMIES[rd.stages[n][0]].hint) msg(Data.ENEMIES[rd.stages[n][0]].hint, 0xffb0ff);
			Sfx.play("boss");
			shake(0.4, 6);
		}

		/** Where a closing realm sends everyone (the same place for everyone online). */
		private function finaleFor(w:World):String {
			var ids:Array = Bosses.FINALES;
			if (w.seed) return ids[w.seed % ids.length];
			return ids[int(Math.random() * ids.length)];
		}

		private function itemButton(item:Object, x:int, y:int, onClick:Function):Sprite {
			var b:Sprite = new Sprite();
			b.graphics.lineStyle(1, 0x1a1a1a);
			b.graphics.beginFill(0x545454);
			b.graphics.drawRoundRect(0, 0, 48, 48, 10, 10);
			b.graphics.endFill();
			var bmp:Bitmap = new Bitmap(Sprites.icon(item));
			bmp.x = int((48 - bmp.width) / 2); bmp.y = int((48 - bmp.height) / 2);
			b.addChild(bmp);
			var tag:TextField = Ui.text(12, Data.tierColor(item), true, "right", 30, true);
			tag.text = Data.tierLabel(item);
			tag.x = 15; tag.y = 29;
			b.addChild(tag);
			b.x = x; b.y = y;
			b.buttonMode = true;
			b.mouseChildren = false;
			b.addEventListener(MouseEvent.CLICK, function(ev:*):void { onClick(); });
			return b;
		}

		// ------------------------------------------------------------- daily quests
		/**
		 * The server's quests, when it keeps them (it counts its own kills, so they can't be faked):
		 * {list: [{text, p, goal, gold, onrane, claimed, weekly, i}], dayLeft, weekLeft (ms when sent)}.
		 */
		private var serverQuests:Object;
		private var questsAt:int = 0;
		/** The restart countdown at the top of the screen, and the last second it was shown at. */
		private var restartTf:TextField;
		private var restartLast:int = -1;

		/** Shows the countdown to a server restart, with warnings in chat as it gets close. */
		private function updateRestart():void {
			if (!restartTf) return;
			if (!Online.restartAt) { if (restartTf.text) restartTf.text = ""; restartLast = -1; return; }
			var left:int = Math.max(0, Math.ceil((Online.restartAt - getTimer()) / 1000));
			if (left == restartLast) return;
			var before:int = restartLast;
			restartLast = left;
			restartTf.htmlText = "Server restart in " + int(left / 60) + ":" + (left % 60 < 10 ? "0" : "") + left % 60 +
				(left <= 120 ? "<font size='12' color='#e8e0c8'>   no new events</font>" : "");
			restartTf.textColor = left <= 30 ? 0xff7060 : 0xffd75e;
			// warnings as it crosses each minute, 30 and 10 seconds (and right away when it starts)
			var marks:Array = [600, 540, 480, 420, 360, 300, 240, 180, 120, 60, 30, 10];
			for each (var mk:int in marks) {
				if (!(left <= mk && (before < 0 ? left > mk - 2 : before > mk))) continue;
				var when:String = mk >= 60 ? (mk / 60) + " minute" + (mk == 60 ? "" : "s") : mk + " seconds";
				msg("The server restarts for an update in " + when + "." + (mk == 120 ? " No new realm events will start." : mk <= 30 ? " Finish up!" : ""), 0xffd75e);
				if (mk == 300 || mk == 60 || mk == 30 || mk == 10) showBanner("Restart in " + when, 0xffd75e, 2.5);
				Sfx.play("portal", 0.6);
				break;
			}
			if (before < 0 && left > 600) msg("The server will restart for an update in " + Math.ceil(left / 60) + " minutes.", 0xffd75e);
		}

		/** The quest tracker under the connection status. */
		private var trackerTf:TextField;
		private var trackerBg:Shape;

		/** True when the server keeps the quests (online on a server that runs the monsters). */
		private function get serverKeepsQuests():Boolean { return net && net.online && Online.welcome && Online.welcome.serverMonsters; }

		/** Today in UTC (2026-10-08), the day the quests change on. */
		private static function today():String {
			var d:Date = new Date();
			return d.fullYearUTC + "-" + (d.monthUTC < 9 ? "0" : "") + (d.monthUTC + 1) + "-" + (d.dateUTC < 10 ? "0" : "") + d.dateUTC;
		}
		/** This week (Monday to Sunday, UTC), numbered like the server does. */
		private static function thisWeek():String { return String(int((Math.floor(new Date().time / 86400000) + 3) / 7)); }

		/** Offline: today's 3 quests and the week's, kept in the save. */
		public function questState():Object {
			var st:Object = Save.data.quests;
			var day:String = today(), week:String = thisWeek();
			if (!st || st.day != day || !st.list) {
				var list:Array = [];
				for each (var dq:Object in Data.dailyQuests(day)) list.push({id: dq.id, arg: dq.arg, progress: 0, claimed: false});
				st = {day: day, list: list, week: st ? st.week : null, w: st ? st.w : null};
			}
			if (st.week != week || !st.w) {
				st.week = week;
				st.w = {id: Data.weeklyQuest(week).id, arg: "", progress: 0, claimed: false};
			}
			Save.data.quests = st;
			return st;
		}

		/** The quests to show: [{text, p, goal, gold, onrane, claimed, weekly, i, ref}]. */
		public function questList():Array {
			if (serverKeepsQuests) return serverQuests ? serverQuests.list : [];
			var st:Object = questState(), out:Array = [];
			var all:Array = st.list.concat([st.w]);
			for (var k:int = 0; k < all.length; k++) {
				var qs:Object = all[k], q:Object = Data.quest(qs.id);
				if (!q) continue;
				var weekly:Boolean = k == all.length - 1;
				out.push({text: Data.questText(q, qs.arg), p: qs.progress, goal: q.goal, gold: q.gold, onrane: q.onrane, claimed: qs.claimed,
					weekly: weekly, i: weekly ? 0 : k, ref: qs});
			}
			return out;
		}

		/** "5h 12m" until the daily (or weekly) quests change. */
		private function questTimeLeft(weekly:Boolean):String {
			var ms:Number;
			if (serverQuests && serverKeepsQuests) ms = (weekly ? serverQuests.weekLeft : serverQuests.dayLeft) - (getTimer() - questsAt);
			else {
				var now:Number = new Date().time, days:Number = Math.floor(now / 86400000);
				ms = weekly ? (int((days + 3) / 7) * 7 - 3 + 7) * 86400000 - now : (days + 1) * 86400000 - now;
			}
			var m:int = Math.max(0, int(ms / 60000));
			return (m >= 1440 ? int(m / 1440) + "d " : "") + int(m / 60) % 24 + "h " + m % 60 + "m";
		}

		public function questEvent(id:String, n:int = 1):void {
			achievementEvent(id, n);
			guideEvent(id, n);
			// online, the server counts quests from what it sees
			if (serverKeepsQuests) return;
			var st:Object = questState();
			for each (var qs:Object in st.list.concat([st.w])) {
				var q:Object = Data.quest(qs.id);
				if (!q || qs.claimed || qs.progress >= q.goal) continue;
				if (!(q.ev == "event" ? id == "event:" + qs.arg : q.ev == id)) continue;
				qs.progress = Math.min(q.goal, qs.progress + n);
				if (qs.progress >= q.goal) {
					msg("Quest complete: " + Data.questText(q, qs.arg) + "! Claim it at the Quest Board.", 0x9cff7a);
					Sfx.play("coin");
					Save.flush();
				}
			}
			refreshTracker();
		}

		/** The server sent our quests (on login, and whenever they move on). */
		public function questsArrived(q:Object):void {
			serverQuests = q;
			questsAt = getTimer();
			if (openStation && openStation.kind == "quests") refreshStation();
			refreshTracker();
		}

		/** The server says a quest was just finished. */
		public function questComplete(text:String):void {
			msg(text, 0x9cff7a);
			showBanner("Quest complete!", 0x9cff7a, 2);
			Sfx.play("coin");
		}

		/** The server paid out a quest: take its gold and Aether. */
		public function questClaimed(m:Object):void {
			shopWaiting = false;
			guideEvent("claim");
			Save.data.gold = int(m.gold);
			Save.data.onrane = int(m.onrane);
			Save.data.tradeSeq = int(m.seq);
			saveCharacter();
			Save.flush();
			if (m.q) questsArrived(m.q);
			var got:Object = m.got || {};
			msg("Quest reward: " + (got.gold ? got.gold + " gold " : "") + (got.onrane ? got.onrane + " Aether" : ""), Ui.GOLD);
			Sfx.play("rare");
			refreshStation();
		}

		/** The little list of quests under the connection status. */
		// ------------------------------------------------------------- getting started
		/** The new player's path, one step at a time: [id, what to do, how many]. */
		private static const GUIDE:Array = [
			["realm", "Step into a realm portal in the Nexus", 1],
			["kills", "Slay monsters", 15],
			["landmark", "Clear a landmark (follow the gold arrow)", 1],
			["loot", "Take an item from a loot bag", 1],
			["level5", "Reach level 5 (head inland for stronger foes)", 1],
			["events", "Defeat a realm event boss (magenta on the minimap)", 1],
			["dungeon", "Clear a dungeon (event bosses often leave a portal)", 1],
			["claim", "Claim a finished quest at the Quest Board in the Nexus", 1],
			["level20", "Reach level 20, then max your stats with potions", 1]
		];

		/** Which step a new account is on (GUIDE.length when done). Veterans skip it. */
		private function get guideStep():int {
			if (Save.data.guide === undefined) {
				var veteran:Boolean = int(Save.data.deaths || 0) > 0;
				for (var c:String in Save.data.bestLevel || {}) if (int(Save.data.bestLevel[c]) >= 10) veteran = true;
				Save.data.guide = veteran ? GUIDE.length : 0;
				Save.data.guideV = 2;
			}
			// (the landmark step came in as the third: anyone already past the second moves along one)
			if (int(Save.data.guideV) < 2) { if (int(Save.data.guide) >= 2) Save.data.guide = int(Save.data.guide) + 1; Save.data.guideV = 2; }
			return int(Save.data.guide);
		}

		private static function guideIndex(id:String):int {
			for (var k:int = 0; k < GUIDE.length; k++) if (GUIDE[k][0] == id) return k;
			return -1;
		}

		/** Something happened that a getting-started step might be waiting for. */
		public function guideEvent(ev:String, n:int = 1):void {
			var k:int = guideStep;
			if (k >= GUIDE.length) return;
			var st:Array = GUIDE[k];
			if (st[0] == "level5" && player) { if (player.level < 5) return; }
			else if (st[0] == "level20" && player) { if (player.level < Player.MAX_LEVEL) return; }
			else if (st[0] != ev) return;
			Save.data.guideN = int(Save.data.guideN || 0) + n;
			if (Save.data.guideN < st[2]) { refreshTracker(); return; }
			Save.data.guideN = 0;
			Save.data.guide = k + 1;
			Save.flush();
			Sfx.play("coin");
			if (k + 1 >= GUIDE.length) {
				showBanner("You've learned the ropes!", Ui.GOLD, 4);
				msg("Getting started: done! Now: realm events and the Dark Elder, raids from the Raid Table, the Starfall Vault's weekly twist, the Marketplace and the Fame Store. Good luck out there.", Ui.GOLD);
			} else {
				msg("Getting started: " + st[1] + " - done! Next: " + GUIDE[k + 1][1] + ".", 0x9cff7a);
				// a level step may already be met
				if (GUIDE[k + 1][0].indexOf("level") == 0) guideEvent("level");
			}
			refreshTracker();
		}

		public function refreshTracker():void {
			if (!trackerTf) return;
			if (!opt("tracker") || !world) { trackerTf.htmlText = ""; trackerBg.graphics.clear(); return; }
			var lines:Array = [];
			var gk:int = guideStep;
			if (gk < GUIDE.length) {
				var gs:Array = GUIDE[gk];
				lines.push("<font color='#80e0ff' size='11'>G E T T I N G   S T A R T E D   " + (gk + 1) + "/" + GUIDE.length + "</font>");
				lines.push(gs[1] + (gs[2] > 1 ? "  <font color='#b8b8c0'>" + int(Save.data.guideN || 0) + "/" + gs[2] + "</font>" : ""));
			}
			// (a new hero sees only the guide until level 5: the day's quests are for the realm's middle and beyond)
			var early:Boolean = gk < GUIDE.length && gk <= guideIndex("level5");
			if (early) lines.push("<font color='#9a90b0' size='11'>Daily quests show up at level 5 (they count already).</font>");
			for each (var qe:Object in early ? [] : questList()) {
				if (qe.claimed) continue;
				var tag:String = qe.weekly ? "<font color='#d090ff'>Weekly: </font>" : "";
				if (qe.p >= qe.goal) lines.push(tag + "<font color='#9cff7a'>" + qe.text + " - done! Claim it in the Nexus</font>");
				else lines.push(tag + qe.text + "  <font color='#b8b8c0'>" + Ui.commas(qe.p) + "/" + Ui.commas(qe.goal) + "</font>");
			}
			var qi:int = gk < GUIDE.length ? 2 : 0;
			if (lines.length > qi) lines.splice(qi, 0, "<font color='#f2d68a' size='11'>Q U E S T S</font>");
			trackerTf.htmlText = lines.join("\n");
			// a glass panel fitted to the text, with a gold rule down its right edge
			var tg:* = trackerBg.graphics;
			tg.clear();
			// (no panel behind it: just a thin gold rule down its left edge)
			if (lines.length) {
				tg.beginFill(Hud.GOLD, 0.7);
				tg.drawRect(trackerTf.x - 5, trackerTf.y + 3, 2, trackerTf.textHeight);
				tg.endFill();
			}
		}

		/** Account achievement progress: {counts: {event: n}, done: {id: true}}. */
		private function achState():Object {
			var a:Object = Save.data.ach;
			if (!a) a = Save.data.ach = {counts: {}, done: {}};
			return a;
		}

		private function achievementEvent(ev:String, n:int):void {
			var a:Object = achState();
			a.counts[ev] = int(a.counts[ev] || 0) + n;
			for each (var ach:Object in Data.ACHIEVEMENTS) {
				if (ach.ev != ev || a.done[ach.id] || a.counts[ev] < ach.goal) continue;
				a.done[ach.id] = true;
				if (ach.gold) addGold(ach.gold);
				if (ach.onrane) addOnrane(ach.onrane);
				showBanner("Achievement: " + ach.name, 0xffd75e, 3);
				msg("Achievement unlocked: " + ach.name + " (" + ach.desc + ")  +" + ach.gold + " gold" + (ach.onrane ? " +" + ach.onrane + " Aether" : ""), 0xffd75e);
				Sfx.play("rare", 0.7);
				Save.flush();
			}
		}

		private function claimFn(qe:Object):Function {
			return function():void {
				if (qe.claimed || shopWaiting) return;
				// online the server pays out (it checks the quest really is finished)
				if (serverKeepsQuests) {
					if (net.shopRequest({t: "questClaim", w: qe.weekly ? 1 : 0, i: qe.i})) shopWaiting = true;
					return;
				}
				var qs:Object = qe.ref;
				if (!qs || qs.claimed) return;
				qs.claimed = true;
				if (qe.gold) addGold(qe.gold);
				if (qe.onrane) addOnrane(qe.onrane);
				Save.flush();
				msg("Quest reward: " + (qe.gold ? qe.gold + " gold " : "") + (qe.onrane ? qe.onrane + " Aether" : ""), Ui.GOLD);
				Sfx.play("rare");
				refreshStation();
				refreshTracker();
			};
		}

		/** Which Starforge tab is open: "forge" or "reroll". */
		private var forgeMode:String = "forge";

		private function forgeTabFn(mode:String):Function {
			return function():void { forgeMode = mode; refreshStation(); };
		}

		/** The rune picked for the next stat reroll (its inventory slot), or -1. */
		private var rerollRune:int = -1;
		private function runeFn(slot:int):Function { return function():void { rerollRune = rerollRune == slot ? -1 : slot; refreshStation(); }; }

		/** Fortune's Anvil: the item picked (inventory slot), or -1. */
		private var anvilSel:int = -1;
		private function anvilPickFn(slot:int):Function { return function():void { anvilSel = slot; refreshStation(); }; }
		private function anvilStrike():void {
			var it:Object = anvilSel >= 0 ? player.inv[anvilSel] : null;
			if (!it || shopWaiting) return;
			var why:String = Data.anvilBlock(it);
			if (why) { msg(why, 0xff8080); return; }
			if (gold < Data.anvilCost(it)) { msg("Striking that costs " + Ui.commas(Data.anvilCost(it)) + " gold.", 0xff8080); return; }
			if (!net.online) { msg("The Anvil is on the server: play online.", 0xff8080); return; }
			if (net.shopRequest({t: "anvil", slot: anvilSel})) shopWaiting = true;
		}

		/** The server struck the item. */
		private function anvilDone(m:Object):void {
			if (m.anvil == "up") { showBanner("The Anvil rings! " + m.now, 0x80ff80, 3); Sfx.play("rare"); burst(player.x, player.y, 0x80ff80, 26); }
			else if (m.anvil == "down") { msg("The Anvil groans... " + m.was + " became " + m.now + ".", 0xffb040); Sfx.play("hit"); burst(player.x, player.y, 0xffb040, 12); }
			else { msg("CRACK! " + m.was + " shattered on the Anvil.", 0xff6060); Sfx.play("hurt"); shake(0.3, 6); burst(player.x, player.y, 0xff6060, 20); anvilSel = -1; }
		}

		private function rerollFn(slot:int, what:String):Function {
			return function():void { reroll(slot, what); };
		}

		/** Starforge reroll: a weapon's prefix for gold, or a special item's bonus stats for Aether. */
		private function reroll(slot:int, what:String):void {
			var item:Object = player.inv[slot];
			if (!item || shopWaiting) return;
			if (what == "form" ? !Data.canRerollForm(item) : !Data.canRerollStats(item)) return;
			if (what == "form" && gold < Data.REROLL_FORM_GOLD) { msg("You need " + Data.REROLL_FORM_GOLD + " gold for a new prefix.", 0xff8080); return; }
			if (what == "stats" && onrane < Data.REROLL_STATS_AETHER) { msg("You need " + Data.REROLL_STATS_AETHER + " Aether to reroll stats.", 0xff8080); return; }
			var useRune:Boolean = what == "stats" && rerollRune >= 0 && player.inv[rerollRune] && player.inv[rerollRune].kind == "rune";
			if (useRune && !Data.canUseRune(item, player.inv[rerollRune].sub)) { msg("A " + player.inv[rerollRune].name + " can't be used on that item.", 0xff8080); return; }
			if (net.shopRequest(useRune ? {t: "reroll", slot: slot, what: what, rune: rerollRune} : {t: "reroll", slot: slot, what: what})) { shopWaiting = true; if (useRune) rerollRune = -1; return; }
			var n:Object = what == "form" ? Data.rerollForm(item) : Data.rerollStats(item);
			if (what == "form") addGold(-Data.REROLL_FORM_GOLD); else addOnrane(-Data.REROLL_STATS_AETHER);
			player.inv[slot] = n;
			Save.flush();
			rerolled(n.name);
			saveCharacter();
			refreshStation();
		}

		private function rerolled(name:String):void {
			Sfx.play("rare");
			msg("The Starforge hums... " + name + " is reforged.", 0xc080ff);
			floatText(player.x, player.y - 1.4, "Rerolled!", 0xc080ff);
			burst(player.x, player.y, 0xc080ff, 18);
		}

		private function forgeFn(slot:int):Function {
			return function():void { forge(slot); };
		}

		// ------------------------------------------------------------- pets
		public function get pet():Object { return Save.data.pet; }

		/** The pet trails behind the player and heals HP / MP every few seconds. */
		private function updatePet(dt:Number):void {
			var pt:Object = pet;
			if (!pt) return;
			var dx:Number = player.x - petX, dy:Number = player.y - petY;
			var d:Number = Math.sqrt(dx * dx + dy * dy);
			if (d > 10) { petX = player.x - 1; petY = player.y + 0.5; d = 0; }
			petMoving = d > 1.4;
			if (petMoving) {
				var sp:Number = Math.min(d - 1.2, (4 + 5.6 * (player.spd / 75)) * 1.15 * dt);
				petX += dx / d * sp; petY += dy / d * sp;
			}
			// the pet fights too: a shot at the nearest monster about once a second
			petShootT -= dt;
			petSkill(pt, dt);
			if (petShootT <= 0 && !world.isSafe(petX, petY) && player.hp > 0) {
				var range:Number = Data.petRange(pt);
				var target:Enemy = null, best:Number = range * range;
				for each (var e:Enemy in enemies) {
					if (e.dead || e.def.crate) continue;
					var ex:Number = e.x - petX, ey:Number = e.y - petY;
					if (ex * ex + ey * ey < best) { best = ex * ex + ey * ey; target = e; }
				}
				petShootT = target ? Data.petShotGap(pt) : 0.25;
				if (target) {
					var look:Array = Data.PET_SHOTS[pt.species] || ["orb", 0xffffff];
					var n:int = Data.petShots(pt), aim:Number = Math.atan2(target.y - petY, target.x - petX);
					// (Acid Ooze's blobs eat through Defense)
					var fx:String = pt.species == "slime" && Data.petPath(pt) == "b" ? "acid" : "shard";
					for (var k:int = 0; k < n; k++) {
						var ps:Projectile = new Projectile(petX, petY - 0.3, aim + (k - (n - 1) / 2) * 0.18, 11, range / 11 + 0.1, Data.petAttack(pt), false, 0.25 + Data.petStage(pt) * 0.04,
							Sprites.projectile(look[0], look[1], 3), false, player.name, fx);
						ps.trailCol = look[1];
						shots.push(ps);
					}
				}
			}
			petHealT -= dt;
			if (petHealT <= 0) {
				petHealT = 3;
				if (inNexus || player.hp <= 0) return;
				var h:int = Math.min(Data.petHeal(pt), player.maxHp - player.hp);
				var m:int = Math.min(Data.petMagic(pt), player.maxMp - player.mp);
				if (h > 0 && player.status.bleeding <= 0) {
					player.hp += h;
					if (opt("dmg")) floatText(player.x, player.y - 1.2, "+" + h, 0x60ff60);
				}
				if (m > 0) player.mp += m;
				if (h > 0 || m > 0) burst(petX, petY - 0.3, 0x60ff90, 4);
			}
		}

		private var petSkillT:Number = 0;
		/** The species skills: Fetch (pup) and Night Sight (owl); the others work through Data's pet numbers. */
		private function petSkill(pt:Object, dt:Number):void {
			var st:int = Data.petStage(pt);
			if (st <= 0) return;
			petSkillT -= dt;
			if (petSkillT > 0) return;
			petSkillT = 1.5;
			var path:String = Data.petPath(pt);
			if (pt.species == "owl") {
				world.reveal(player.x, player.y, 14 + st * 6 + (path == "a" ? 8 : 0));
			} else if (pt.species == "pup" && !inNexus) {
				var reach:Number = 2 + st * 2 + (path == "a" ? 6 : 0);
				for each (var b:LootBag in bags) {
					if (b.vault) continue;
					var dx:Number = b.x - player.x, dy:Number = b.y - player.y;
					if (dx * dx + dy * dy > reach * reach) continue;
					for (var i:int = b.items.length - 1; i >= 0; i--) {
						var it:Object = b.items[i];
						var got:Boolean = false;
						if (it.kind == "hp" && player.hpPots < Player.MAX_POTS) { player.hpPots++; got = true; }
						else if (it.kind == "mp" && player.mpPots < Player.MAX_POTS) { player.mpPots++; got = true; }
						else if (it.kind == "stat" && path == "a" && player.freeSlot() >= 0) { player.inv[player.freeSlot()] = it; got = true; }
						if (!got) continue;
						b.items.splice(i, 1);
						b.refresh();
						floatText(petX, petY - 1, "Fetched " + it.name + "!", 0xffd080);
						burst(b.x, b.y, 0xffd080, 6);
						hud.refresh();
						return;
					}
				}
			}
		}

		private function petGainXp(n:int):void {
			if (runSnap) return;
			var pt:Object = pet;
			if (!pt) return;
			var max:int = Data.PET_RARITIES[pt.rarity].max;
			if (pt.level >= max) return;
			pt.xp += n;
			while (pt.level < max && pt.xp >= Data.petXpNeeded(pt.level)) {
				pt.xp -= Data.petXpNeeded(pt.level);
				pt.level++;
				msg(pt.name + " reached level " + pt.level + "!", Data.PET_RARITIES[pt.rarity].col);
			}
		}

		/** A pet's picture at its stage size. */
		private function petPic(pt:Object, skin:String, big:Number = 1):Bitmap {
			var key:String = Sprites.petForm(pt, skin);
			var sc:Number = Data.PET_STAGES[Data.petStage(pt)].scale * big;
			return new Bitmap(scaledSprite(Sprites.get(key), key + "|0|false", sc));
		}

		private function stonesHeld():int {
			var n:int = 0;
			for each (var it:Object in player.inv) if (it && it.kind == "stone") n++;
			return n;
		}

		private function buildPetPanel(sp:Sprite, info:TextField, y:int, w:int):int {
			var pt:Object = pet;
			var b:Sprite;
			var stable:Array = Save.data.stable || [];
			if (!pt) {
				info.htmlText = "Pets follow you into the realm, heal your HP and MP and shoot monsters. They grow with the XP you earn fighting, " +
					"and with <font color='#60f0a0'>Evolution Stones</font> from bosses they evolve: bigger, stronger, with their own skill.";
				info.y = y;
				y += info.height + 10;
				b = Ui.button("Hatch an Egg  -  " + Ui.commas(Data.PET_EGG_PRICE) + "g", 240, 34, hatchPet, 15);
				b.x = (w - 240) / 2; b.y = y;
				sp.addChild(b);
				y += 42;
				return buildStable(sp, stable, y, w);
			}
			var r:Object = Data.PET_RARITIES[pt.rarity];
			var st:int = Data.petStage(pt);
			var sk:Object = Data.PET_SKILLS[pt.species];
			// the pet on a glow, sized by its stage
			var glow:Shape = new Shape();
			glow.graphics.beginFill(r.col, 0.12 + st * 0.05);
			glow.graphics.drawCircle(42, y + 34, 30 + st * 4);
			glow.graphics.endFill();
			sp.addChild(glow);
			var icon:Bitmap = petPic(pt, Save.data.petSkin, 1.2);
			icon.x = 42 - icon.width / 2; icon.y = y + 34 - icon.height / 2;
			sp.addChild(icon);
			var max:Boolean = pt.level >= r.max;
			var path:String = Data.petPath(pt);
			info.htmlText = "<font size='17' color='" + Ui.hex(r.col) + "'><b>" + Data.petTitle(pt) + "</b></font>  <font color='" + Ui.hex(r.col) + "'>" + r.name + "</font>\n" +
				"Level <b>" + pt.level + "</b> / " + r.max + (max ? "  (max)" : "   XP " + pt.xp + " / " + Data.petXpNeeded(pt.level)) + "\n" +
				"Heals <font color='#80ff80'>" + Data.petHeal(pt) + " HP</font> and <font color='#80a0ff'>" + Data.petMagic(pt) + " MP</font> every 3s, shoots for <font color='#ff9a70'>" + Data.petAttack(pt) + "</font>" + (Data.petShots(pt) > 1 ? " x" + Data.petShots(pt) : "") + "\n" +
				"<font color='#ffd080'>" + sk.skill + "</font>: " + (st > 0 ? sk.desc : "<font color='#888888'>wakes up at Juvenile</font>") +
				(path ? "\n<font color='" + (path == "b" ? "#ff8a70" : "#80e0ff") + "'>" + sk[path].name + "</font>: " + sk[path].desc : "") +
				(Data.petBagSlots(pt) > 0 ? "\n<font color='#c8a8ff'>Carries " + Data.petBagSlots(pt) + " items</font> (press " + Keys.name(Keys.k("pet")) + ")" : "");
			info.x = 88; info.width = w - 98;
			info.autoSize = "left";
			info.y = y;
			y += Math.max(76, info.height) + 8;
			// ---- evolving
			var block:String = Data.petEvolveBlock(pt);
			var evo:Shape = new Shape();
			var next:Object = st < 3 ? Data.PET_STAGES[st + 1] : null;
			var canMore:Boolean = st < Data.petMaxStage(pt);
			Ui.panel(evo.graphics, 10, y, w - 20, canMore ? (st == 1 ? 126 : 70) : 34, 0x1a2a22, 0x60f0a0, 1);
			sp.addChild(evo);
			var et:TextField = Ui.text(12, 0xdddddd, false, "left", w - 40, true);
			if (!canMore) {
				et.htmlText = "<font color='#60f0a0'><b>" + (st >= 3 ? "Final form reached." : "Common pets stop at Adult.") + "</b></font>" + (st < 3 ? " Rare and Legendary pets can ascend." : "");
				et.x = 20; et.y = y + 8;
				sp.addChild(et);
				y += 42;
			} else {
				var have:int = stonesHeld();
				et.htmlText = "<font color='#60f0a0'><b>Evolve to " + next.name + "</b></font>   " +
					"<font color='" + (pt.level >= next.lv ? "#80ff80" : "#ff8080") + "'>level " + next.lv + "</font>  ·  " +
					"<font color='" + (have >= next.stones ? "#80ff80" : "#ff8080") + "'>" + have + "/" + next.stones + " Evolution Stone" + (next.stones == 1 ? "" : "s") + "</font>  ·  " +
					"<font color='" + (gold >= next.gold ? "#ffd75e" : "#ff8080") + "'>" + Ui.commas(next.gold) + "g</font>" +
					(block ? "\n<font color='#999999'>" + block + "</font>" : "");
				et.x = 20; et.y = y + 6;
				sp.addChild(et);
				if (st == 1) {
					// Adult: pick a path, for good
					for (var pi:int = 0; pi < 2; pi++) {
						var pk:String = pi == 0 ? "a" : "b";
						var pb:Sprite = pathButton(sk[pk], pk, (w - 40) / 2 - 4);
						pb.x = 20 + pi * ((w - 40) / 2 + 4); pb.y = y + 44;
						if (block || have < next.stones || gold < next.gold) pb.alpha = 0.5;
						sp.addChild(pb);
					}
					y += 134;
				} else {
					b = Ui.button("Evolve", 100, 26, evolveFn(""), 14);
					b.x = w - 124; b.y = y + 38;
					if (block || have < next.stones || gold < next.gold) b.alpha = 0.5;
					sp.addChild(b);
					y += 78;
				}
			}
			var grow:TextField = Ui.text(11, 0x9cff7a, false, "left", w - 270, true);
			grow.text = max ? "Fully grown." : "Grows with the XP you earn fighting.";
			grow.x = 14; grow.y = y + 6;
			sp.addChild(grow);
			b = Ui.button("To the Stable", 110, 28, stableFn("store", 0), 13);
			b.x = w - 248; b.y = y;
			sp.addChild(b);
			b = Ui.button(releaseArmed ? "Sure?" : "Release", 110, 28, releasePet, 13);
			b.x = w - 124; b.y = y;
			sp.addChild(b);
			y += 36;
			b = Ui.button("Hatch another egg - " + Ui.commas(Data.PET_EGG_PRICE) + "g (this one goes to the Stable)", w - 20, 26, hatchPet, 12);
			b.x = 10; b.y = y;
			sp.addChild(b);
			y += 34;
			return buildStable(sp, stable, y, w);
		}

		private function pathButton(p:Object, id:String, bw:int):Sprite {
			var b:Sprite = new Sprite();
			var col:uint = id == "b" ? 0xff8a70 : 0x80e0ff;
			Ui.panel(b.graphics, 0, 0, bw, 76, 0x22262e, col, 1);
			var t:TextField = Ui.text(13, col, true, "left", bw - 12, true);
			t.htmlText = p.name + "<br><font size='11' color='#cccccc'>" + p.desc + "</font><br><font size='10' color='#888888'>Click to evolve this way</font>";
			t.x = 6; t.y = 4;
			b.addChild(t);
			b.buttonMode = true; b.mouseChildren = false;
			b.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):void { evolveFn(id)(); });
			return b;
		}

		/** The Stable: pets kept at the Pet Yard; bring one out to swap with the one you have. */
		private function buildStable(sp:Sprite, stable:Array, y:int, w:int):int {
			var hd:TextField = Ui.text(13, 0xc8a8ff, true, "left", w - 20, true);
			hd.htmlText = "Stable  <font color='#888888' size='11'>" + stable.length + " / 6</font>";
			hd.x = 12; hd.y = y;
			sp.addChild(hd);
			y += 22;
			if (!stable.length) {
				var e:TextField = Ui.text(11, 0x777777, false, "left", w - 20, true);
				e.text = "Empty. Put a pet here to keep it while another one follows you.";
				e.x = 12; e.y = y;
				sp.addChild(e);
				return y + 22;
			}
			for (var i:int = 0; i < stable.length; i++) {
				var o:Object = stable[i];
				var row:Shape = new Shape();
				Ui.panel(row.graphics, 10, y, w - 20, 34, 0x24242c, 0x4a4a5a, 1);
				sp.addChild(row);
				var pic:Bitmap = new Bitmap(Sprites.get(Sprites.petForm(o, "")));
				pic.scaleX = pic.scaleY = 0.55;
				pic.x = 16; pic.y = y + 2;
				sp.addChild(pic);
				var t:TextField = Ui.text(12, Data.PET_RARITIES[o.rarity].col, true, "left", 220, true);
				t.htmlText = Data.petTitle(o) + "  <font color='#999999'>lv " + o.level + "</font>";
				t.x = 52; t.y = y + 8;
				sp.addChild(t);
				var tb:Sprite = Ui.button(pet ? "Swap" : "Take out", 80, 24, stableFn("take", i), 12);
				tb.x = w - 132; tb.y = y + 5;
				sp.addChild(tb);
				var xb:Sprite = Ui.button("X", 30, 24, stableReleaseFn(i), 12);
				xb.x = w - 46; xb.y = y + 5;
				sp.addChild(xb);
				y += 38;
			}
			return y + 4;
		}

		private var stableArmed:int = -1;
		private function stableReleaseFn(i:int):Function {
			return function():void {
				if (stableArmed != i) { stableArmed = i; msg("Click X again to release that pet for good.", 0xffd75e); return; }
				stableArmed = -1;
				stableFn("release", i)();
			};
		}

		private function stableFn(op:String, i:int):Function {
			return function():void {
				if (shopWaiting) return;
				if (!net.online) { msg("The Stable is on the server: play online to use it.", 0xff8080); return; }
				if (op == "store" && pet && pet.bag && (pet.bag as Array).some(function(it:*, ...r):Boolean { return it != null; })) { msg("Take out what your pet carries first.", 0xff8080); return; }
				if (net.shopRequest({t: "petStable", op: op, i: i})) shopWaiting = true;
			};
		}

		private function evolveFn(path:String):Function {
			return function():void {
				if (shopWaiting || !pet) return;
				var why:String = Data.petEvolveBlock(pet);
				if (why) { msg(why, 0xff8080); return; }
				if (!net.online) { msg("Pets evolve on the server: play online.", 0xff8080); return; }
				if (net.shopRequest({t: "petEvolve", path: path})) shopWaiting = true;
			};
		}

		/** The server evolved the pet. */
		private function petEvolved(pt:Object, title:String):void {
			Save.data.pet = pt;
			var col:uint = Data.PET_RARITIES[pt.rarity].col;
			showBanner(pt.name + " evolved into " + title + "!", col, 4);
			msg("Your pet evolved into " + title + "! " + (Data.PET_SKILLS[pt.species] ? Data.PET_SKILLS[pt.species].skill + " grows stronger." : ""), col);
			Sfx.play("rare");
			for (var k:int = 0; k < 3; k++) burst(petX, petY, k == 1 ? 0xffffff : col, 24);
			shake(0.3, 4);
		}

		// ------------------------------------------------------------- fame store (cosmetics)
		private var fameMode:String = "skins";

		private function buildSkinPanel(sp:Sprite, info:TextField, y:int, w:int):int {
			var fame:int = int(Save.data.fame || 0);
			var tabs:Array = [["skins", "Skins"], ["dyes", "Dyes"], ["titles", "Titles"], ["pets", "Pet skins"]];
			for (var ti:int = 0; ti < tabs.length; ti++) {
				var tb:Sprite = Ui.button((fameMode == tabs[ti][0] ? "> " : "") + tabs[ti][1], 100, 26, fameTabFn(tabs[ti][0]), 13);
				tb.x = 14 + ti * 104; tb.y = y;
				tb.alpha = fameMode == tabs[ti][0] ? 1 : 0.7;
				sp.addChild(tb);
			}
			y += 34;
			var have:String = "You have <font color='#ff9a2e'><b>" + Ui.commas(fame) + "</b></font> fame (earned when heroes die).";
			var opts:Array, i:int, cols:int, bw:int, bh:int;
			if (fameMode == "titles") return buildTitles(sp, info, y, w, have);
			if (fameMode == "skins") {
				info.htmlText = player.cls.name + " skins change your hero's whole look. " + have;
				opts = [{id: "", name: "Classic " + player.cls.name, cost: 0}].concat(Data.SKINS[player.cls.id] || []);
				cols = 3; bw = 132; bh = 150;
			} else if (fameMode == "dyes") {
				info.htmlText = "Dyes recolour your hero's cloth, on every class and skin. " + have;
				opts = [{id: "", name: "No dye", cost: 0}].concat(Data.DYES);
				cols = 5; bw = 80; bh = 106;
			} else {
				if (!pet) {
					info.htmlText = "Pet skins recolour your pet. Hatch one at the Pet Yard first. " + have;
					info.y = y;
					return y + info.height + 10;
				}
				info.htmlText = "Pet skins recolour your pet, whatever its species. " + have;
				opts = [{id: "", name: "Natural", cost: 0}].concat(Data.PET_SKINS);
				cols = 3; bw = 132; bh = 128;
			}
			info.y = y;
			y += info.height + 8;
			var gap:int = int((w - 28 - cols * bw) / (cols - 1));
			for (i = 0; i < opts.length; i++) {
				var c:Object = opts[i];
				var box:Sprite = new Sprite();
				var on:Boolean = cosmeticWorn(c.id);
				Ui.panel(box.graphics, 0, 0, bw, bh, on ? 0x3e3424 : 0x2c2c2c, on ? 0xff9a2e : 0x4a4a4a);
				var spr:String = fameMode == "skins" ? (c.id || player.cls.id) : fameMode == "dyes" ? Sprites.dyed(player.skin || player.cls.id, c.id) : Sprites.petForm(pet, c.id);
				var bmp:Bitmap = new Bitmap(Sprites.get(spr));
				bmp.x = (bw - bmp.width) / 2; bmp.y = 4;
				if (bmp.height > bh - 60) { bmp.scaleX = bmp.scaleY = (bh - 60) / bmp.height; bmp.x = (bw - bmp.width) / 2; }
				box.addChild(bmp);
				if (c.col !== undefined && fameMode == "dyes") {
					box.graphics.beginFill(c.col);
					box.graphics.drawRect(6, 6, 10, 10);
					box.graphics.endFill();
				}
				var nm:TextField = Ui.text(bw < 100 ? 11 : 13, 0xffffff, true, "center", bw, true);
				nm.text = c.name;
				nm.y = bh - 58;
				box.addChild(nm);
				var label:String = on ? "Worn" : !c.id || cosmeticOwned(c.id) ? "Wear" : c.earn ? "How?" : Ui.commas(c.cost) + (bw < 100 ? "" : " fame");
				var b:Sprite = Ui.button(label, bw - 16, 26, cosmeticFn(fameMode, c), bw < 100 ? 12 : 14);
				b.x = 8; b.y = bh - 32;
				box.addChild(b);
				box.x = 14 + (i % cols) * (bw + gap); box.y = y + int(i / cols) * (bh + 8);
				sp.addChild(box);
			}
			return y + Math.ceil(opts.length / cols) * (bh + 8);
		}

		private function buildTitles(sp:Sprite, info:TextField, y:int, w:int, have:String):int {
			info.htmlText = "A title shows under your name for everyone to see. Buy one, or earn the rare ones. " + have;
			info.y = y;
			y += info.height + 6;
			var earned:Object = earnedTitles();
			var list:Array = [{id: "", name: "No title", cost: 0}].concat(Data.TITLES);
			var slayers:int = 0, ev:String;
			for each (ev in Data.EVENTS) if (earned["slayer_" + ev]) { list.push(Data.findTitle("slayer_" + ev)); slayers++; }
			for (var i:int = 0; i < list.length; i++) {
				var t:Object = list[i];
				var x:int = 14 + (i % 2) * 210;
				var ty:int = y + int(i / 2) * 34;
				var on:Boolean = player.title == t.id;
				var ok:Boolean = !t.id || cosmeticOwned(t.id);
				var row:Sprite = new Sprite();
				Ui.panel(row.graphics, 0, 0, 202, 30, on ? 0x3e3424 : 0x2c2c2c, on ? 0xff9a2e : 0x4a4a4a);
				var nm:TextField = Ui.text(12, t.earn ? (ok ? t.col : 0x888888) : 0xffffff, true, "left", 120, true);
				nm.text = t.name;
				nm.x = 6; nm.y = 6;
				row.addChild(nm);
				if (t.earn && !ok) {
					var how:TextField = Ui.text(10, 0x999999, false, "right", 76, true);
					how.text = "how? (click)";
					how.x = 120; how.y = 8;
					row.addChild(how);
					row.buttonMode = true;
					row.mouseChildren = false;
					row.addEventListener(MouseEvent.CLICK, titleTipFn(t));
				} else {
					var b:Sprite = Ui.button(on ? "Worn" : ok ? "Wear" : Ui.commas(t.cost), 70, 22, cosmeticFn("titles", t), 11);
					b.x = 128; b.y = 4;
					row.addChild(b);
				}
				row.x = x; row.y = ty;
				sp.addChild(row);
			}
			y += Math.ceil(list.length / 2) * 34 + 2;
			var sl:TextField = Ui.text(12, 0xff9a2e, false, "left", w - 28, true);
			sl.htmlText = "<b>Slayer titles</b> (like <i>Kraken Slayer</i>): a top-5 time for a realm event on the Records board. " +
				"You have " + slayers + " of " + Data.EVENTS.length + ". Earned titles are kept for good." + (net.online ? "" : " <font color='#888888'>(Earned online.)</font>");
			sl.x = 14; sl.y = y;
			sp.addChild(sl);
			return y + sl.height + 6;
		}

		private function titleTipFn(t:Object):Function {
			return function(e:MouseEvent):void { msg("\"" + t.name + "\": " + t.earn + ".", t.col || 0xff9a2e); };
		}

		private function fameTabFn(mode:String):Function {
			return function():void { fameMode = mode; refreshStation(); };
		}

		/** Titles the server gave this account (Save.data.earned, kept up to date by the server). */
		private function earnedTitles():Object {
			var out:Object = {};
			for each (var id:String in (Save.data.earned as Array) || []) out[id] = true;
			return out;
		}

		private function cosmeticOwned(id:String):Boolean {
			if (Data.findSkin(id)) return Save.data.skins && Save.data.skins[id];
			var t:Object = Data.findTitle(id) || Data.findDye(id);
			if (t && t.earn) return earnedTitles()[id];
			return Save.data.cosmetics && Save.data.cosmetics[id];
		}

		private function cosmeticWorn(id:String):Boolean {
			return fameMode == "skins" ? player.skin == id : fameMode == "dyes" ? player.dye == id : fameMode == "pets" ? (Save.data.petSkin || "") == id : player.title == id;
		}

		/** Buys (with account fame) and/or wears a skin, dye, title or pet skin. */
		private function cosmeticFn(mode:String, c:Object):Function {
			return function():void {
				if (c.id && !cosmeticOwned(c.id)) {
					if (c.earn) { msg("\"" + c.name + "\": " + c.earn + ".", c.col || 0xff9a2e); return; }
					var fame:int = int(Save.data.fame || 0);
					if (fame < c.cost) { msg("You need " + Ui.commas(c.cost) + " fame for " + c.name + ". Fame is earned when heroes die.", 0xff8080); return; }
					Save.data.fame = fame - c.cost;
					if (mode == "skins") (Save.data.skins || (Save.data.skins = {}))[c.id] = true;
					else (Save.data.cosmetics || (Save.data.cosmetics = {}))[c.id] = true;
					showBanner("Unlocked " + (mode == "titles" ? "the title \"" + c.name + "\"" : c.name + (mode == "dyes" ? " dye" : mode == "pets" ? " pet skin" : "")) + "!", 0xff9a2e, 3);
					Sfx.play("rare");
				}
				if (mode == "skins") player.skin = c.id;
				else if (mode == "dyes") Save.data.dye = c.id;
				else if (mode == "titles") Save.data.title = c.id;
				else Save.data.petSkin = c.id;
				burst(player.x, player.y, 0xff9a2e, 20);
				saveCharacter();
				Save.flush();
				refreshStation();
			};
		}

		private function hatchPet():void {
			if (pet && (!net.online || (Save.data.stable || []).length >= 6)) { msg(net.online ? "Your Stable is full. Release a pet first." : "You already have a pet.", 0xff8080); return; }
			if (pet && pet.bag && (pet.bag as Array).some(function(it:*, ...r):Boolean { return it != null; })) { msg("Take out what your pet carries first.", 0xff8080); return; }
			if (gold < Data.PET_EGG_PRICE) { msg("You need " + Ui.commas(Data.PET_EGG_PRICE) + " gold to buy a pet egg.", 0xff8080); return; }
			// online, the server takes the gold and hatches the egg (see petHatched)
			if (shopWaiting) return;
			if (net.shopRequest({t: "hatch"})) { shopWaiting = true; return; }
			addGold(-Data.PET_EGG_PRICE);
			petHatched(Data.hatchPet());
		}

		/** A pet came out of its egg (rolled by the server online). */
		private function petHatched(pt:Object):void {
			Save.data.pet = pt;
			questEvent("pet");
			petX = player.x - 1; petY = player.y + 0.5;
			var r:Object = Data.PET_RARITIES[pt.rarity];
			showBanner("You hatched a " + r.name + " " + pt.name + "!", r.col, 3);
			Sfx.play(pt.rarity == "common" ? "loot" : "rare");
			burst(petX, petY, r.col, 25);
			Save.flush();
			refreshStation();
		}

		private function releasePet():void {
			if (!pet) return;
			if (pet.bag && (pet.bag as Array).some(function(it:*, ...r):Boolean { return it != null; })) { msg("Take out what your pet carries first (press " + Keys.name(Keys.k("pet")) + ").", 0xff8080); return; }
			if (!releaseArmed) { releaseArmed = true; refreshStation(); return; }
			releaseArmed = false;
			msg(pet.name + " returns to the wild.", 0xcccccc);
			delete Save.data.pet;
			Save.flush();
			refreshStation();
		}

		/** A Key Merchant entry: the key's icon, the dungeon's name and its price. */
		private function keyButton(idx:int, w:int, h:int):Sprite {
			var d:Object = Data.DUNGEONS[idx];
			var price:int = Data.keyPrice(idx);
			var b:Sprite = new Sprite();
			Ui.panel(b.graphics, 0, 0, w, h, 0x2c2c34, d.color, 0.95);
			var ic:Bitmap = new Bitmap(Sprites.icon(Data.makeDungeonKey(idx)));
			ic.scaleX = ic.scaleY = 0.8;
			ic.x = 3; ic.y = 3;
			b.addChild(ic);
			var t:TextField = Ui.text(12, d.color, true, "left", w - 40, true);
			var diff:String = d.hard ? "Hard" : ["Easy", "Easy", "Medium", "Medium", "Tough"][Math.min(4, d.tier)];
			t.htmlText = d.name + "\n<font size='11' color='" + (gold >= price ? "#ffd75e" : "#ff8080") + "'>" + Ui.commas(price) + "g</font>  <font size='11' color='#9a9a9a'>" + diff + "</font>";
			t.x = 36; t.y = 1;
			b.addChild(t);
			b.buttonMode = true;
			b.mouseChildren = false;
			b.addEventListener(MouseEvent.ROLL_OVER, function(e:MouseEvent):void { b.alpha = 0.8; });
			b.addEventListener(MouseEvent.ROLL_OUT, function(e:MouseEvent):void { b.alpha = 1; });
			b.addEventListener(MouseEvent.CLICK, function(e:MouseEvent):void { buyKey(idx); });
			return b;
		}

		private function abyssBuyFn(id:String):Function {
			return function():void {
				var e:Object = Data.findAbyssShop(id);
				if (!e || shopWaiting) return;
				if (abyssPts < e.price) { msg("Not enough Abyss Points for " + e.name + " (" + e.price + "). Clear waves in the Endless Abyss to earn more.", 0xff8080); return; }
				if (!net.shopRequest({t: "abyssBuy", id: id})) { msg("The Abyss Shop is on the server: play online to use it.", 0xff8080); return; }
				shopWaiting = true;
			};
		}

		private function buyKey(idx:int):void {
			var price:int = Data.keyPrice(idx);
			if (price <= 0) return;
			var key:Object = Data.makeDungeonKey(idx);
			if (gold < price) { msg("Not enough gold for the " + key.name + " (" + Ui.commas(price) + "g).", 0xff8080); return; }
			var slot:int = player.freeSlot();
			if (slot < 0) { msg("Inventory full!", 0xff8080); return; }
			if (net.shopRequest({t: "buy", what: "key", dg: idx})) { shopWaiting = true; return; }
			player.inv[slot] = key;
			addGold(-price);
			Save.flush();
			saveCharacter();
			msg("Bought a " + key.name + ". Click it to open the portal.", key.color);
			Sfx.play("coin");
			refreshStation();
		}

		/** Using a dungeon key: its portal opens beside you. Returns true when the key was used up. */
		public function useDungeonKey(item:Object):Boolean {
			var i:int = Data.keyDungeon(item);
			if (i < 0) return false;
			if (world.kind == "dungeon" || world.kind == "abyss" || world == vaultWorld || world == arenaWorld || (guildWorld && world == guildWorld)) { msg("Use dungeon keys in the Nexus or a realm.", 0xff8080); return false; }
			var d:Object = Data.DUNGEONS[i];
			var seed:uint = 1 + uint(Math.random() * 0x7ffffffe);
			var px:Number = player.x + 1.2, py:Number = player.y;
			if (!world.canStand(px, py, 0.4, false)) px = player.x;
			addPortal(world, px, py, "dungeon", i, d.color, PORTAL_TIME, seed);
			// the server takes the key and lets people through the portal
			if (serverLoot) Online.send({t: "portalKey", sid: item.sid, k: "dungeon", i: i, s: seed});
			if (inNexus && net.online) net.sendWorld("all", {t: "portal", x: Math.round(px * 100) / 100, y: Math.round(py * 100) / 100, k: "dungeon", i: i, c: d.color, l: PORTAL_TIME, s: seed});
			msg("The " + item.name + " opened a portal to " + Data.theName(d.name) + "! (30 seconds)", d.color);
			ring(px, py, d.color, 24);
			Sfx.play("portal");
			closeStation();
			return true;
		}

		private function buyFn(e:Object):Function {
			return function():void { buy(e); };
		}

		// ------------------------------------------------------------ Potion Alchemy (the Marketplace)
		/** Stat potions in the inventory that alchemy could use for `want` (any other stat). */
		private function brewable(want:String):int {
			var n:int = 0;
			for each (var it:Object in player.inv) if (it && it.kind == "stat" && it.sub != want && !it.locked && !it.run) n++;
			return n;
		}

		/** Under the Shop: a button per stat; three stat potions of other stats make one of that stat. */
		private function buildAlchemy(sp:Sprite, y:int, w:int):int {
			var head:TextField = Ui.text(12, 0xd8d8d8, false, "left", w - 24);
			head.htmlText = "<b><font color='#c8a8ff'>Potion Alchemy</font></b>: any " + Data.BREW_COST + " stat potions become one of your choice. " +
				"Potions of stats this hero has maxed go first.  <font color='#a0a0a0'>(You have " + brewable("") + ")</font>";
			head.x = 12; head.y = y;
			sp.addChild(head);
			y += head.height + 4;
			for (var i:int = 0; i < Data.STATS.length; i++) {
				var s:String = Data.STATS[i];
				var maxed:Boolean = player.stats[s] >= player.cls.max[s];
				var ok:Boolean = !maxed && brewable(s) >= Data.BREW_COST;
				var b:Sprite = Ui.button(Data.STAT_NAMES[s] + (maxed ? " (max)" : ""), 100, 24, brewFn(s), 11);
				b.x = 12 + (i % 4) * 104;
				b.y = y + int(i / 4) * 28;
				b.alpha = ok ? 1 : 0.4;
				sp.addChild(b);
			}
			return y + int((Data.STATS.length + 3) / 4) * 28 + 4;
		}

		private function brewFn(s:String):Function {
			return function():void { brew(s); };
		}

		private function brew(want:String):void {
			if (shopWaiting) return;
			if (player.stats[want] >= player.cls.max[want]) { msg(Data.STAT_NAMES[want] + " is already maxed on this hero.", Ui.GOLD); return; }
			var cls:Object = player.cls, st:Object = player.stats;
			var pick:Array = Data.brewPick(player.inv, want, function(k:String):Boolean { return st[k] >= cls.max[k]; });
			if (!pick) { msg("Alchemy takes " + Data.BREW_COST + " stat potions of other stats from your inventory.", 0xff8080); return; }
			// online the server does it (and keeps its ledger of every item straight)
			if (net.shopRequest({t: "brew", stat: want})) { shopWaiting = true; return; }
			var slot:int = -1;
			for each (var i:int in pick) { player.inv[i] = null; if (slot < 0) slot = i; }
			player.inv[slot] = Data.makePotion("stat", want);
			brewed(want);
			saveCharacter();
			Save.flush();
			refreshStation();
		}

		private function brewed(want:String):void {
			msg("The potions bubble together... a " + Data.makePotion("stat", want).name + "!", Data.STAT_COLORS[want]);
			burst(player.x, player.y, Data.STAT_COLORS[want], 20);
			Sfx.play("rare");
		}

		/** Starforge: a Legendary + Star Shard + Aether -> its Starforged self. */
		private function forge(slot:int):void {
			var item:Object = player.inv[slot];
			if (!Uniques.canStarforge(item)) return;
			var sorSlot:int = -1;
			for (var i:int = 0; i < player.inv.length; i++) if (player.inv[i] && player.inv[i].kind == "material") { sorSlot = i; break; }
			if (sorSlot < 0) { msg("You need a Star Shard (the last boss of a multi-boss dungeon may drop one).", 0xff8080); return; }
			if (onrane < Data.STARFORGE_AETHER) { msg("You need " + Data.STARFORGE_AETHER + " Aether (" + onrane + " now). Event bosses drop Aether.", 0xff8080); return; }
			if (net.shopRequest({t: "forge", slot: slot})) { shopWaiting = true; return; }
			addOnrane(-Data.STARFORGE_AETHER);
			player.inv[sorSlot] = null;
			var lg:Object = Data.forgeLegendary(item, player.cls);
			player.inv[slot] = lg;
			questEvent("legendary");
			Save.flush();
			showBanner("Starforged " + lg.name + "!", Data.RARITY_COLORS.sf, 3);
			Sfx.play("rare");
			msg("The Starforge blazes... " + lg.name + " is Starforged!", Data.RARITY_COLORS.sf);
			burst(player.x, player.y, 0xd8e040, 30);
			saveCharacter();
			refreshStation();
		}

		private function buy(e:Object):void {
			if (gold < e.price) { msg("Not enough gold for " + e.name + ".", 0xff8080); return; }
			// items for sale come from the server online (potions that fit your potion slots and backpacks don't)
			var potionSlot:Boolean = (e.id == "hp" && player.hpPots < Player.MAX_POTS) || (e.id == "mp" && player.mpPots < Player.MAX_POTS);
			// (online, the server sells backpacks too)
			if (e.id == "backpack" && !player.backpack && net.shopRequest({t: "buy", what: "backpack"})) { shopWaiting = true; return; }
			if (e.id != "backpack" && !potionSlot) {
				if (player.freeSlot() < 0) { msg("Inventory full!", 0xff8080); return; }
				if (net.shopRequest({t: "buy", what: e.id})) { shopWaiting = true; return; }
			}
			var item:Object;
			switch (e.id) {
				case "hp":
					if (player.hpPots < Player.MAX_POTS) { player.hpPots++; break; }
					item = Data.makePotion("hp"); break;
				case "mp":
					if (player.mpPots < Player.MAX_POTS) { player.mpPots++; break; }
					item = Data.makePotion("mp"); break;
				case "stat": item = Data.makePotion("stat", Data.randomStat()); break;
				case "sor": item = Data.makeSor(); break;
				case "ut": item = Data.makeForSlot(player.cls, int(Math.random() * 3), 7, null); break;
				case "backpack":
					if (player.backpack) { msg("This character already has a backpack.", 0xff8080); return; }
					player.backpack = true;
					while (player.inv.length < 16) player.inv.push(null);
					msg("You bought a backpack! Switch inventory pages with the button by the tabs.", Ui.GOLD);
					break;
			}
			if (item) {
				var slot:int = player.freeSlot();
				if (slot < 0) { msg("Inventory full!", 0xff8080); return; }
				player.inv[slot] = item;
			}
			addGold(-e.price);
			Save.flush();
			msg("Bought " + (item ? item.name : e.name) + ".", Ui.GOLD);
			Sfx.play("coin");
			refreshStation();
		}

		/** A shop or forge request is with the server. */
		private var shopWaiting:Boolean = false;

		/** The server's answer to a purchase or a forge: take its inventory and currencies. */
		/** The server cut our gold or fame back to what we really earned (or refused cosmetics we couldn't afford). */
		public function walletFixed(m:Object):void {
			Save.data.gold = int(m.gold);
			Save.data.fame = int(m.fame);
			if (m.onrane !== undefined) Save.data.onrane = int(m.onrane);
			if (m.skins) Save.data.skins = m.skins;
			if (m.cosmetics) Save.data.cosmetics = m.cosmetics;
			if (player && player.skin && !(Save.data.skins && Save.data.skins[player.skin])) player.skin = "";
			Save.flush();
			msg("The server corrected your gold, fame and Aether to what you have earned.", 0xff8080);
			refreshStation();
		}

		public function shopResult(m:Object):void {
			shopWaiting = false;
			if (m.t == "shopFail") { msg(m.msg || "That didn't go through.", 0xff8080); refreshStation(); return; }
			var inv:Array = m.inv || [];
			if (m.backpack) { player.backpack = true; while (player.inv.length < 16) player.inv.push(null); }
			for (var i:int = 0; i < player.inv.length; i++) player.inv[i] = i < inv.length ? inv[i] : null;
			Save.data.gold = int(m.gold);
			Save.data.onrane = int(m.onrane);
			Save.data.tradeSeq = int(m.seq);
			if (m.abyssPts != undefined) Save.data.abyssPts = int(m.abyssPts);
			if (m.earned is Array) Save.data.earned = m.earned;
			saveCharacter();
			Save.flush();
			if (m.stable) Save.data.stable = m.stable;
			if (m.petxp) {
				Save.data.pet = m.pet;
				msg("Your pet got " + m.petxp + " XP (level " + m.pet.level + ").", 0x60ff90);
			} else if (m.anvil) {
				anvilDone(m);
			} else if (m.evolved) {
				petEvolved(m.pet, m.evolved);
			} else if (m.stabled) {
				if (m.pet) { Save.data.pet = m.pet; petX = player.x - 1; petY = player.y + 0.5; } else delete Save.data.pet;
				msg(m.stabled == "store" ? "Your pet went to the Stable." : m.stabled == "release" ? "The pet returned to the wild." : (m.pet ? Data.petTitle(m.pet) : "Your pet") + " is with you now.", 0xc8a8ff);
			} else if (m.brewed) {
				brewed(String(m.brewed));
			} else if (m.backpack) {
				msg("You bought a backpack! Switch inventory pages with the button by the tabs.", Ui.GOLD);
				Sfx.play("coin");
			} else if (m.pet) {
				petHatched(m.pet);
			} else if (m.rerolled) {
				rerolled(m.rerolled);
			} else if (m.forged) {
				questEvent("legendary");
				showBanner("Forged " + m.forged + "!", Data.RARITY_COLORS.lg, 3);
				Sfx.play("rare");
				msg("The Starforge blazes... you forged " + m.forged + "!", Data.RARITY_COLORS.lg);
				burst(player.x, player.y, 0xd8e040, 30);
			} else if (m.market) {
				msg(m.market, 0x6fe08f);
				Sfx.play("coin");
			} else if (m.sold) {
				msg("Sold " + m.sold + " for " + m.value + " gold.", Ui.GOLD);
				Sfx.play("coin");
			} else {
				msg("Bought " + m.bought + ".", Ui.GOLD);
				Sfx.play("coin");
			}
			refreshStation();
		}

		// ------------------------------------------------------------- effects
		public function burst(x:Number, y:Number, color:uint, n:int):void {
			if (!opt("parts")) return;
			var bd:BitmapData = Sprites.spark(color);
			for (var i:int = 0; i < n; i++) {
				var a:Number = Math.random() * Math.PI * 2;
				var s:Number = 2 + Math.random() * 6;
				parts.push(new Particle(x, y, Math.cos(a) * s, Math.sin(a) * s, 0.3 + Math.random() * 0.4, bd));
			}
		}

		private function sparks(x:Number, y:Number, color:uint, n:int):void {
			if (parts.length > 300) return;
			burst(x, y, color, n);
		}

		public function floatText(x:Number, y:Number, text:String, color:uint):void {
			var f:Floater = null;
			for each (var c:Floater in floaters) if (!c.tf.visible) { f = c; break; }
			if (!f) {
				if (floaters.length < 50) {
					f = new Floater();
					floaters.push(f);
					floatLayer.addChild(f.tf);
				} else {
					f = floaters[0];
					floaters.push(floaters.shift());
				}
			}
			f.set(x + (Math.random() - 0.5) * 0.3, y, text, color);
		}

		/** System message in the chat log. */
		public function msg(text:String, color:uint = 0xffffff):void {
			pushChat("<font color='" + Ui.hex(color) + "'>" + text + "</font>");
		}

		/** NPC speech: "<Name> text" with the name in orange. */
		public function say(who:String, text:String):void {
			pushChat("<font color='" + Ui.hex(Ui.NPC) + "'><b>&lt;" + who + "&gt;</b></font> <b>" + text + "</b>");
		}

		public function taunt(text:String):void {
			say(SOVEREIGN, text);
		}

		/** Chat log: new lines show for CHAT_SECS, then fade; opening chat (Enter) shows the history. */
		private static const CHAT_SECS:Number = 12;
		private var chatBg:Shape;
		private var chatFadeAt:Number = 0;
		/** With chat open: how many lines back from the newest it's scrolled (mouse wheel, Page Up/Down). */
		private var chatScroll:int = 0;
		private static const CHAT_KEEP:int = 300, CHAT_OPEN_LINES:int = 14;

		/** Scrolls the open chat by n lines (positive = older). */
		private function scrollChat(n:int):void {
			var most:int = Math.max(0, chatLines.length - CHAT_OPEN_LINES);
			var to:int = Math.max(0, Math.min(most, chatScroll + n));
			if (to == chatScroll) return;
			chatScroll = to;
			refreshChat();
		}

		private function pushChat(line:String):void {
			chatLines.push({h: line, at: getTimer() / 1000});
			// (scrolled back: stay on the same lines as new ones come in)
			if (chatScroll > 0) chatScroll++;
			while (chatLines.length > CHAT_KEEP) chatLines.shift();
			refreshChat();
		}

		private var chatOverBag:Boolean = false;
		private function refreshChat():void {
			var now:Number = getTimer() / 1000;
			var open:Boolean = chatInput && chatInput.visible;
			var show:Array = [];
			var oldest:Number = 1e9;
			if (!open) chatScroll = 0;
			chatScroll = Math.max(0, Math.min(chatScroll, chatLines.length - CHAT_OPEN_LINES));
			for (var i:int = chatLines.length - 1 - chatScroll; i >= 0 && show.length < (open ? CHAT_OPEN_LINES : 7); i--) {
				var l:Object = chatLines[i];
				if (!open && now - l.at > CHAT_SECS) break;
				show.unshift(l.h);
				oldest = Math.min(oldest, l.at);
			}
			if (open && chatScroll > 0) show.push("<font color='#ffd75e'>   ... " + chatScroll + " newer line" + (chatScroll == 1 ? "" : "s") + " below (scroll down or Page Down)</font>");
			else if (open && chatLines.length > CHAT_OPEN_LINES) show.push("<font color='#777777'>   (mouse wheel or Page Up to read older messages)</font>");
			chat.htmlText = show.join("\n");
			chat.visible = show.length > 0;
			chat.alpha = 1;
			chatFadeAt = open ? 0 : oldest + CHAT_SECS;
			// (above the HUD's strip)
			chat.y = VIEW_H - chat.height - (open ? chatInput.height + 12 : 6) - (Hud.STRIP_H + 34) - (chatOverBag ? 72 : 0);
			if (!chatBg) {
				chatBg = new Shape();
				chatBg.cacheAsBitmap = true;
				addChildAt(chatBg, getChildIndex(chat));
			}
			chatBg.graphics.clear();
			if (open && show.length) {
				// violet glass with a gold line along the top
				var cm:Matrix = new Matrix();
				cm.createGradientBox(632, chat.height + 8, Math.PI / 2, 4, chat.y - 4);
				chatBg.graphics.lineStyle(1, Hud.EDGE, 0.8);
				chatBg.graphics.beginGradientFill("linear", [0x1c1530, 0x0d0a16], [0.82, 0.82], [0, 255], cm);
				chatBg.graphics.drawRoundRect(4, chat.y - 4, 632, chat.height + 8, 12, 12);
				chatBg.graphics.endFill();
				chatBg.graphics.lineStyle();
				chatBg.graphics.beginFill(Hud.GOLD, 0.8);
				chatBg.graphics.drawRect(14, chat.y - 4, 612, 1);
				chatBg.graphics.endFill();
				// a scrollbar showing where in the history you are
				if (chatLines.length > CHAT_OPEN_LINES) {
					var th:Number = chat.height, frac:Number = CHAT_OPEN_LINES / chatLines.length;
					var bh:Number = Math.max(14, th * frac), pos:Number = 1 - chatScroll / (chatLines.length - CHAT_OPEN_LINES);
					chatBg.graphics.beginFill(0xffffff, 0.12);
					chatBg.graphics.drawRoundRect(628, chat.y, 5, th, 4, 4);
					chatBg.graphics.beginFill(0xffd75e, 0.7);
					chatBg.graphics.drawRoundRect(628, chat.y + (th - bh) * pos, 5, bh, 4, 4);
					chatBg.graphics.endFill();
				}
			}
		}

		/** Each frame: the oldest line fades out over its last second, then drops off. */
		private function updateChat():void {
			if (!chatFadeAt || !chat.visible) return;
			var left:Number = chatFadeAt - getTimer() / 1000;
			if (left <= 0) refreshChat();
			else if (left < 1 && chatLines.length && countShown() == 1) chat.alpha = left;
		}

		private function countShown():int {
			var now:Number = getTimer() / 1000, n:int = 0;
			for each (var l:Object in chatLines) if (now - l.at <= CHAT_SECS) n++;
			return n;
		}

		/** The full-screen moment for a Godly or Primordial drop (DropReveal). */
		private function reveal(item:Object, from:String):void {
			if (activeReveal) activeReveal.stop();
			activeReveal = new DropReveal(item, from, VIEW_W, VIEW_H);
			addChild(activeReveal);
			// (other banners wait until it's over)
			banner.visible = false;
		}
		private var activeReveal:DropReveal;
		/** Banners waiting their turn (one at a time, so a burst of them doesn't blur into each other). */
		private var bannerQueue:Array = [];
		private var bannerAge:Number = 0, bannerText:String = "";
		private static const BANNER_MIN:Number = 1.6;
		private function get revealing():Boolean { return activeReveal != null && !activeReveal.done; }

		private var announceBox:Sprite;
		private var announceT:Number = 0;

		/** An announcement from the server's admins (/announce): a gold panel across the top of the screen for a while. */
		public function announce(text:String, from:String = ""):void {
			if (announceBox && announceBox.parent) removeChild(announceBox);
			announceBox = new Sprite();
			var w:int = 620;
			var head:TextField = Ui.text(13, 0xffd75e, true, "center", w, true);
			head.text = "ANNOUNCEMENT" + (from ? "  ·  " + from : "");
			head.y = 8;
			announceBox.addChild(head);
			var tf:TextField = Ui.text(19, 0xffffff, true, "center", w - 30, true);
			tf.wordWrap = true; tf.multiline = true;
			tf.text = text;
			tf.x = 15; tf.y = 28;
			announceBox.addChild(tf);
			var h:int = int(tf.textHeight) + 44;
			Ui.panel(announceBox.graphics, 0, 0, w, h, 0x221a08, 0xffd75e, 0.92);
			announceBox.x = int((VIEW_W - w) / 2);
			announceBox.y = 60;
			announceBox.mouseEnabled = announceBox.mouseChildren = false;
			addChild(announceBox);
			// (longer messages stay up longer)
			announceT = Math.min(16, 6 + text.length / 18);
			Sfx.play("fanfare", 0.6);
		}

		public function showBanner(text:String, color:uint, secs:Number):void {
			// (the same words again are one banner, not two)
			if ((bannerT > 0 && text == bannerText)) return;
			for each (var q:Array in bannerQueue) if (q[0] == text) return;
			if (revealing || bannerT > 0) {
				bannerQueue.push([text, color, secs]);
				// (at most three waiting: the oldest goes)
				if (bannerQueue.length > 3) bannerQueue.shift();
				return;
			}
			banner.show(text, color, secs);
			bannerT = secs;
			bannerAge = 0;
			bannerText = text;
		}

		/** The Realm Siege's panel (the server's "siege" messages; ServerNet). */
		public function siegeUpdate(m:Object):void {
			if (!siegePanel) {
				if (!m.on && !m.won && !m.lost) return;
				siegePanel = new SiegePanel();
				siegePanel.x = int((VIEW_W - SiegePanel.W) / 2);
				siegePanel.y = 6;
				addChild(siegePanel);
			}
			siegePanel.update(m);
			if (m.won) { Sfx.play("fanfare"); showBanner(m.wonText || "THE SIEGE IS BROKEN!", 0xffa020, 4); }
		}

		private function tickSiege():void {
			if (!siegePanel) return;
			siegePanel.quiet += frameDt;
			if (siegePanel.endT > 0) siegePanel.endT -= frameDt;
			// (the result shown long enough, or no word for a while: we left the realm)
			if ((!siegePanel.active && siegePanel.endT <= 0) || (siegePanel.active && siegePanel.quiet > 6)) {
				if (siegePanel.parent) removeChild(siegePanel);
				siegePanel = null;
			}
		}

		private function updateOverlays():void {
			tickSiege();
			tickWaves();
			if (bannerQueue.length && !revealing && bannerT <= 0) { var pb:Array = bannerQueue.shift(); showBanner(pb[0], pb[1], pb[2]); }
			if (revealing) banner.visible = false;
			fameTf.text = Ui.commas(player.fame);
			killTf.text = Ui.commas(player.kills);
			goldTf.text = Ui.commas(gold);
			onraneTf.text = Ui.commas(onrane);
			var stx:String = player.statusText;
			if (player.burning) stx = "<font color='#ff9a40'>Burning!</font>  " + stx;
			if (player.invisT > 0) stx = "<font color='#c0a0ff'>Invisible</font>  " + stx;
			if (player.berserkT > 0) stx = "<font color='#ff5040'>Berserk</font>  " + stx;
			statusTf.htmlText = stx;
			promptPanel.visible = nearPortal != null;
			if (nearPortal) {
				promptTf.htmlText = portalTitle(nearPortal) + "<font size='13' color='#aaaaaa'>  -  press " + Keys.name(Keys.k("interact")) + " or Enter</font>";
			}
			statusTf.x = cx - 160;
			statusTf.y = cy - 76;

			var b:Enemy = focusBoss();
			var show:Boolean = b != null && !b.dead;
			// (a world boss has its own strip at the top: no second panel for him)
			if (show && siegePanel && siegePanel.active && b.id == siegePanel.bossId) show = false;
			if (show) {
				var dx:Number = b.x - player.x, dy:Number = b.y - player.y;
				show = dx * dx + dy * dy < 22 * 22 || b.hp < b.maxHp;
			}
			bossPanel.visible = show;
			if (show) {
				bossName.text = b.def.name;
				var frac:Number = Math.max(0, b.hp / b.maxHp);
				var g:* = bossBar.graphics;
				g.clear();
				g.beginFill(0x111111);
				g.drawRoundRect(0, 0, BOSS_W - 20, 8, 4, 4);
				g.beginFill(b.immune ? 0x9a5a7a : 0xc82828);
				g.drawRoundRect(0, 0, (BOSS_W - 20) * frac, 8, 4, 4);
				g.endFill();
				var pct:Number = player.bossDmg / b.maxHp * 100;
				var dg:* = dmgBar.graphics;
				dg.clear();
				dg.beginFill(0x1a1a1a);
				dg.drawRoundRect(0, 0, BOSS_W - 40, 15, 5, 5);
				dg.beginFill(0x2f8fc8);
				dg.drawRoundRect(0, 0, Math.max(6, (BOSS_W - 40) * pct / 100), 15, 5, 5);
				dg.endFill();
				dmgTf.htmlText = player.name + "<font color='#dddddd'>   " + Ui.commas(player.bossDmg) + " (" + pct.toFixed(2) + "%)</font>";
				bossInfo.text = b.surviving ? "SURVIVE! He can't be hurt: dodge" + (b.surviveT > 0 ? " (" + Math.ceil(b.surviveT) + "s)" : "") : b.scalePlayers > 1 && !b.immune ? "HP: " + (frac * 100).toFixed(1) + "%  (" + Math.round(b.scalePlayers * 10) / 10 + " players)" : b.shieldT > 0 && !b.invuln ? "SHIELDED" : b.invuln ? (b.def.sealed ? "SEALED: " + aliveWith("guardian") + " guardians left" : b.def.setpiece ? "WARDED: " + wardsLeft(b) + " " + Data.ENEMIES[b.def.setpiece.prop].name + (wardsLeft(b) == 1 ? "" : "s") + " left" : b.def.lairBoss || (world.theme && world.theme.lair) ? lairShieldText() : "IMMUNE: " + crystalsLeft() + " crystals left") : "Boss HP: " + (frac * 100).toFixed(1) + "%";
				var met:Boolean = pct >= LG_THRESHOLD;
				thresholdTf.text = "Loot: " + LG_THRESHOLD + "% " + (met ? "met" : "not met");
				thresholdTf.textColor = met ? 0x7fd07f : 0xe05050;
			}
		}

		// ------------------------------------------------------------- render
		// camera rotation (Q / E rotate, Z snaps back to 0 degrees)
		public var camAngle:Number = 0;
		public function get camCos():Number { return rc; }
		public function get camSin():Number { return rs; }
		private var camZeroing:Boolean = false;
		/** Camera offset (like Realm's "toggle centering"): the hero sits low on the screen so you see more ahead. camOff eases toward its target (a share of the view height). */
		private var camOff:Number = 0;
		private static const CAM_OFFSET:Number = 0.22;
		private function get camOffsetOn():Boolean { return Save.data.opt && Save.data.opt.camOffset; }
		private var rc:Number = 1, rs:Number = 0, shx:Number = 0, shy:Number = 0;
		/** Mouse wheel / - and = keys: zoom the world view in or out. */
		public function setZoom(z:Number):void {
			z = Math.max(ZOOM_MIN, Math.min(ZOOM_MAX, z));
			if (Math.abs(z - 1) < 0.04) z = 1;
			zoom = z;
			var w:int = Math.ceil(VIEW_W / z), h:int = Math.ceil(VIEW_H / z);
			if (!canvas || canvas.width != w || canvas.height != h) {
				if (canvas) canvas.dispose();
				canvas = new BitmapData(w, h, false, 0);
				canvasBmp.bitmapData = canvas;
			}
			vw = w; vh = h;
			cx = w / 2; cy = h / 2 + 20 / z + camOff * h;
			worldLayer.scaleX = worldLayer.scaleY = z;
			if (!Save.data.opt) Save.data.opt = {};
			Save.data.opt.zoom = Math.round(z * 100) / 100;
		}

		private function updateZoom():void {
			// the mouse wheel zooms the minimap, Shift + wheel the camera (as do the zoom keys)
			var steps:Number = 0;
			if (input.wheel != 0 && !uiCaptured()) {
				if (input.shift && input.mx < VIEW_W) steps = input.wheel;
				else if (!input.shift && (input.mx < VIEW_W || hud.overMinimap(input.mx, input.my))) hud.zoomMap(input.wheel > 0 ? 1 : -1);
			}
			if (input.pressed(Keys.k("zoomout")) || input.pressed(109)) steps -= 1;
			if (input.pressed(Keys.k("zoomin")) || input.pressed(107)) steps += 1;
			if (steps == 0) return;
			setZoom(zoom * Math.pow(1.1, steps > 0 ? 1 : -1));
		}

		/** Camera position used for drawing (pixel-snapped when the view isn't rotated). */
		private var viewX:Number = 0, viewY:Number = 0;

		/** World tile coordinates -> screen pixels (rotated around the camera). */
		public function scrX(x:Number, y:Number):Number { return cx + shx + TS * ((x - viewX) * rc + (y - viewY) * rs); }
		public function scrY(x:Number, y:Number):Number { return cy + shy + TS * ((y - viewY) * rc - (x - viewX) * rs); }

		/** Stage (mouse) coordinates -> world tiles, through the zoom. */
		public function screenToWorldX(sx:Number, sy:Number = NaN):Number {
			if (isNaN(sy)) sy = input ? input.my : cy * zoom;
			sx /= zoom; sy /= zoom;
			var dx:Number = (sx - cx) / TS, dy:Number = (sy - cy) / TS;
			return viewX + dx * rc - dy * rs;
		}
		public function screenToWorldY(sy:Number, sx:Number = NaN):Number {
			if (isNaN(sx)) sx = input ? input.mx : cx * zoom;
			sx /= zoom; sy /= zoom;
			var dx:Number = (sx - cx) / TS, dy:Number = (sy - cy) / TS;
			return viewY + dx * rs + dy * rc;
		}

		private function updateCameraRotation(dt:Number):void {
			if (input.isDown(Keys.k("rotl"))) { camAngle -= dt * 2.2; camZeroing = false; }
			if (input.isDown(Keys.k("rotr"))) { camAngle += dt * 2.2; camZeroing = false; }
			if (input.pressed(Keys.k("camreset"))) { camAngle = 0; camZeroing = false; }
			if (input.pressed(Keys.k("camoffset"))) {
				if (!Save.data.opt) Save.data.opt = {};
				Save.data.opt.camOffset = !camOffsetOn;
				msg(camOffsetOn ? "Camera offset on" : "Camera centred", 0xc8b8ff);
			}
			var want:Number = camOffsetOn ? CAM_OFFSET : 0;
			if (camOff != want) {
				camOff += (want - camOff) * Math.min(1, dt * 10);
				if (Math.abs(want - camOff) < 0.002) camOff = want;
				cy = vh / 2 + 20 / zoom + camOff * vh;
			}
			if (camZeroing) {
				while (camAngle > Math.PI) camAngle -= Math.PI * 2;
				while (camAngle < -Math.PI) camAngle += Math.PI * 2;
				camAngle *= Math.max(0, 1 - dt * 10);
				if (Math.abs(camAngle) < 0.002) { camAngle = 0; camZeroing = false; }
			}
		}

		/** Picks the objective: the area boss (or its crystals), else a monster suited to your level. */
		private function pickQuest():Enemy {
			if (inNexus) return null;
			// a treasure goblin nearby is always worth chasing
			for each (var gob:Enemy in enemies) {
				if (gob.dead || !gob.def.goblin) continue;
				if ((gob.x - player.x) * (gob.x - player.x) + (gob.y - player.y) * (gob.y - player.y) < 40 * 40) return gob;
			}
			var b:Enemy = world.boss;
			var e:Enemy, best:Enemy = null, bestD:Number = 1e9, d:Number;
			// (a new hero in the realm isn't sent off to its event bosses: to monsters its own level, below)
			var green:Boolean = world.kind == "realm" && player.level < 10;
			if (green) b = null;
			// several realm events: head for the nearest
			for each (e in green ? [] : liveEvents()) {
				d = (e.x - player.x) * (e.x - player.x) + (e.y - player.y) * (e.y - player.y);
				if (d < bestD) { bestD = d; b = e; }
			}
			bestD = 1e9;
			// a Realm Siege: everyone to the Warlord
			if (siegePanel && siegePanel.active && world.kind == "realm") {
				var sw:Enemy = world.eById[siegePanel.bossId];
				if (sw && !sw.dead) return sw;
			}
			if ((!b || b.dead) && !green) {
				// multi-boss dungeons: head for the nearest boss
				for each (e in enemies) {
					if (e.dead || !e.isBoss) continue;
					d = (e.x - player.x) * (e.x - player.x) + (e.y - player.y) * (e.y - player.y);
					if (d < bestD) { bestD = d; best = e; }
				}
				if (best) return best;
				bestD = 1e9;
			}
			if (b && !b.dead) {
				if (!b.immune) return b;
				for each (e in enemies) {
					if (e.dead || !(e.def.crystal || e.def.guardian || e.def.ward)) continue;
					d = (e.x - player.x) * (e.x - player.x) + (e.y - player.y) * (e.y - player.y);
					if (d < bestD) { bestD = d; best = e; }
				}
				return best || b;
			}
			if (world.kind != "realm") return null;
			var want:int = Math.min(World.GOD_ZONE, int(player.level / 4));
			var bestZone:int = -1;
			for each (e in enemies) {
				// (just monsters here: bosses are handled above, and a new hero isn't sent to one)
				if (e.dead || e.def.drop <= 0 || e.isBoss || e.def.prop) continue;
				var z:int = Math.min(e.zone, want);
				d = (e.x - player.x) * (e.x - player.x) + (e.y - player.y) * (e.y - player.y);
				if (z > bestZone || (z == bestZone && d < bestD)) { bestZone = z; bestD = d; best = e; }
			}
			return best;
		}

		private function updateQuestArrow():void {
			questT -= frameDt * 2;
			if (questT <= 0 || !questTarget || questTarget.dead) {
				questT = 0.5;
				questTarget = pickQuest();
			}
			// (a new hero in the Nexus, on the guide's first step: the arrow points to the realm portals)
			var lm:Object = guideLandmark();
			var q:Object = lm ? lm : questTarget && !questTarget.dead ? questTarget : guidePoint();
			questArrow.visible = questTf.visible = q != null;
			if (!questArrow.visible) return;
			var qName:String = q is Enemy ? Enemy(q).def.name : q.name;
			var sx:Number = scrX(q.x, q.y), sy:Number = scrY(q.x, q.y);
			var m:Number = 34;
			if (sx > m && sx < vw - m && sy > m + 40 && sy < vh - m) {
				// on screen: bob above the target, pointing down
				questArrow.rotation = 90;
				questArrow.x = sx;
				questArrow.y = sy - TS * (q is Enemy ? (Enemy(q).isBoss ? 2.2 : 1.4) : 1.8) - 4 + Math.sin(time * 6) * 4;
				questTf.visible = false;
				return;
			}
			var dx:Number = sx - cx, dy:Number = sy - cy;
			var ang:Number = Math.atan2(dy, dx);
			// clamp to the edge of the view
			var kx:Number = dx != 0 ? (dx > 0 ? (vw - m - cx) : (m - cx)) / dx : 1e9;
			var ky:Number = dy != 0 ? (dy > 0 ? (vh - m - cy) : (m + 40 - cy)) / dy : 1e9;
			var k:Number = Math.min(kx, ky);
			questArrow.x = cx + dx * k;
			questArrow.y = cy + dy * k;
			questArrow.rotation = ang * 180 / Math.PI;
			var dist:int = Math.sqrt((q.x - player.x) * (q.x - player.x) + (q.y - player.y) * (q.y - player.y));
			questTf.text = qName + "  " + dist + "m";
			questTf.x = Math.max(4, Math.min(vw - 164, questArrow.x - 80));
			questTf.y = questArrow.y + (dy > 0 ? -34 : 14);
		}

		/**
		 * On the guide's landmark step, out in the realm: the nearest uncleared landmark for your level (a new hero's is
		 * on the beach), until you're at its edge, where the arrow goes back to the monsters (its band and leader).
		 */
		private function guideLandmark():Object {
			if (!world || world.kind != "realm" || guideStep >= GUIDE.length || GUIDE[guideStep][0] != "landmark") return null;
			var want:int = Math.min(World.GOD_ZONE, int(player.level / 4));
			var best:Object = null, bd:Number = 1e9;
			for each (var s:Object in world.sites) {
				if (s.cleared || s.zone > want) continue;
				var d:Number = (s.x - player.x) * (s.x - player.x) + (s.y - player.y) * (s.y - player.y);
				if (d < bd) { bd = d; best = s; }
			}
			if (!best || bd < (best.r + 3) * (best.r + 3)) return null;
			return {x: best.x, y: best.y, portal: true, isBoss: false, name: best.name};
		}

		/** Where the guide's first step wants a new hero to go: the nearest realm portal in the Nexus (or null). */
		private function guidePoint():Object {
			if (!inNexus || !world || world.kind != "nexus" || guideStep != 0) return null;
			var best:Object = null, bd:Number = 1e9;
			for each (var p:Object in world.portals) {
				if (p.kind != "realm") continue;
				var d:Number = (p.x - player.x) * (p.x - player.x) + (p.y - player.y) * (p.y - player.y);
				if (d < bd) { bd = d; best = p; }
			}
			return best ? {x: best.x, y: best.y, portal: true, isBoss: false, name: "Realm portal"} : null;
		}

		private function render():void {
			rc = Math.cos(camAngle);
			rs = Math.sin(camAngle);
			shx = shy = 0;
			if (shakeT > 0) {
				shakeT -= frameDt * 2;
				var sa:Number = shakeAmp * Math.min(1, shakeT * 4);
				shx = Math.round((Math.random() * 2 - 1) * sa);
				shy = Math.round((Math.random() * 2 - 1) * sa);
			}
			// keep the unrotated view pixel-aligned
			viewX = camAngle == 0 ? Math.round(camX * TS) / TS : camX;
			viewY = camAngle == 0 ? Math.round(camY * TS) / TS : camY;
			canvas.lock();
			canvas.fillRect(canvas.rect, 0xff101820);
			mtx.identity();
			mtx.scale(TS / world.px, TS / world.px);
			mtx.translate(-viewX * TS, -viewY * TS);
			if (camAngle != 0) mtx.rotate(-camAngle);
			mtx.translate(cx + shx, cy + shy);
			world.drawGround(canvas, mtx, viewX, viewY, Math.sqrt(vw * vw / 4 + Math.max(cy, vh - cy) * Math.max(cy, vh - cy)) / TS + 1);
			if (inNexus && decor) decor.drawGround(canvas);
			if (arenas) arenas.drawGround(canvas);

			var bd:BitmapData;
			// loot bags lie on the ground
			var lf:int = int(Save.data.lootFilter || 0);
			for each (var b:LootBag in bags) {
				if (b.life < 8 && int(b.life * 4) % 2 == 0) continue;
				if (!b.shown(lf, isUpgrade)) continue;
				var bx:Number = scrX(b.x, b.y), by:Number = scrY(b.x, b.y);
				// rare bags glow; new bags bounce as they land
				if (!b.vault && b.spr != "bag_brown") drawAura(bx, by + TS * 0.4, BAG_GLOW[b.spr] || 0xffffff, 0.45);
				// white bags and better shine a beam of light into the sky
				if (!b.vault && BEAM_BAGS.indexOf(b.spr) >= 0) {
					var beam:BitmapData = lootBeam(BAG_GLOW[b.spr] || 0xffffff, int(time * 3 + b.x) % 2);
					pt.x = int(bx - beam.width / 2); pt.y = int(by + TS * 0.3 - beam.height);
					canvas.copyPixels(beam, beam.rect, pt, null, null, true);
				}
				var hop:int = b.age < 0.5 ? int(Math.abs(Math.sin(b.age * 19)) * 22 * (1 - b.age / 0.5)) : 0;
				var btop:Number = drawEntity(Sprites.get(b.spr), bx, by, hop);
				// good bags show their best item floating above them
				if (!b.vault && BEAM_BAGS.indexOf(b.spr) >= 0) drawBagPreview(b, bx, btop);
			}

			// portals and labels
			for each (var p:Object in world.portals) {
				if (p.kind == "realm" && !realmNames[p.idx]) { p.label.visible = false; continue; }
				var pcx:Number = scrX(p.x, p.y), pcy:Number = scrY(p.x, p.y);
				// raids have a gate of their own
				if (p.kind == "raid") {
					var rtop:Number = drawRaidPortal(p, pcx, pcy);
					var rlab:TextField = p.label;
					rlab.htmlText = "<font size='15' color='" + Ui.hex(p.idx >= RAID_HEROIC ? 0xffb040 : p.color) + "'><b>" + Bosses.raidName(p.idx % RAID_HEROIC, p.idx >= RAID_HEROIC) + "</b></font>\n<font size='11' color='#cccccc'>" +
						(p.by ? "opened by " + Ui.esc(p.by) + "  ·  " : "") + "closes in " + Math.ceil(p.life) + "s</font>";
					rlab.x = int(pcx - rlab.width / 2);
					rlab.y = int(rtop - rlab.height - 4);
					continue;
				}
				// a dungeon's own gate (gateOf), else the plain ring
				if (p.gate == undefined) p.gate = gateOf(p);
				var pbd:BitmapData = p.gate ? Sprites.get(p.gate, int(time * 7) % 4) : Sprites.portal(p.color, int(time * 8));
				// a glow on the ground and motes drifting in; it flickers in its last seconds
				var closing:Boolean = p.life > 0 && p.life < 5;
				drawAura(pcx, pcy + TS * 0.4, p.color, closing ? 0.3 + Math.abs(Math.sin(time * 10)) * 0.5 : 0.6);
				if (opt("parts") && parts.length < 380 && Math.random() < 0.35 && pcx > -40 && pcx < vw + 40 && pcy > -40 && pcy < vh + 40) {
					var pa:Number = Math.random() * Math.PI * 2;
					parts.push(new Particle(p.x + Math.cos(pa) * 1.1, p.y - 0.4 + Math.sin(pa) * 0.7, -Math.cos(pa) * 2.2, -Math.sin(pa) * 1.4, 0.45, Sprites.glow(Sprites.tint(p.color, 0.4))));
				}
				var ptop:Number = closing && int(time * 10) % 3 == 0 ? pcy + TS * 0.4 - pbd.height : drawEntity(pbd, pcx, pcy, 0);
				var lab:TextField = p.label;
				lab.htmlText = p.kind == "realm" ? realmNames[p.idx] + "\n<font size='11' color='#cccccc'>" + realmStatus(p.idx) + "</font>"
					: p.kind == "dungeon" ? Data.DUNGEONS[p.idx].name + "\n<font size='11' color='#cccccc'>" + Math.ceil(p.life) + "s</font>"
					: p.kind == "elder" ? "<font color='#c060ff'>Dark Elder's Chamber</font>"
					: p.kind == "deep" ? "<font color='#d080ff'>The Endless Abyss</font>\n<font size='11' color='#cccccc'>level 20 · /abyss</font>"
					: p.kind == "raid" ? "<font color='" + Ui.hex(p.idx >= RAID_HEROIC ? 0xffb040 : p.color) + "'>" + Bosses.raidName(p.idx % RAID_HEROIC, p.idx >= RAID_HEROIC) + "</font>\n<font size='11' color='#cccccc'>Raid  " + Math.ceil(p.life) + "s</font>" : p.kind == "vault" ? "<font color='#f0c030'>Vault</font>"
					: p.kind == "ghall" ? "<font color='#80ff80'>Guild Hall</font>" + (net && net.guild ? "\n<font size='11' color='#cccccc'>" + net.guild.name + "</font>" : "")
					: p.kind == "trial" && world.raid ? "<font color='" + Ui.hex(p.color) + "'>" + capFirst(world.raid.places[p.idx + 1]) + "</font>\n<font size='11' color='#cccccc'>the trial goes on</font>" : "Nexus";
				lab.x = int(pcx - lab.width / 2);
				lab.y = int(ptop - lab.height - 2);
			}
			if (inNexus) {
				for each (var su:Object in statues) drawEntity(Sprites.statue(su.cls), scrX(su.x, su.y), scrY(su.x, su.y), 0);
			}
			if (world == vaultWorld) {
				// chests you haven't bought yet stand locked
				for (var lk:int = vaultChests; lk < VAULT_CHESTS; lk++) {
					var lat:Array = chestSpot(lk);
					drawEntity(Sprites.get("chest_locked"), scrX(lat[0], lat[1]), scrY(lat[0], lat[1]), 0);
				}
			}
			if (inNexus || world == vaultWorld || (guildWorld && world == guildWorld)) {
				var stw:String = inNexus ? "nexus" : world == vaultWorld ? "vault" : "ghall";
				for each (var st:Object in stations) {
					if (st.w != stw || (st.only && player.mode != st.only)) continue;
					var stx:Number = scrX(st.x, st.y);
					var stop:Number = drawEntity(Sprites.get(st.spr, Sprites.anim(Sprites.IDLE, int(time * 1.4 + stx) % 2)), stx, scrY(st.x, st.y), 0);
					st.label.x = int(stx - st.label.width / 2);
					st.label.y = int(stop - st.label.height);
				}
			}
			var trapIcon:BitmapData = Sprites.icon({kind: "ability", sub: "trap", tier: 0});
			for each (var tr:Object in traps) {
				pt.x = int(scrX(tr.x, tr.y) - trapIcon.width / 2);
				pt.y = int(scrY(tr.x, tr.y) - trapIcon.height / 2);
				canvas.copyPixels(trapIcon, trapIcon.rect, pt, null, null, true);
			}

			drawMarkers();
			abil.drawGround(canvas);
			// y-sorted: world objects, enemies, player
			drawList.length = 0;
			drawN = 0;
			var reach:int = int(Math.sqrt(vw * vw / 4 + Math.max(cy, vh - cy) * Math.max(cy, vh - cy)) / TS) + 3;
			var tx0:int = int(viewX) - reach, tx1:int = int(viewX) + reach;
			var ty0:int = int(viewY) - reach, ty1:int = int(viewY) + reach;
			for (var ty:int = ty0; ty <= ty1; ty++) {
				for (var tx:int = tx0; tx <= tx1; tx++) {
					var o:int = world.objAt(tx, ty);
					if (o <= 0) continue;
					var osx:Number = scrX(tx + 0.5, ty + 0.5), osy:Number = scrY(tx + 0.5, ty + 0.5);
					if (osx < -80 || osy < -40 || osx > vw + 80 || osy > vh + 160) continue;
					var di:Object = drawItem(osy + TS * 0.4, o, tx, null, false);
					di.t = ty;
					drawList.push(di);
				}
			}
			for each (var e:Enemy in enemies) {
				var sx:Number = scrX(e.x, e.y), sy:Number = scrY(e.x, e.y);
				if (sx < -100 || sy < -100 || sx > vw + 100 || sy > vh + 120) continue;
				drawList.push(drawItem(sy, 0, 0, e, false));
			}
			for each (var rp:RemotePlayer in net.players) {
				if (!shown(rp)) continue;
				var rsx:Number = scrX(rp.x, rp.y), rsy:Number = scrY(rp.x, rp.y);
				if (rsx < -60 || rsy < -60 || rsx > vw + 60 || rsy > vh + 80) continue;
				var rdi:Object = drawItem(rsy, -2, 0, null, false);
				rdi.r = rp;
				drawList.push(rdi);
			}
			drawList.push(drawItem(scrY(player.x, player.y), 0, 0, null, true));
			if (pet) drawList.push(drawItem(scrY(petX, petY), -1, 0, null, false));
			drawList.sortOn("y", Array.NUMERIC);

			for each (var d:Object in drawList) {
				if (d.o == -2) {
					drawRemote(d.r);
				} else if (d.o < 0) {
					// evolved pets are bigger and glow (Ascended ones sparkle too)
					var pst:int = Data.petStage(pet);
					var pfr:int = petMoving ? Sprites.anim(Sprites.MOVE, int(time * 6) % 2) : Sprites.anim(Sprites.IDLE, int(time * 1.8) % 2);
					var pflip:Boolean = scrX(petX, petY) > scrX(player.x, player.y);
					var pkey:String = Sprites.petForm(pet, Save.data.petSkin);
					var pbd:BitmapData = scaledSprite(Sprites.get(pkey, pfr, pflip), pkey + "|" + pfr + "|" + pflip, Data.PET_STAGES[pst].scale);
					if (pst > 0) drawAura(scrX(petX, petY), scrY(petX, petY) + TS * 0.4, Data.petPath(pet) == "b" ? 0xff7050 : Data.PET_RARITIES[pet.rarity].col, 0.35 + pst * 0.12);
					if (pst >= 3 && opt("parts") && Math.random() < 0.15 && parts.length < 400)
						parts.push(new Particle(petX + (Math.random() - 0.5) * 0.8, petY - 0.4 - Math.random() * 0.6, 0, -0.8, 0.7, Sprites.glow(Data.PET_RARITIES[pet.rarity].col)));
					var ptop:Number = drawEntity(pbd, scrX(petX, petY), scrY(petX, petY), petMoving && int(time * 6) % 2 == 0 ? 2 : 0);
					// an Ascended pet wears a halo
					if (pst >= 3) drawHalo(scrX(petX, petY), ptop - 4 + Math.sin(time * 3) * 2, Data.PET_RARITIES[pet.rarity].col);
				} else if (d.o) {
					bd = Sprites.get(World.OBJ_NAMES[d.o]);
					var ocx:Number = scrX(d.x + 0.5, d.t + 0.5);
					var baseY:Number = scrY(d.x + 0.5, d.t + 0.5) + TS / 2;
					var sh:BitmapData = Sprites.shadow(TS);
					pt.x = int(ocx - TS / 2);
					pt.y = int(baseY - sh.height * 0.7);
					canvas.copyPixels(sh, sh.rect, pt, null, null, true);
					pt.x = int(ocx - bd.width / 2);
					pt.y = int(baseY - bd.height);
					canvas.copyPixels(bd, bd.rect, pt, null, null, true);
				} else if (d.e) {
					drawEnemy(d.e);
				} else {
					drawPlayer();
				}
			}

			drawBossArrows();
			// (the eclipse falls over the world and its people, but shots and telegraphs still show)
			if (eclipseT > 0) { drawEclipse(); if (eclipseDark() > 0) drawMarkers(); }
			// (Settings: other players' shots can be hidden, and your own drawn see-through)
			var allyShots:Boolean = opt("allyshots"), fadeMine:Boolean = !opt("myshotsolid");
			for each (var s:Projectile in shots) {
				if (s.bot && !s.shown) continue;
				if (!s.enemy && (s.bot || s.ghost) && !allyShots) continue;
				bd = s.frame(time, camAngle);
				if (fadeMine && !s.enemy && !s.bot && !s.ghost) bd = faded(bd);
				pt.x = int(scrX(s.x, s.y) - bd.width / 2);
				pt.y = int(scrY(s.x, s.y) - bd.height / 2);
				if (pt.x < -bd.width || pt.y < -bd.height || pt.x > vw || pt.y > vh) continue;
				canvas.copyPixels(bd, bd.rect, pt, null, null, true);
			}
			drawCorpses();
			drawGroundFx();
			drawArcs();
			drawCloudShadows();
			if (inNexus && decor) decor.drawTop(canvas);
			if (arenas) arenas.drawTop(canvas);
			abil.drawTop(canvas);
			for each (var q:Particle in parts) {
				pt.x = scrX(q.x, q.y) - 3;
				pt.y = scrY(q.x, q.y) - 3;
				canvas.copyPixels(q.bd, q.bd.rect, pt, null, null, true);
			}
			drawAmbient();
			if (world.theme && world.theme.dark) drawDarkness();
			canvas.unlock();
			updateQuestArrow();
			updateTags();

			for each (var f:Floater in floaters) {
				if (!f.tf.visible) continue;
				f.tf.x = scrX(f.x, f.y) - f.tf.width / 2;
				f.tf.y = scrY(f.x, f.y) - f.tf.height / 2;
			}
		}

		/** See-through copies of shot frames (Settings: your shots see-through), made once each. */
		private var fadedFrames:Dictionary = new Dictionary(true);
		private static const SHOT_FADE:ColorTransform = new ColorTransform(1, 1, 1, 0.4);
		private function faded(bd:BitmapData):BitmapData {
			var f:BitmapData = fadedFrames[bd];
			if (!f) {
				f = bd.clone();
				f.colorTransform(f.rect, SHOT_FADE);
				fadedFrames[bd] = f;
			}
			return f;
		}

		private var darkShape:Shape = new Shape();
		private var darkMtx:Matrix = new Matrix();

		/** Dark dungeons: you only see a pool of light around yourself. */
		private function drawDarkness():void {
			var px:Number = scrX(player.x, player.y), py:Number = scrY(player.x, player.y);
			// your torch flickers a little, with a warm glow close by
			var flick:Number = 1 + Math.sin(time * 9) * 0.015 + Math.sin(time * 23.7) * 0.01;
			var R:Number = TS * 9 * flick;
			darkMtx.createGradientBox(R * 2, R * 2, 0, px - R, py - R);
			var g:* = darkShape.graphics;
			g.clear();
			g.beginGradientFill("radial", [0xffa040, 0x000000, 0x000000, 0x000000], [0.07, 0, 0.55, 0.94], [0, 70, 140, 255], darkMtx);
			g.drawRect(0, 0, vw, vh);
			g.endFill();
			// lamps, lanterns and glowing bosses (def.light: its radius in tiles) cut their own pools out of the dark
			var lights:int = 0;
			for each (var le:Enemy in world.enemies) {
				if (le.dead || !le.def.light) continue;
				var lx:Number = scrX(le.x, le.y), ly:Number = scrY(le.x, le.y), lr:Number = TS * le.def.light * flick;
				if (lx < -lr || ly < -lr || lx > vw + lr || ly > vh + lr) continue;
				if (lights++ == 0) {
					if (!darkBmp || darkBmp.width != vw || darkBmp.height != vh) { if (darkBmp) darkBmp.dispose(); darkBmp = new BitmapData(vw, vh, true, 0); }
					darkBmp.fillRect(darkBmp.rect, 0);
					darkBmp.draw(darkShape);
					lightShape.graphics.clear();
				}
				darkMtx.createGradientBox(lr * 2, lr * 2, 0, lx - lr, ly - lr);
				lightShape.graphics.beginGradientFill("radial", [0, 0, 0], [1, 0.8, 0], [0, 110, 255], darkMtx);
				lightShape.graphics.drawCircle(lx, ly, lr);
				lightShape.graphics.endFill();
			}
			if (!lights) { canvas.draw(darkShape); return; }
			darkBmp.draw(lightShape, null, null, BlendMode.ERASE);
			canvas.copyPixels(darkBmp, darkBmp.rect, new Point(0, 0), null, null, true);
			// a warm glow over each pool
			g.clear();
			for each (le in world.enemies) {
				if (le.dead || !le.def.light) continue;
				lr = TS * le.def.light * 0.7 * flick;
				lx = scrX(le.x, le.y); ly = scrY(le.x, le.y);
				darkMtx.createGradientBox(lr * 2, lr * 2, 0, lx - lr, ly - lr);
				g.beginGradientFill("radial", [le.def.col, le.def.col], [0.16, 0], [0, 255], darkMtx);
				g.drawCircle(lx, ly, lr);
				g.endFill();
			}
			canvas.draw(darkShape, null, null, BlendMode.ADD);
		}
		private var darkBmp:BitmapData;
		private var lightShape:Shape = new Shape();

		/** Reuses draw-list entries between frames instead of allocating new objects. */
		private function drawItem(y:Number, o:int, x:int, e:Enemy, p:Boolean):Object {
			var d:Object = drawPool[drawN];
			if (!d) d = drawPool[drawN] = {};
			drawN++;
			d.y = y; d.o = o; d.x = x; d.e = e; d.p = p; d.r = null;
			return d;
		}

		/** Draws a sprite standing at (cx, cy) with its drop shadow; returns the sprite top. */
		private var wadeRect:Rectangle = new Rectangle();

		/** Draws a sprite standing in water: the bottom is hidden below a ripple line. */
		private function drawWading(bd:BitmapData, cx:Number, cy:Number):Number {
			var foot:Number = cy + TS * 0.4;
			var sink:int = int(bd.height * 0.3);
			wadeRect.x = 0; wadeRect.y = 0; wadeRect.width = bd.width; wadeRect.height = bd.height - sink;
			pt.x = int(cx - bd.width / 2);
			pt.y = int(foot - bd.height + 2 + sink);
			canvas.copyPixels(bd, wadeRect, pt, null, null, true);
			var w:Number = bd.width * 0.4 + Math.sin(time * 6 + cx) * 2;
			var g:* = auraShape.graphics;
			g.clear();
			g.lineStyle(2, 0xcfe4ff, 0.75);
			g.drawEllipse(-w, -4, w * 2, 8);
			auraMtx.tx = cx; auraMtx.ty = foot - 1;
			canvas.draw(auraShape, auraMtx);
			return pt.y;
		}

		private function drawEntity(bd:BitmapData, cx:Number, cy:Number, bob:int, wade:Boolean = false):Number {
			if (wade) return drawWading(bd, cx, cy);
			var foot:Number = cy + TS * 0.4;
			var sh:BitmapData = Sprites.shadow(int(bd.width * 0.7));
			pt.x = int(cx - sh.width / 2);
			pt.y = int(foot - sh.height / 2);
			canvas.copyPixels(sh, sh.rect, pt, null, null, true);
			pt.x = int(cx - bd.width / 2);
			pt.y = int(foot - bd.height + 2 - bob);
			canvas.copyPixels(bd, bd.rect, pt, null, null, true);
			return pt.y;
		}

		private function drawHalo(cx:Number, cy:Number, col:uint):void {
			var g:* = auraShape.graphics;
			g.clear();
			g.lineStyle(4, col, 0.35);
			g.drawEllipse(-11, -4, 22, 8);
			g.lineStyle(2, 0xfff0a0, 0.95);
			g.drawEllipse(-9, -3, 18, 6);
			auraMtx.identity();
			auraMtx.translate(cx, cy);
			canvas.draw(auraShape, auraMtx);
		}

		/** A sprite scaled up (pixels kept sharp), cached by key and scale. */
		private var scaledCache:Object = {};
		private function scaledSprite(bd:BitmapData, key:String, scale:Number):BitmapData {
			if (scale == 1) return bd;
			var k:String = key + "@" + scale;
			var out:BitmapData = scaledCache[k];
			if (out) return out;
			out = new BitmapData(Math.ceil(bd.width * scale), Math.ceil(bd.height * scale), true, 0);
			out.draw(bd, new Matrix(scale, 0, 0, scale), null, null, null, false);
			scaledCache[k] = out;
			return out;
		}

		private var auraShape:Shape = new Shape();
		private var auraMtx:Matrix = new Matrix();

		private static const BAG_GLOW:Object = {bag_purple: 0xb050e0, bag_cyan: 0x40d0f0, bag_white: 0x9ad0ff,
			bag_fabled: 0xc85cff, bag_legendary: 0xffc23a, bag_relic: 0xff5533, bag_godly: 0xfff6e0};

		private var raidMtx:Matrix = new Matrix();
		private var raidCt:ColorTransform = new ColorTransform();

		/**
		 * A raid's portal (RaidPortalArt): the gate rises out of a shockwave when it opens, its vortex
		 * turns, a rune circle wheels on the ground under it and a beam climbs into the sky; it shrinks
		 * and flickers out in its last seconds. Returns the top of the gate (for its label).
		 */
		private function drawRaidPortal(p:Object, cx:Number, cy:Number):Number {
			var heroic:Boolean = p.idx >= RAID_HEROIC;
			var col:uint = heroic ? 0xffb040 : p.color;
			var age:Number = (getTimer() - (p.born || 0)) / 1000;
			var fr:int = int(time * 10);
			// growing in (with a little overshoot), shrinking out
			var t:Number = Math.min(1, age / 0.9);
			var grow:Number = t < 1 ? 1 + 2.7 * Math.pow(t - 1, 3) + 1.7 * Math.pow(t - 1, 2) : 1;
			if (p.life > 0 && p.life < 1.5) grow *= Math.max(0.05, p.life / 1.5);
			var closing:Boolean = p.life > 0 && p.life < 5;
			if (closing && int(time * 12) % 4 == 0) grow *= 0.94;
			var foot:Number = cy + TS * 0.4;
			var pulse:Number = (Math.sin(time * 3) + 1) / 2;
			// the rune circle on the ground
			var rc:BitmapData = RaidPortalArt.circle(col, fr);
			var cs:Number = Math.min(1.15, grow * 1.05);
			raidMtx.identity(); raidMtx.scale(cs, cs); raidMtx.translate(cx - rc.width * cs / 2, foot - rc.height * cs / 2);
			raidCt.alphaMultiplier = 0.55 + pulse * 0.35;
			canvas.draw(rc, raidMtx, raidCt, BlendMode.ADD);
			// the shockwave it opened with
			if (age < 1.4) {
				var g:* = auraShape.graphics;
				g.clear();
				var sr:Number = TS * (0.5 + age * 5), fa:Number = Math.max(0, 1 - age / 1.4);
				g.lineStyle(6, col, fa * 0.8);
				g.drawEllipse(-sr, -sr * 0.42, sr * 2, sr * 0.84);
				g.lineStyle(2, 0xffffff, fa);
				g.drawEllipse(-sr * 0.8, -sr * 0.34, sr * 1.6, sr * 0.67);
				auraMtx.tx = cx; auraMtx.ty = foot;
				canvas.draw(auraShape, auraMtx, null, BlendMode.ADD);
			}
			var gate:BitmapData = RaidPortalArt.gate(col, heroic, fr);
			var gw:Number = gate.width * grow, gh:Number = gate.height * grow;
			// the beam, out of the heart of the vortex
			var bm:BitmapData = RaidPortalArt.beam(col);
			var bw:Number = 0.8 + pulse * 0.4;
			raidMtx.identity(); raidMtx.scale(bw * grow, grow); raidMtx.translate(cx - bm.width * bw * grow / 2, foot - gh * 0.55 - bm.height * grow);
			raidCt.alphaMultiplier = (closing ? 0.25 : 0.45) + pulse * 0.25;
			canvas.draw(bm, raidMtx, raidCt, BlendMode.ADD);
			// a wide glow at its feet
			drawAura(cx, foot - 4, col, 1.6 * grow);
			// the gate itself
			if (grow == 1) { pt.x = int(cx - gate.width / 2); pt.y = int(foot - gate.height + 4); canvas.copyPixels(gate, gate.rect, pt, null, null, true); }
			else { raidMtx.identity(); raidMtx.scale(grow, grow); raidMtx.translate(cx - gw / 2, foot - gh + 4); canvas.draw(gate, raidMtx); }
			// light pouring out of the vortex, and motes drawn in from all around
			if (opt("parts") && parts.length < 380 && cx > -80 && cx < vw + 80 && cy > -120 && cy < vh + 80) {
				var mid:Number = p.y - 1.6;
				for (var k:int = 0; k < 2; k++) {
					var pa:Number = Math.random() * Math.PI * 2, pr:Number = 2.2 + Math.random() * 1.8;
					parts.push(new Particle(p.x + Math.cos(pa) * pr, mid + Math.sin(pa) * pr * 0.6, -Math.cos(pa) * pr * 1.4, -Math.sin(pa) * pr * 0.9, 0.7, Sprites.glow(Sprites.tint(col, 0.35))));
				}
				if (Math.random() < 0.5) parts.push(new Particle(p.x + (Math.random() - 0.5) * 0.8, mid, (Math.random() - 0.5) * 0.6, -2.5 - Math.random() * 2, 0.9, Sprites.spark(Sprites.tint(col, 0.6))));
			}
			return foot - gh + 4;
		}

		private function drawAura(cx:Number, cy:Number, col:uint, size:Number = 1):void {
			var pulse:Number = (Math.sin(time * 4) + 1) / 2;
			var rx:Number = (TS * 1.15 + pulse * 6) * size, ry:Number = rx * 0.45;
			var g:* = auraShape.graphics;
			g.clear();
			g.beginFill(col, 0.12 + pulse * 0.1);
			g.drawEllipse(-rx * 1.25, -ry * 1.25, rx * 2.5, ry * 2.5);
			g.endFill();
			g.beginFill(col, 0.22 + pulse * 0.12);
			g.drawEllipse(-rx, -ry, rx * 2, ry * 2);
			g.endFill();
			g.lineStyle(2, col, 0.55 + pulse * 0.3);
			g.drawEllipse(-rx * 0.8, -ry * 0.8, rx * 1.6, ry * 1.6);
			auraMtx.tx = cx; auraMtx.ty = cy;
			canvas.draw(auraShape, auraMtx);
		}

		/** The first time you come near a boss: its name across the screen, a roar and a shake. */
		private function introBosses():void {
			if (int(time * 4) == introTick) return;
			introTick = int(time * 4);
			for each (var e:Enemy in enemies) {
				if (!e.isBoss || e.dead || e.introduced) continue;
				var dx:Number = e.x - player.x, dy:Number = e.y - player.y;
				if (dx * dx + dy * dy > 11 * 11) continue;
				e.introduced = true;
				var col:uint = uint(e.def.col) || 0xff6060;
				showBanner(e.def.name, Sprites.tint(col, 0.3), 2.8);
				Sfx.play(Sfx.voiceOf(e.def), 0.9, 1);
				shake(0.45, 6);
				ring(e.x, e.y, col, 32);
				abil.anim("nova", e.x, e.y, 0.6, {col: col, r: 4});
			}
		}
		private var introTick:int = -1;

		private var previewMtx:Matrix = new Matrix();
		private static const RARITY_RANK:Object = {gd: 8, ar: 7, sf: 6, lg: 5, fb: 4, ut: 3, st: 2};

		private function drawBagPreview(b:LootBag, cx:Number, top:Number):void {
			var best:Object = null, bestR:Number = -1;
			for each (var it:Object in b.items) {
				if (!it) continue;
				var r:Number = (RARITY_RANK[it.rarity] || 0) * 10 + (it.tier || 0);
				if (r > bestR) { bestR = r; best = it; }
			}
			if (!best) return;
			var ic:BitmapData = Sprites.icon(best);
			var sc:Number = 0.62;
			previewMtx.identity();
			previewMtx.scale(sc, sc);
			previewMtx.translate(int(cx - ic.width * sc / 2), int(top - ic.height * sc - 4 + Math.sin(time * 3 + b.x) * 3));
			canvas.draw(ic, previewMtx, null, null, null, true);
		}

		/** Monsters that just died: {bd, x, y, t, big}. */
		private var corpses:Array = [];
		private var corpseMtx:Matrix = new Matrix();
		private var corpseCt:ColorTransform = new ColorTransform();

		private function drawCorpses():void {
			for (var i:int = corpses.length - 1; i >= 0; i--) {
				var c:Object = corpses[i];
				if (c.seq) {
					// a boss with a death of its own: staggers, kneels, falls, and crumbles to smoke
					c.t += frameDt;
					var dk:int = int(c.t / 0.26);
					if (dk >= c.n) { corpses.splice(i, 1); continue; }
					var dbd:BitmapData = Sprites.get(c.seq, dk, c.flip);
					corpseMtx.identity();
					corpseMtx.translate(scrX(c.x, c.y) - dbd.width / 2, scrY(c.x, c.y) + TS * 0.4 - dbd.height);
					canvas.draw(dbd, corpseMtx, null, null, null, false);
					continue;
				}
				var life:Number = c.big ? 0.9 : 0.35;
				c.t += frameDt;
				var f:Number = c.t / life;
				if (f >= 1) { corpses.splice(i, 1); continue; }
				var bd:BitmapData = c.bd;
				var sx:Number = 1 + f * 0.35, sy:Number = 1 - f * 0.85;
				var cx:Number = scrX(c.x, c.y), foot:Number = scrY(c.x, c.y) + TS * 0.4;
				corpseMtx.identity();
				corpseMtx.scale(sx, sy);
				corpseMtx.translate(cx - bd.width * sx / 2, foot - bd.height * sy);
				// flash white, then fade
				var w:Number = Math.max(0, 1 - f * 3) * 200;
				corpseCt.redOffset = corpseCt.greenOffset = corpseCt.blueOffset = w;
				corpseCt.alphaMultiplier = 1 - f;
				canvas.draw(bd, corpseMtx, corpseCt, null, null, false);
			}
		}

		private function drawEnemy(e:Enemy):void {
			var cx:Number = scrX(e.x, e.y), cy:Number = scrY(e.x, e.y);
			// fliers hover, walkers bob as they move and "breathe" when idle
			var bob:int;
			if (e.def.fly) bob = int((Math.sin(time * 3 + e.homeX) + 1) * 3);
			else if (e.moving) bob = int(Math.abs(Math.sin(e.stride)) * 3 + 0.5);
			else bob = int(time * 1.6 + e.homeX) % 2 == 0 ? 1 : 0;
			if (e.isBoss) {
				// pulsing aura on the ground and a slow hover
				drawAura(cx, cy + TS * 0.4, e.immune ? 0xff4080 : e.enraged ? 0xff2020 : uint(e.def.col));
				bob = int((Math.sin(time * 2.5 + e.homeX) + 1) * 2.5);
			}
			if (e.elite) drawAura(cx, cy + TS * 0.4, eliteCol(e.elite), 0.85);
			if (e.def.goblin) {
				drawAura(cx, cy + TS * 0.4, 0xffe060, 0.7);
				if (Math.random() < 0.5 && opt("parts")) parts.push(new Particle(e.x + Math.random() - 0.5, e.y - 0.3, 0, 1.5, 0.5, Sprites.glow(0xffe060)));
			}
			var top:Number = drawEntity(e.sprite, cx, cy, bob, !e.def.fly && !e.isBoss && world.inWater(e.x, e.y));
			if (e.elite || e.def.goblin) eliteLabels.push({e: e, x: cx, y: top});
			if (e.hp < e.maxHp) {
				var bw:int = e.isBoss ? 80 : 36;
				hpBar(cx - bw / 2, cy + TS * 0.4 + 6, bw, e.hp / e.maxHp);
			}
			if (e.immune) statusPip(cx, top - 6, 0xffff4080);
			else if (e.stunT > 0) statusPip(cx, top - 6, 0xfff0f040);
			else if (e.slowT > 0) statusPip(cx, top - 6, 0xff60a0ff);
		}

		// ------------------------------------------------------------ other players
		private function drawRemote(rp:RemotePlayer):void {
			var cx:Number = scrX(rp.x, rp.y), cy:Number = scrY(rp.x, rp.y);
			if (rp == hoverRemote || (playerMenu && playerMenu.name == rp.id)) drawAura(cx, cy + TS * 0.4, 0xffffff, 0.45);
			if (rp.profile && rp.profile.asc > 0) drawAscAura(cx, cy, int(rp.profile.asc), rp.x, rp.y);
			drawEntity(rp.sprite, cx, cy, 0, world.inWater(rp.x, rp.y));
		}

		/** Name tags under other players and chat bubbles over their heads. */
		private function updateTags():void {
			// elite and goblin name plates
			var ne:int = 0;
			for each (var el:Object in eliteLabels) {
				var et:TextField = eliteTags[ne];
				if (!et) { et = eliteTags[ne] = Ui.text(11, 0xffffff, true, "center", 200, true); tagLayer.addChild(et); }
				ne++;
				var en:Enemy = el.e;
				var label:String = en.def.goblin ? "Treasure Goblin" : en.elite + " " + en.def.name;
				if (et.text != label) et.text = label;
				et.textColor = en.def.goblin ? 0xffe060 : eliteCol(en.elite);
				et.x = int(el.x - et.width / 2); et.y = int(el.y - 16);
				et.visible = true;
			}
			for (; ne < eliteTags.length; ne++) eliteTags[ne].visible = false;
			eliteLabels.length = 0;
			var n:int = 0, nb:int = 0;
			var names:Boolean = opt("names"), bubblesOn:Boolean = opt("bubbles");
			for each (var rp:RemotePlayer in net.players) {
				if (!shown(rp)) continue;
				var cx:Number = scrX(rp.x, rp.y), cy:Number = scrY(rp.x, rp.y);
				if (cx < -60 || cy < -60 || cx > vw + 60 || cy > vh + 40) continue;
				var friend:uint = net.inParty(rp) ? 0x7fd8ff : net.inGuild(rp) ? 0x80ff80 : 0;
				if (names || rp == hoverRemote || friend) {
				var tf:TextField = tags[n];
				if (!tf) {
					tf = tags[n] = Ui.text(12, 0xffffff, true, "center", 160, true);
					tagLayer.addChild(tf);
				}
				n++;
				tagText(tf, rp.name, rp == hoverRemote ? Ui.GOLD : friend || 0xe8e8e8, rp.profile.title, rp.profile.md);
				tf.visible = true;
				tf.x = int(cx - tf.width / 2);
				tf.y = int(cy + TS * 0.4 + 1);
				if (rp.profile.gb) tagFlag(tf, rp.profile.gb);
				}
				if (rp.bubbleT > 0 && bubblesOn) {
					var b:Sprite = bubbles[nb];
					if (!b) {
						b = bubbles[nb] = new Sprite();
						b.addChild(Ui.text(12, 0x202020, true, "center", 170));
						tagLayer.addChild(b);
					}
					nb++;
					var bt:TextField = TextField(b.getChildAt(0));
					if (bt.text != rp.bubble) {
						bt.text = rp.bubble;
						b.graphics.clear();
						Ui.panel(b.graphics, -4, -2, bt.width + 8, bt.height + 4, 0xf4f4f0, 0x303030);
						b.graphics.beginFill(0xf4f4f0);
						b.graphics.moveTo(bt.width / 2 - 5, bt.height + 1);
						b.graphics.lineTo(bt.width / 2 + 5, bt.height + 1);
						b.graphics.lineTo(bt.width / 2, bt.height + 8);
						b.graphics.endFill();
					}
					b.visible = true;
					b.alpha = Math.min(1, rp.bubbleT * 2);
					b.x = int(cx - bt.width / 2);
					b.y = int(cy - TS * 0.6 - bt.height - 10);
				}
			}
			for (; n < tags.length; n++) tags[n].visible = false;
			for (; nb < bubbles.length; nb++) bubbles[nb].visible = false;
		}

		private function remoteAt(sx:Number, sy:Number):RemotePlayer {
			var best:RemotePlayer, bd:Number = 26 * 26;
			for each (var rp:RemotePlayer in net.players) {
				if (!shown(rp)) continue;
				var dx:Number = sx - scrX(rp.x, rp.y), dy:Number = sy - (scrY(rp.x, rp.y) - 4);
				if (dx * dx + dy * dy < bd) { bd = dx * dx + dy * dy; best = rp; }
			}
			return best;
		}

		/** Click another player (right-click in combat zones) for their menu. */
		private function updatePlayerClicks(dt:Number):void {
			hoverRemote = input.mx < VIEW_W && !uiCaptured() ? remoteAt(input.mx / zoom, input.my / zoom) : null;
			if (requestPopup) {
				requestT -= dt;
				if (requestT <= 0) closeRequest(!requestKeep);
			}
			if (!input.clicked && !input.rightClicked) return;
			if (playerMenu && !playerMenu.hitTestPoint(input.mx, input.my, true)) closePlayerMenu();
			if (hoverRemote && (input.rightClicked || world.isSafe(player.x, player.y))) openPlayerMenu(hoverRemote);
		}

		private function openPlayerMenu(rp:RemotePlayer):void {
			closePlayerMenu();
			var m:Sprite = new Sprite();
			m.name = rp.id;
			var gd:Object = net.guild;
			var rows:Array = [
				["Inspect", function():void { openInspect(rp); }],
				["Trade", function():void { net.requestTrade(rp); }],
				net.inParty(rp) ? ["Kick from party", function():void { net.kickParty(rp); }] : ["Invite to party", function():void { net.inviteParty(rp); }]
			];
			if (gd && gd.myRank >= Net.OFFICER && !net.inGuild(rp)) rows.push(["Invite to guild", function():void { net.inviteGuild(rp); }]);
			if (net.isFriend(rp)) rows.push(["Teleport", function():void { teleportTo(rp); }]);
			var h:int = 40 + rows.length * 36;
			Ui.panel(m.graphics, 0, 0, 160, h, 0x1e1e24, 0x8a8a9a, 0.97);
			var t:TextField = Ui.text(15, net.inParty(rp) ? 0x7fd8ff : net.inGuild(rp) ? 0x80ff80 : Ui.GOLD, true, "center", 160, true);
			t.htmlText = rp.name + (rp.profile.guild ? "\n<font size='11' color='#9a9aaa'>" + rp.profile.guild + "</font>" : "");
			t.y = 4;
			m.addChild(t);
			var y:int = rp.profile.guild ? 40 : 32;
			for each (var r:Array in rows) {
				var b:Sprite = Ui.button(r[0], 140, 30, menuFn(r[1]), 13);
				b.x = 10; b.y = y;
				m.addChild(b);
				y += 36;
			}
			m.graphics.clear();
			Ui.panel(m.graphics, 0, 0, 160, y + 4, 0x1e1e24, 0x8a8a9a, 0.97);
			m.x = int(Math.min(VIEW_W - 166, input.mx + 8));
			m.y = int(Math.max(4, Math.min(VIEW_H - y - 10, input.my - 20)));
			playerMenu = m;
			addChild(m);
			Sfx.play("click", 0.5);
		}

		private function menuFn(fn:Function):Function {
			return function():void { closePlayerMenu(); fn(); };
		}

		private function closePlayerMenu():void {
			if (playerMenu && playerMenu.parent) { removeChild(playerMenu); refocus(); }
			playerMenu = null;
		}

		public function openInspect(rp:RemotePlayer):void {
			closeInspect();
			var self:Game = this;
			net.inspect(rp, function(profile:Object):void {
				closeInspect();
				inspectWin = new InspectWindow(self, rp, profile);
				inspectWin.x = int((VIEW_W - InspectWindow.W) / 2);
				inspectWin.y = 36;
				addChild(inspectWin);
			});
		}

		/** Admins: the bug reports (the server's answer to /bugs). */
		public function openBugs(list:Array):void {
			closeBugs();
			bugsWin = new BugsWindow(this, list);
			bugsWin.x = int((VIEW_W - BugsWindow.W) / 2);
			bugsWin.y = 40;
			addChild(bugsWin);
		}

		public function closeBugs():void {
			if (bugsWin && bugsWin.parent) { removeChild(bugsWin); refocus(); }
			bugsWin = null;
		}

		/** Your pet and its bag (J). */
		public function togglePet():void {
			if (petWin) { if (petWin.parent) removeChild(petWin); petWin = null; refocus(); return; }
			petWin = new PetWindow(this);
			petWin.x = int((VIEW_W - PetWindow.W) / 2);
			petWin.y = 60;
			addChild(petWin);
		}

		public function refreshHud():void { hud.refresh(); if (petWin) petWin.refresh(); }

		/** The Oracle: asks the server for your boss record (it opens when the answer comes). */
		public function toggleOracle():void {
			if (oracleWin) { closeOracle(); return; }
			if (!net.online) { msg("The Oracle keeps its record on the server: play online to see it.", 0xff8080); return; }
			Online.send({t: "oracleView"});
		}

		/** The server says a boss's Oracle collection is complete: its stat for every hero. */
		public function oracleCompleted(id:String, done:Array, stat:String):void {
			Save.data.oracleDone = done;
			var d:Object = Data.ENEMIES[id];
			var amt:int = stat == "hp" || stat == "mp" ? 5 : 1;
			showBanner("Collection complete: " + (d ? d.name : id) + "!", 0xb9a9ff, 4);
			msg("The Oracle: you've found every unique drop of " + (d ? d.name : id) + ". Every hero gets +" + amt + " " + Data.STAT_NAMES[stat] + ", and you earned the title \"" + Data.findTitle("oracle_" + id).name + "\".", 0xb9a9ff);
			Sfx.play("rare");
			burst(player.x, player.y, 0xb9a9ff, 40);
			hud.refresh();
			if (oracleWin) Online.send({t: "oracleView"});
		}

		public function openOracle(o:Object):void {
			if (oracleWin) { oracleWin.setData(o); return; }
			oracleWin = new OracleWindow(this, o);
			oracleWin.x = int((Ui.W - OracleWindow.W) / 2);
			oracleWin.y = int((Ui.H - OracleWindow.H) / 2);
			addChild(oracleWin);
		}

		// ------------------------------------------------------------ the Endless Abyss
		/** Whether this hero may go into the Endless Abyss now (says why not). */
		private function deepAllowed():Boolean {
			if (!net.online || !(Online.welcome && Online.welcome.serverMonsters)) { msg("The Endless Abyss needs a server that runs its monsters: play online on Eldmere to go in.", 0xff8080); return false; }
			return true;
		}

		private var wavePanel:WavePanel;

		/** Into the Endless Abyss: a new arena (a new run) unless a seed is given (following someone in). */
		public function enterDeep(seed:uint):void {
			if (!deepAllowed()) return;
			if (!seed) seed = 1 + uint(Math.random() * 0x7ffffffe);
			dropWorldLabels(dungeonWorld);
			dungeonWorld = new World("abyss", "The Endless Abyss");
			dungeonWorld.key = "deep:" + seed;
			if (boonPicker) { if (boonPicker.parent) removeChild(boonPicker); boonPicker = null; }
			switchWorld(dungeonWorld, dungeonWorld.spawnX, dungeonWorld.spawnY);
			startRun();
			player.invulnT = 3;
			player.bossDmg = 0;
			Sfx.play("portal");
			showBanner("The Endless Abyss", 0xd080ff, 3);
			msg("An Abyss run: you start fresh at level 1, in T1 gear with an empty bag, and everything you find here is the run's own (better gear the deeper you go). " +
				"Every wave cleared earns Abyss Points for the Abyss Shop by the portal. When you leave (R) or fall, your hero comes back exactly as it went in.", 0xd080ff);
		}

		/** The server's word on the waves (WavePanel). */
		public function deepWave(m:Object):void {
			if (!world || world.key.indexOf("deep:") != 0) return;
			if (!wavePanel) {
				wavePanel = new WavePanel();
				wavePanel.x = 306; // (between the boss panel and the currencies)
				wavePanel.y = 8;
				addChild(wavePanel);
			}
			wavePanel.update(m);
			if (m.state == "fight" && m.mods is Array) {
				showBanner("Wave " + m.wave + (m.boss ? ": " + m.boss + "!" : ""), m.boss ? 0xff60ff : 0xd080ff, 2.5);
				Sfx.play(m.boss ? "boss" : "portal");
				var md:Array = [];
				for each (var mid:String in m.mods) { var mo:Object = Data.findDeepMod(mid); if (mo) md.push(mo.name + " (" + mo.desc.toLowerCase() + ")"); }
				if (md.length) msg("Wave " + m.wave + ": " + md.join(", ") + ".", 0xd080ff);
			} else if (m.state == "restless") {
				msg("The Abyss grows restless... elites pour in until the wave is cleared!", 0xff5060);
				Sfx.play("boss");
			} else if (m.state == "cleared" && m.chest) {
				msg("Wave " + m.wave + " cleared! " + m.chest + " has appeared in the middle of the arena.", 0xd080ff);
				Sfx.play("fanfare");
			}
		}

		private function tickWaves():void {
			if (!wavePanel) return;
			if (!world || world.key.indexOf("deep:") != 0) { if (wavePanel.parent) removeChild(wavePanel); wavePanel = null; return; }
			wavePanel.tick(frameDt);
			// (above the quest arrow and name tags, which the boss up north brings close to it)
			if (wavePanel.parent == this && getChildIndex(wavePanel) < numChildren - 1) setChildIndex(wavePanel, numChildren - 1);
		}

		public function toggleAbyss():void {
			if (abyssWin) { if (abyssWin.parent) removeChild(abyssWin); abyssWin = null; refocus(); return; }
			if (!net.online) { msg("The Endless Abyss is on the server: play online to see it.", 0xff8080); return; }
			abyssWin = new AbyssWindow(this, player.cls.id);
			abyssWin.x = int((Ui.W - AbyssWindow.W) / 2);
			abyssWin.y = int((Ui.H - AbyssWindow.H) / 2);
			addChild(abyssWin);
		}

		/** The server's board for the window. */
		public function deepBoard(m:Object):void { if (abyssWin) abyssWin.setData(m); }

		/** The run: on (floor, boons) or over. */
		public function abyssRun(m:Object):void {
			if (m.on) { abyssRunInfo = {wave: int(m.wave), boons: (m.boons as Array) || []}; runWave = int(m.wave); }
			else {
				abyssRunInfo = null;
				if (boonPicker) { if (boonPicker.parent) removeChild(boonPicker); boonPicker = null; }
			}
			Player.deepBoons = abyssRunInfo ? abyssRunInfo.boons : null;
			hud.refresh();
			if (abyssWin) abyssWin.refresh();
		}

		/** A boss wave is cleared: pick a boon. */
		public function abyssBoons(m:Object):void {
			if (boonPicker && boonPicker.parent) removeChild(boonPicker);
			boonPicker = new BoonPicker(this, int(m.wave), m.choices as Array);
			boonPicker.x = int((VIEW_W - BoonPicker.W) / 2);
			boonPicker.y = int(VIEW_H * 0.52);
			addChild(boonPicker);
		}

		public function pickBoon(id:String):void {
			Online.send({t: "abyssBoon", id: id});
			if (boonPicker) { if (boonPicker.parent) removeChild(boonPicker); boonPicker = null; refocus(); }
		}

		/** Ascension (/ascend, or the Skill Tree's button): the hero's reset and the account's tree. */
		public function toggleAscend():void {
			if (ascWin) { if (ascWin.parent) removeChild(ascWin); ascWin = null; refocus(); return; }
			if (!net.online) { msg("Ascension is kept by the server: play online to ascend.", 0xff8080); return; }
			ascWin = new AscendWindow(this);
			ascWin.x = int((Ui.W - AscendWindow.W) / 2);
			ascWin.y = int((Ui.H - AscendWindow.H) / 2);
			addChild(ascWin);
		}

		/** Asks the server to ascend this hero (it answers with "asc" and the reset hero). */
		public function ascend():void {
			if (shopWaiting) return;
			if (runSnap) { msg("Finish your Abyss run first: the hero on a run is the run's own.", 0xff8080); return; }
			if (net.shopRequest({t: "ascend"})) shopWaiting = true;
		}

		/** The server's answer: the account's tree (and, after an ascension, the hero's new count). */
		public function ascUpdated(m:Object):void {
			shopWaiting = false;
			Save.data.asc = m.asc;
			if (m.seq) Save.data.tradeSeq = int(m.seq);
			if (m.ascended) {
				showBanner("ASCENDED!", 0xffd75e, 4);
				Sfx.play("rare");
				burst(player.x, player.y, 0xffd75e, 60);
			}
			hud.refresh();
			if (ascWin) ascWin.refresh();
		}

		public function closeOracle():void {
			if (oracleWin && oracleWin.parent) { removeChild(oracleWin); refocus(); }
			oracleWin = null;
		}

		/** Admins: the anti-cheat's flagged players (the server's answer to /flags). */
		public function openFlags(list:Array):void {
			closeFlags();
			flagsWin = new FlagsWindow(this, list);
			flagsWin.x = int((VIEW_W - FlagsWindow.W) / 2);
			flagsWin.y = 30;
			addChild(flagsWin);
		}

		public function closeFlags():void {
			if (flagsWin && flagsWin.parent) { removeChild(flagsWin); refocus(); }
			flagsWin = null;
		}

		public function closeInspect():void {
			if (inspectWin && inspectWin.parent) { removeChild(inspectWin); refocus(); }
			inspectWin = null;
		}

		/** The connection says another player said something. */
		/** A role's badge in chat: [Owner], [Admin], [Mod] or [VIP]. */
		public static function roleBadge(role:String):String {
			var b:Object = {owner: ["Owner", "#ff5a5a"], admin: ["Admin", "#ffb040"], mod: ["Mod", "#60c8ff"], tester: ["Tester", "#80e0a0"], vip: ["VIP", "#ffd75e"]}[role];
			return b ? "<font color='" + b[1] + "'><b>[" + b[0] + "]</b></font> " : "";
		}

		public function netSay(rp:RemotePlayer, text:String, role:String = ""):void {
			if (!shown(rp)) return;
			pushChat(roleBadge(role) + "<font color='#ffffff'><b>&lt;" + rp.name + "&gt;</b></font> <font color='#d8d8d8'>" + text.replace(/</g, "&lt;") + "</font>");
			rp.say(text);
		}

		/** Party / guild chat (the sender may be anywhere). */
		public function channelSay(name:String, text:String, channel:String):void {
			var col:String = channel == "party" ? "#7fd8ff" : "#80ff80";
			pushChat("<font color='" + col + "'><b>[" + (channel == "party" ? "Party" : "Guild") + "] &lt;" + name + "&gt;</b> " + text.replace(/</g, "&lt;") + "</font>");
			for each (var rp:RemotePlayer in net.players) if (rp.name == name) rp.say(text);
		}

		/** Hidden players (the "Party & guild" setting) are not drawn and can't be clicked. */
		public function shown(rp:RemotePlayer):Boolean {
			if (rp.far) return false;
			// anyone farther than the server shares positions for is only a stale guess
			var dx:Number = rp.x - player.x, dy:Number = rp.y - player.y;
			if (dx * dx + dy * dy > 34 * 34) return false;
			return opt("allplayers") || net.isFriend(rp);
		}

		/** Party or guild changed. */
		public function socialChanged():void {
			if (social) social.refresh();
			// the Guild Hall flies your guild's banner
			// (this can come while the game is still starting up, before net is set)
			var gd:Object = net ? net.guild : null;
			for each (var st:Object in stations) if (st.flag) st.spr = Sprites.hallFlag(gd ? gd.banner : "");
			if (!gd) hallView = null;
			// out of the guild while in its hall: back to the Nexus
			if (!gd && guildWorld && world == guildWorld) { guildWorld = null; nexusNow(); }
		}

		public function toggleSocial(tab:int = -1):void {
			if (social && (tab < 0 || social.tab == tab)) { removeChild(social); social = null; refocus(); return; }
			if (!social) {
				social = new SocialWindow(this);
				social.x = int((VIEW_W - SocialWindow.W) / 2);
				social.y = 40;
				addChild(social);
			}
			if (tab >= 0) social.show(tab);
		}

		/** T / star tab: the skill tree. */
		public function toggleSkills():void {
			if (skillWin) { removeChild(skillWin); skillWin = null; refocus(); return; }
			skillWin = new SkillWindow(this);
			skillWin.x = int((Ui.W - SkillWindow.W) / 2);
			skillWin.y = int((Ui.H - SkillWindow.H) / 2);
			addChild(skillWin);
		}

		// ------------------------------------------------------------ test fights (creator tools)
		/**
		 * Set by the Boss Maker before a test fight starts: {name, def (an enemy
		 * definition), map (Map Builder arena or null), cls}. The fight runs
		 * offline on a throwaway save.
		 */
		public static var sandbox:Object;

		/** The arena used when a test fight has no map of its own. */
		public static function defaultArena():Object {
			var w:int = 31, h:int = 27;
			var m:Object = {w: w, h: h, tiles: [], objs: [], spawn: [15, 22], boss: [15, 7]};
			for (var y:int = 0; y < h; y++) for (var x:int = 0; x < w; x++) {
				var edge:int = Math.min(Math.min(x, w - 1 - x), Math.min(y, h - 1 - y));
				m.tiles.push(edge == 0 ? World.WALL : edge <= 2 ? World.BLOODSTONE : World.ARENA);
				m.objs.push(0);
			}
			for each (var b:Array in [[3, 3], [27, 3], [3, 23], [27, 23]]) m.objs[b[1] * w + b[0]] = 7;
			return m;
		}

		private function startSandbox():void {
			var sb:Object = sandbox;
			World.customMap = sb.map || defaultArena();
			var w:World = new World("custom", sb.name);
			w.key = soloKey();
			arenaWorld = w;
			// a strong test hero: level 20, maxed stats and good gear
			var p:Player = player;
			p.level = Player.MAX_LEVEL;
			for each (var s:String in Data.STATS) p.stats[s] = p.cls.max[s];
			p.weapon = Data.makeWeapon(p.cls.weapon, 6);
			p.ability = Data.makeAbility(p.cls.abilityType, 5);
			p.armor = Data.makeArmor(p.cls.armor, 6);
			p.ring = Data.makeRing("def", 4);
			p.hpPots = p.mpPots = Player.MAX_POTS;
			Data.ENEMIES["custom_test"] = sb.def;
			restartSandbox();
			msg("Test fight: " + sb.name + ". R restarts the fight; Esc > Save & Quit goes back to the creator.", Ui.GOLD);
			msg("Nothing here touches your account: no loot, gold or fame is kept.", 0xaaaaaa);
		}

		private function restartSandbox():void {
			var w:World = arenaWorld;
			var m:Object = World.customMap;
			for each (var old:Enemy in w.enemies) old.dead = true;
			w.enemies.length = 0;
			w.bags.length = 0;
			shots.length = 0;
			switchWorld(w, w.spawnX, w.spawnY);
			player.hp = player.maxHp;
			player.mp = player.maxMp;
			player.invulnT = 2;
			for (var st:String in player.status) player.status[st] = 0;
			var e:Enemy = new Enemy("custom_test", w.mapX + m.boss[0] + 0.5, w.mapY + m.boss[1] + 0.5, World.ARENA_ZONE);
			w.boss = e;
			w.enemies.push(e);
			player.bossDmg = 0;
			showBanner(sandbox.name, sandbox.def.col || 0xff6060, 2.5);
		}

		/** Book button / K / /wiki: every boss and its drops. */
		/** The server sent the fastest event kills. */
		public function recordsArrived(r:Object, season:Object = null):void {
			WikiWindow.records = r || {};
			if (season) WikiWindow.season = season;
			if (wiki) wiki.recordsChanged();
		}

		public function toggleWiki():void {
			if (wiki) { removeChild(wiki); wiki = null; refocus(); return; }
			wiki = new WikiWindow(this);
			wiki.x = int((VIEW_W - WikiWindow.W) / 2);
			wiki.y = 40;
			addChild(wiki);
		}

		/** Teleport to a player in the same world (RotMG style: click them on the minimap, or /tp name). */
		public function teleportTo(rp:RemotePlayer):void {
			// (the server may keep teleports to party and guild members only: config teleportToAnyone)
			var anyone:Boolean = Online.welcome && Online.welcome.tpAny;
			if (!anyone && !net.isFriend(rp)) { msg("You can only teleport to party and guild members.", 0xff8080); return; }
			if (net.players.indexOf(rp) < 0) { msg(rp.name + " isn't in this world.", 0xff8080); return; }
			if (tpT > 0) { msg("Teleport is ready in " + Math.ceil(tpT) + "s.", 0xff8080); return; }
			// where they really are comes from the server, not from our (possibly old) copy
			net.requestTeleport(rp);
		}

		/** /glands: the server's spot in the Godlands arrived. */
		public function glandsArrive(x:Number, y:Number):void {
			if (world.kind != "realm" || player.hp <= 0) return;
			burst(player.x, player.y, 0xd090ff, 14);
			player.x = x; player.y = y; player.invulnT = 1.5;
			camX = player.x; camY = player.y;
			burst(player.x, player.y, 0xd090ff, 18);
			msg("Teleported to the Godlands.", 0xd090ff);
			Sfx.play("portal");
		}

		/** The teleport target's real position arrived. */
		public function teleportArrive(x:Number, y:Number, name:String):void {
			if (tpT > 0 || player.hp <= 0) return;
			tpT = 10;
			burst(player.x, player.y, 0x9a7cff, 14);
			player.x = x; player.y = y;
			player.invulnT = Math.max(player.invulnT, 1);
			camX = player.x; camY = player.y;
			burst(player.x, player.y, 0x9a7cff, 18);
			Sfx.play("portal", 0.5);
			msg("Teleported to " + name + ".", 0x9a7cff);
		}

		/** Starts a guild (costs gold). */
		public function createGuild(name:String):void {
			if (gold < Net.GUILD_COST) { msg("Creating a guild costs " + Ui.commas(Net.GUILD_COST) + " gold.", 0xff8080); return; }
			net.createGuild(name, guildMade);
		}

		private function guildMade(err:String):void {
			if (err) { msg(err, 0xff8080); return; }
			if (gold < Net.GUILD_COST) return;
			addGold(-Net.GUILD_COST);
			Save.flush();
			showBanner("Guild founded: " + net.guild.name, 0x80ff80, 3);
			msg("You founded " + net.guild.name + "! Invite players from their menu.", 0x80ff80);
			Sfx.play("level");
			socialChanged();
		}

		/** What other players see of you (sent to the server). */
		/** Online with server-run monsters: drops come from the server. */
		public function get serverLoot():Boolean {
			// (even while reconnecting: monsters your game runs meanwhile drop nothing the server didn't roll)
			return net is ServerNet && Online.welcome && Online.welcome.serverMonsters;
		}

		public function myProfile():Object {
			var p:Player = player;
			return {lk: p.frt + lootLuck(), hs: p.highStakes && p.rank("highstakes") > 0, cls: p.cls.id, skin: p.skin, dye: p.dye, title: p.title, level: p.level, fame: p.fame, maxed: p.maxedCount,
				equip: [p.weapon, p.ability, p.armor, p.ring], guild: net && net.guild ? net.guild.name : ""};
		}

		public function get trading():Boolean { return tradeWin != null; }

		/** /join: go to the world a party or guild member is in. */
		public function joinPlayer(name:String):void {
			var key:String = net.worldOf(name);
			if (!net.online) { msg("/join works when you're playing online.", 0xff8080); return; }
			if (!key) { msg("You can only join party or guild members who are online.", 0xff8080); return; }
			if (key == world.key) { msg("You're already there.", 0xaaaaaa); return; }
			var parts:Array = key.split(":");
			if (parts[0] == "nexus") { nexus(); return; }
			if (parts[0] == "realm") {
				var ri:int = realmNames.indexOf(parts[1]);
				if (ri < 0) { msg("That realm is gone.", 0xff8080); return; }
				travel(function():void { enterPortal(ri); });
				return;
			}
			if (parts[0] == "dg") {
				var di:int = int(parts[1]), seed:uint = uint(parts[2]);
				travel(function():void { enterDungeon(di, seed); });
				msg("Following " + name + " into " + Data.theName(Data.DUNGEONS[di].name) + ".", Data.DUNGEONS[di].color);
				return;
			}
			msg(name + " is somewhere you can't follow.", 0xff8080);
		}

		/** Opens the chat box with some text already typed. */
		public function chatWith(text:String):void {
			openChat();
			chatInput.text = text;
			chatInput.setSelection(text.length, text.length);
		}

		public function get tradeAsking():Boolean { return requestPopup != null || tradeWin != null; }

		/** The connection says someone wants to trade with you. */
		public function tradeRequested(rp:RemotePlayer):void {
			askPopup("<font color='#d0b8ff'>" + rp.name + "</font> wants to trade with you.", 0xc8a0ff,
				function():void { net.answerTrade(rp, true); },
				function():void { net.answerTrade(rp, false); });
			Sfx.play("trade", 0.6);
		}

		private var requestNo:Function;
		/** A party or guild invite: left waiting (the party & guild window can still join it) when its popup goes unanswered. */
		private var requestKeep:Boolean = false;

		/** Accept / Decline popup (trade, party and guild invites). Unanswered, it declines itself after 20s. */
		public function askPopup(html:String, color:uint, onYes:Function, onNo:Function, keep:Boolean = false):void {
			closeRequest(!requestKeep);
			requestKeep = keep;
			requestNo = onNo;
			requestT = 20;
			var w:int = 360;
			var pop:Sprite = new Sprite();
			Ui.panel(pop.graphics, 0, 0, w, 92, 0x1e1e24, color, 0.97);
			var t:TextField = Ui.text(15, 0xffffff, true, "center", w - 20, true);
			t.htmlText = html;
			t.x = 10; t.y = 10;
			pop.addChild(t);
			var yes:Sprite = Ui.button("Accept", 140, 32, function():void { requestNo = null; closeRequest(false); onYes(); }, 15);
			yes.x = 30; yes.y = 50;
			pop.addChild(yes);
			var no:Sprite = Ui.button("Decline", 140, 32, function():void { closeRequest(true); }, 15);
			no.x = w - 170; no.y = 50;
			pop.addChild(no);
			pop.x = int((VIEW_W - w) / 2);
			pop.y = 64;
			requestPopup = pop;
			addChild(pop);
			msg(t.text, color);
		}

		private function closeRequest(decline:Boolean):void {
			if (requestPopup && requestPopup.parent) { removeChild(requestPopup); refocus(); }
			requestPopup = null;
			var no:Function = requestNo;
			requestNo = null;
			if (decline && no != null) no();
		}

		/** The connection opened a trade. */
		public function openTrade(s:TradeSession):void {
			closeStation();
			closePlayerMenu();
			closeInspect();
			closeRequest(false);
			if (tradeWin && tradeWin.parent) removeChild(tradeWin);
			tradeWin = new TradeWindow(this, s);
			tradeWin.x = int((VIEW_W - tradeWin.W) / 2);
			tradeWin.y = int(Math.max(40, (VIEW_H - tradeWin.H) / 2 - 30));
			addChild(tradeWin);
			msg("Trading with " + s.partner.name + ".", 0xc8a0ff);
			Sfx.play("trade", 0.6);
		}

		public function closeTrade():void {
			if (net.trade) net.cancelTrade();
			else tradeEnded(null);
		}

		/** The trade finished (ok) or was called off. */
		/** Keys go back to the game after a window closes (a removed button would keep the focus). */
		private function refocus():void {
			if (stage && !(chatInput && chatInput.visible)) stage.focus = stage;
		}

		public function tradeEnded(text:String, ok:Boolean = false):void {
			if (tradeWin && tradeWin.parent) { removeChild(tradeWin); refocus(); }
			tradeWin = null;
			if (text) msg(text, ok ? 0x5ae06a : 0xff8080);
			if (ok) {
				Sfx.play("trade");
				saveCharacter();
				hud.refresh();
			}
		}

		/** Another player fires at a monster. */
		public function botShoot(rp:RemotePlayer, ang:Number, ghost:Boolean = false):void {
			var w:Object = rp.profile.equip[0];
			if (!w || !w.shape) return;
			var fr:Vector.<BitmapData> = Sprites.projectile(w.shape, w.col, w.size || 3);
			for (var k:int = 0; k < (w.shots || 1); k++) {
				var a:Number = ang + (w.shots > 1 && !w.parallel ? (k - (w.shots - 1) / 2) * w.arc * Math.PI / 180 : 0);
				var s:Projectile = new Projectile(rp.x, rp.y, a, w.spd, w.life, int((w.dmin + w.dmax) / 2 * 0.5), false, 0.25, fr, w.pierce, rp.name, null);
				s.bot = true;
				s.ghost = ghost;
				s.shown = shown(rp);
				s.motion = w.motion;
				if (k % 2 == 1) s.phase = Math.PI;
				shots.push(s);
			}
		}

		private function botHit(e:Enemy, s:Projectile):void {
			if (e.dead || e.immune) return;
			var d:int = Math.max(s.dmg - e.defense, int(s.dmg * 0.15));
			e.hp -= d;
			e.hitT = 0.08;
			sparks(s.x, s.y, e.def.col, 1);
			if (e.hp <= 0) killEnemy(e);
		}

		/** A name plate: the name, and under it the player's title if they wear one (only redrawn when it changes). */
		/** A guild member's banner, just left of their name. */
		private function tagFlag(tf:TextField, id:String):void {
			var bd:BitmapData = Sprites.bannerFlag(id);
			if (!bd) return;
			var lx:Number = tf.x + (tf.width - tf.textWidth) / 2 - bd.width - 3;
			flagPt.x = int(lx); flagPt.y = int(tf.y + 3);
			canvas.copyPixels(bd, bd.rect, flagPt, null, null, true);
		}
		private var flagPt:Point = new Point();

		private function tagText(tf:TextField, who:String, col:uint, title:String, mode:String = ""):void {
			var key:String = who + "|" + col + "|" + (title || "") + "|" + (mode || "");
			if (tf.name == key) return;
			tf.name = key;
			var t:Object = Data.findTitle(title);
			// Ironman, Hardcore and Group Ironman heroes wear their mode by their name (IM, HC, GIM)
			var md:Object = mode ? Data.findMode(mode) : null;
			tf.htmlText = "<font color='" + Ui.hex(col) + "'>" + who + "</font>" +
				(md && md.id ? " <font size='10' color='" + Ui.hex(md.col) + "'>" + md.tag + "</font>" : "") +
				(t ? "\n<font size='10' color='" + Ui.hex(t.col || 0xc8c8d8) + "'>" + t.name + "</font>" : "");
		}

		/** An ascended hero's aura: a ring of light at its feet, its colour by how often it has ascended. */
		private function drawAscAura(cx:Number, cy:Number, n:int, wx:Number, wy:Number):void {
			if (n <= 0) return;
			var col:uint = Data.ASC_AURAS[Math.min(4, n)];
			if (n >= 4) col = [0xff60ff, 0x60c0ff, 0x60ff90, 0xffe060][int(time * 2) % 4];
			drawAura(cx, cy + TS * 0.4, col, 0.5 + Math.min(4, n) * 0.08);
			if (opt("parts") && Math.random() < 0.08 * Math.min(4, n) && parts.length < 400)
				parts.push(new Particle(wx + (Math.random() - 0.5) * 0.8, wy - Math.random() * 0.4, 0, -0.9, 0.6, Sprites.glow(col)));
		}

		private function drawPlayer():void {
			var p:Player = player;
			var cx:Number = scrX(p.x, p.y), cy:Number = scrY(p.x, p.y);
			if (p.asc > 0 && p.hp > 0) drawAscAura(cx, cy, p.asc, p.x, p.y);
			if (dyingT <= 0 && p.hp > 0) heroRing(cx, cy, p);
			if (dyingT > 0 || p.hp <= 0) drawEntity(Sprites.get("grave"), cx, cy, 0);
			else if (!(p.invulnT > 0 && int(time * 12) % 2 == 0)) drawEntity(p.sprite, cx, cy, p.moving ? 0 : int(time * 1.6) % 2, world.inWater(p.x, p.y));
			tagText(nameTag, p.name, 0xffe36e, p.title, p.mode);
			nameTag.x = int(cx - nameTag.width / 2);
			nameTag.y = int(cy + TS * 0.4 + 1);
			if (net && net.guild && net.guild.banner) tagFlag(nameTag, net.guild.banner);
			hpBar(cx - 20, cy + TS * 0.4 + (p.title ? 35 : 21), 40, p.hp / p.maxHp);
		}

		/**
		 * Your health and mana as a ring at your hero's feet, so you never have to look away from the fight:
		 * health fills the left half from the bottom up (red, throbbing when low), mana the right (blue), and a
		 * gold pip at the front lights up when your ability is ready.
		 */
		private function heroRing(cx:Number, cy:Number, p:Player):void {
			var g:* = auraShape.graphics;
			g.clear();
			var rx:Number = TS * 0.6, ry:Number = TS * 0.24;
			var hf:Number = Math.max(0, Math.min(1, p.hp / p.maxHp)), mf:Number = Math.max(0, Math.min(1, p.mp / p.maxMp));
			ringArc(g, rx, ry, Math.PI * 0.5, Math.PI * 1.5, 0x000000, 0.5, 5);
			ringArc(g, rx, ry, -Math.PI * 0.5, Math.PI * 0.5, 0x000000, 0.5, 5);
			var low:Boolean = hf < 0.3;
			if (hf > 0) ringArc(g, rx, ry, Math.PI * 0.5, Math.PI * (0.5 + hf), low ? 0xff3040 : 0xe0303e, low ? 0.6 + 0.4 * Math.sin(time * 10) : 0.95, 3);
			if (mf > 0) ringArc(g, rx, ry, Math.PI * (0.5 - mf), Math.PI * 0.5, 0x4a78ff, 0.95, 3);
			var ready:Boolean = p.abilityT <= 0 && p.ability != null;
			g.lineStyle(1, 0x000000, 0.8);
			g.beginFill(ready ? 0xffd75e : 0x5a5060, ready ? 1 : 0.8);
			g.drawCircle(0, ry, ready ? 3.5 : 2.5);
			g.endFill();
			g.lineStyle();
			auraMtx.tx = cx; auraMtx.ty = cy + TS * 0.42;
			canvas.draw(auraShape, auraMtx);
		}

		private static function ringArc(g:*, rx:Number, ry:Number, a0:Number, a1:Number, col:uint, alpha:Number, w:Number):void {
			g.lineStyle(w, col, alpha, false, "normal", "none");
			var n:int = 18;
			for (var i:int = 0; i <= n; i++) {
				var a:Number = a0 + (a1 - a0) * i / n;
				if (i == 0) g.moveTo(Math.cos(a) * rx, Math.sin(a) * ry); else g.lineTo(Math.cos(a) * rx, Math.sin(a) * ry);
			}
			g.lineStyle();
		}

		/** The realm's event bosses off screen: an arrow at the edge of the view pointing to each, with its distance. */
		private var arrowTf:TextField;
		private var arrowMtx:Matrix = new Matrix();
		private function drawBossArrows():void {
			// (a brand-new hero isn't shown the way to bosses it can't yet survive)
			if (!world || world.kind != "realm" || player.level < 5) return;
			var evs:Array = liveEvents();
			if (!evs.length) return;
			if (!arrowTf) { arrowTf = Ui.text(13, 0xffffff, true, "left", 0, true); arrowTf.autoSize = "left"; arrowTf.filters = [new GlowFilter(0x000000, 1, 3, 3, 5)]; }
			var pcx:Number = scrX(player.x, player.y), pcy:Number = scrY(player.x, player.y);
			var top:Number = 34, bot:Number = vh - (Hud.STRIP_H + 40) / zoom, lft:Number = 30, rgt:Number = vw - 30;
			var placed:Array = [];
			for each (var b:Enemy in evs) {
				// (the one your quest arrow already points at doesn't need a second)
				if (b == questTarget) continue;
				var sx:Number = scrX(b.x, b.y), sy:Number = scrY(b.x, b.y);
				if (sx > 0 && sx < vw && sy > 0 && sy < vh) continue;
				var dx:Number = sx - pcx, dy:Number = sy - pcy;
				// along the line from you to it, as far as the edge of the view
				var t:Number = 1e9;
				if (dx > 0) t = Math.min(t, (rgt - pcx) / dx); else if (dx < 0) t = Math.min(t, (lft - pcx) / dx);
				if (dy > 0) t = Math.min(t, (bot - pcy) / dy); else if (dy < 0) t = Math.min(t, (top - pcy) / dy);
				var ax:Number = pcx + dx * t, ay:Number = pcy + dy * t, ang:Number = Math.atan2(dy, dx);
				// (two bosses the same way: the second arrow steps along the edge, so neither hides the other)
				var onSide:Boolean = ax <= lft + 1 || ax >= rgt - 1;
				var stepX:Number = ax < vw / 2 ? 210 : -210;
				for (var tries:int = 0; tries < 4; tries++) {
					var clash:Boolean = false;
					// (names run sideways: along the top or bottom they need a label's width apart)
					for each (var pp:Array in placed) if (Math.abs(pp[0] - ax) < (onSide ? 34 : 190) && Math.abs(pp[1] - ay) < 34) clash = true;
					if (!clash) break;
					if (onSide) ay += 38; else ax += stepX;
				}
				placed.push([ax, ay]);
				var col:uint = uint(b.def.col) || 0xff40ff;
				var g:* = auraShape.graphics;
				g.clear();
				g.lineStyle(2, 0x000000, 0.9);
				g.beginFill(col, 0.95);
				g.moveTo(Math.cos(ang) * 13, Math.sin(ang) * 13);
				g.lineTo(Math.cos(ang + 2.4) * 10, Math.sin(ang + 2.4) * 10);
				g.lineTo(Math.cos(ang) * -3, Math.sin(ang) * -3);
				g.lineTo(Math.cos(ang - 2.4) * 10, Math.sin(ang - 2.4) * 10);
				g.endFill();
				g.lineStyle();
				auraMtx.tx = ax; auraMtx.ty = ay;
				canvas.draw(auraShape, auraMtx);
				var dist:int = int(Math.sqrt((b.x - player.x) * (b.x - player.x) + (b.y - player.y) * (b.y - player.y)));
				arrowTf.htmlText = b.def.name + "  <font color='#ffd75e'>" + dist + "</font>";
				arrowMtx.tx = Math.max(4, Math.min(vw - arrowTf.width - 4, ax - Math.cos(ang) * 22 - arrowTf.width / 2));
				arrowMtx.ty = Math.max(4, Math.min(vh - 20, ay - Math.sin(ang) * 22 - arrowTf.height / 2));
				canvas.draw(arrowTf, arrowMtx);
			}
		}

		private function statusPip(cx:Number, y:Number, color:uint):void {
			bar.x = int(cx) - 7; bar.y = int(y) - 1; bar.width = 14; bar.height = 6;
			canvas.fillRect(bar, 0xff000000);
			bar.x += 1; bar.y += 1; bar.width -= 2; bar.height -= 2;
			canvas.fillRect(bar, color);
		}

		private function hpBar(x:Number, y:Number, w:int, frac:Number):void {
			if (frac < 0) frac = 0;
			bar.x = int(x) - 1; bar.y = int(y) - 1; bar.width = w + 2; bar.height = 6;
			canvas.fillRect(bar, 0xff101010);
			bar.x = int(x); bar.y = int(y); bar.width = Math.max(1, int(w * frac)); bar.height = 4;
			canvas.fillRect(bar, frac > 0.5 ? 0xff2ec22e : frac > 0.25 ? 0xffe0c020 : 0xffe02020);
		}
	}
}
