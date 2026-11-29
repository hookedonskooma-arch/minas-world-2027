extends RefCounted

const WORDS := {
	"Play":"あそぶ", "Paint a mural":"壁に絵をかく", "Settings":"せってい",
	"Game audio":"ゲームの音", "Camera drift":"タイトル画面のカメラ演出",
	"TOWN NOTEBOOK":"まちのノート", "Town":"まち", "Avatar":"アバター", "Garden":"花だん",
	"Name your town":"まちの名前", "Mina’s Town":"ミナのまち", "OUTFIT":"コーデ", "HOUSE COLOR":"おうちの色",
	"DECORATION":"かざり", "Dress-up studio":"きせかえスタジオ", "View avatar":"アバターを大きく見る",
	"Back to town view":"まちにもどる", "Decorate town":"まちをかざる", "Finish decorating":"かざりつけをおわる",
	"Save town":"まちをセーブ", "Hear town guide":"ガイドを聞く", "Close notebook":"ノートをとじる",
	"Mint starter set":"ミントのセットアップ", "White lace dress":"白いレースワンピ", "Mint raincoat":"ミントのコート",
	"Lavender overalls":"ラベンダーのオーバーオール", "Pink hair":"ピンク", "Lilac hair":"ライラック",
	"Plum hair":"プラム", "Mint hair":"ミント", "Hazel eyes":"ヘーゼル", "Blue eyes":"ブルー",
	"Green eyes":"グリーン", "Violet eyes":"バイオレット", "Rose":"ローズ", "Mint":"ミント",
	"Lavender":"ラベンダー", "Peach":"ピーチ", "Sky":"そら色", "Flowers":"お花", "Tree":"木", "Bench":"ベンチ", "Lamp":"ランプ",
	"Park mural studio":"公園のおえかきスタジオ", "Spray can":"スプレー", "Solid brush":"ブラシ",
	"Heart stamp":"ハートスタンプ", "Star stamp":"星スタンプ", "Drag to paint • Tap to stamp":"指でかく・タップでスタンプ",
	"Drag to paint • Click to stamp":"ドラッグでかく・クリックでスタンプ",
	"Blue":"ブルー", "Plum":"プラム", "Gold":"ゴールド", "Ink":"インク", "Eraser":"けしゴム",
	"Thick brush":"ふとい", "Fine brush":"ほそい", "Wide brush":"とてもふとい",
	"Undo":"もどす", "Redo":"やりなおす", "Clear":"ぜんぶけす", "Save and return":"セーブしてもどる",
	"Interact":"アクション", "Notebook":"ノート", "Build / Place":"かざる・おく", "Remove":"かたづける",
	"Move with the stick":"スティックで移動", "Find the house, school, or park":"おうち・学校・公園を見つけよう",
	"Tap Interact to leave the room":"アクションでもどる", "Tap Interact to paint the park mural":"アクションで壁に絵をかこう",
	"Tap Interact to pick up a seed":"アクションでタネをひろう", "Tap Interact to plant a seed":"アクションでタネをまく",
	"Tap Build / Place to decorate. Tap Interact to finish.":"かざりをおこう。おわるときはアクション。",
	"Tap Interact to visit %s":"アクションで%sへ", "E  Visit %s":"E：%sへ", "Home":"おうち", "School":"学校", "Park":"公園",
	"HOME":"おうち", "SCHOOL":"学校", "PARK":"公園", "PARK ART WALL":"公園のおえかきウォール",
	"ART CLASS":"図工室", "BACK TO TOWN":"まちへもどる", "Welcome! Make the town yours.":"ようこそ！自分だけのまちをつくろう。",
	"Welcome to Mina’s World!":"ミナの世界へようこそ！", "Seed found! Look for a flower bed by the park bench.":"タネを見つけた！公園のベンチのそばに花だんがあるよ。",
	"Your flowers are growing!":"お花がさいたよ！", "The park garden is blooming!":"公園の花だんがいっぱいになったよ！",
	"Find a seed for this flower bed":"花だんにまくタネをさがそう", "Town saved":"セーブしたよ",
	"Mural saved. Take a look at the wall!":"セーブしたよ。ウォールを見てみよう！",
	"Hair":"かみの色", "Eyes":"目の色", "Accessories":"アクセサリー", "Outfit color":"服の色",
	"Signature looks":"おすすめコーデ", "New avatar":"新しいアバター", "Avatar name":"アバターの名前",
	"Original":"オリジナル", "Bubblegum":"バブルガム", "Cobalt":"コバルト", "Grape":"グレープ",
	"No accessory":"アクセサリーなし", "Bow clips":"リボンクリップ", "Crossbody pouch":"ななめがけポーチ", "Bead bracelet":"ビーズブレスレット",
	"Harajuku Pop":"原宿ポップ", "Brooklyn Blue":"ブルックリンブルー", "Tokyo Rain":"東京レイン", "Choose a look":"コーデをえらぶ",
	"Rotate left":"左に回す", "Rotate right":"右に回す", "Saved avatars":"アバターリスト",
}

static func register() -> void:
	var japanese := Translation.new()
	japanese.locale = "ja"
	for key in WORDS:
		japanese.add_message(key, WORDS[key])
	TranslationServer.add_translation(japanese)
