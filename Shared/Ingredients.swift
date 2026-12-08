import Foundation

enum IngredientVerdict: String, CaseIterable { case contains, free, check }

struct Ingredient: Identifiable, Equatable {
    var id: String { name }
    var name: String
    var verdict: IngredientVerdict
    var aliases: [String] = []
}

enum Ingredients {
    static let all: [Ingredient] = {
        func c(_ n: String, _ a: [String] = []) -> Ingredient { .init(name: n, verdict: .contains, aliases: a) }
        func f(_ n: String, _ a: [String] = []) -> Ingredient { .init(name: n, verdict: .free, aliases: a) }
        func k(_ n: String, _ a: [String] = []) -> Ingredient { .init(name: n, verdict: .check, aliases: a) }
        return [
            c("Wheat", ["小麦", "小麦粉", "밀"]), c("Barley", ["大麦", "보리"]), c("Rye", ["ライ麦", "黑麦", "호밀"]),
            c("Spelt", ["スペルト", "斯佩尔特"]), c("Kamut"), c("Einkorn"), c("Emmer"), c("Farro"), c("Triticale"),
            c("Durum", ["デュラム"]), c("Semolina", ["セモリナ", "粗粒小麦粉"]), c("Couscous", ["クスクス"]),
            c("Bulgur", ["ブルグル"]), c("Freekeh"), c("Seitan", ["面筋", "麸", "麩"]), c("Wheat gluten", ["グルテン", "面筋粉"]),
            c("Malt", ["麦芽", "맥아"]), c("Malt extract"), c("Malt vinegar", ["モルトビネガー", "麦芽醋"]),
            c("Barley malt syrup"), c("Brewer's yeast"), c("Beer", ["ビール", "啤酒", "맥주"]), c("Ale"), c("Lager"),
            c("Soy sauce (regular)", ["醤油", "酱油", "간장"]), c("Teriyaki sauce", ["照り焼き"]), c("Hoisin sauce", ["海鲜酱"]),
            c("Oyster sauce (most)", ["蚝油", "オイスターソース"]), c("Panko", ["パン粉", "面包糠"]), c("Breadcrumbs"),
            c("Croutons", ["クルトン"]), c("Udon", ["うどん", "乌冬"]), c("Ramen noodles", ["ラーメン", "拉面"]),
            c("Soba (most, mixed with wheat)", ["そば", "荞麦面"]), c("Somen", ["そうめん"]), c("Gyoza wrapper", ["餃子の皮", "饺子皮"]),
            c("Tempura batter", ["天ぷら粉", "天妇罗"]), c("Fu", ["麩"]), c("Barley tea", ["麦茶", "大麦茶", "보리차"]),
            c("Roux", ["ルウ", "ルー"]), c("Curry roux", ["カレールウ"]), c("Orzo"), c("Graham flour"), c("Matzo"),
            c("Wheat starch (non-certified)", ["小麦でんぷん"]), c("Bran", ["ふすま"]), c("Wheat germ"), c("Gochujang (most)", ["고추장"]),
            c("Doenjang (some)", ["된장"]), c("Miso with barley", ["麦味噌"]),
            f("Rice", ["米", "ご飯", "쌀"]), f("Corn / maize", ["とうもろこし", "玉米"]), f("Potato", ["じゃがいも", "土豆"]),
            f("Quinoa", ["キヌア", "藜麦"]), f("Buckwheat (pure)", ["十割そば", "纯荞麦"]), f("Millet", ["きび", "小米"]),
            f("Sorghum"), f("Amaranth"), f("Teff"), f("Tapioca", ["タピオカ", "木薯"]), f("Cassava"),
            f("Arrowroot"), f("Chickpea flour", ["鹰嘴豆粉"]), f("Almond flour"), f("Coconut flour"), f("Rice noodles", ["ビーフン", "米粉", "쌀국수"]),
            f("Glass noodles (mung bean)", ["春雨", "粉丝", "당면"]), k("Tamari (many in Japan contain wheat — check label)", ["たまり醤油", "たまり"]),
            f("Fish sauce (pure)", ["鱼露", "ナンプラー"]), f("Wine vinegar"), f("Rice vinegar", ["米酢", "米醋"]),
            f("Fresh meat, fish, eggs"), f("Fresh fruit and vegetables"), f("Plain dairy (milk, butter, cheese)"),
            f("Wine"), f("Cider"), f("Distilled spirits"), f("Xanthan gum"), f("Guar gum"), f("Gelatin"),
            f("Agar", ["寒天", "琼脂"]), f("Konjac", ["こんにゃく", "魔芋"]), f("Mochi rice", ["もち米", "糯米"]),
            f("Rice paper", ["ライスペーパー", "越南米纸"]), f("Polenta"), f("Corn tortilla (pure)"),
            k("Oats", ["オーツ麦", "燕麦", "귀리"]), k("Oat milk"), k("Modified starch"), k("Dextrin"), k("Maltodextrin"),
            k("Glucose syrup"), k("Natural flavouring"), k("Seasoning", ["調味料", "调味料"]), k("Spice mix"),
            k("Stock cube / bouillon", ["コンソメ", "鸡精", "고형 육수"]), k("Dashi powder", ["顆粒だし"]),
            k("Mayonnaise"), k("Ketchup"), k("Mustard (prepared)"), k("Worcestershire sauce", ["ウスターソース"]),
            k("Chocolate"), k("Ice cream"), k("Sausage", ["ソーセージ", "香肠"]), k("Ham", ["ハム", "火腿"]),
            k("Imitation crab", ["カニカマ", "蟹棒"]), k("Fish cake", ["かまぼこ", "鱼糕", "어묵"]), k("French fries"),
            k("Corn flakes"), k("Rice crispies"), k("Mochi sweets"), k("Gluten-free labelled bread"),
            k("Buckwheat noodles (soba)", ["蕎麦"]), k("Miso", ["味噌"]), k("Rice cracker", ["せんべい", "仙贝"]),
            k("Instant noodles"), k("Vegetarian meat"), k("Communion wafer (low-gluten)"),
            c("Pita", ["ピタパン"]), c("Naan", ["ナン", "馕"]), c("Bagel", ["ベーグル"]), c("Croissant", ["クロワッサン", "可颂"]),
            c("Pretzel", ["プレッツェル"]), c("Pizza dough"), c("Pancake mix", ["ホットケーキミックス"]), c("Waffle", ["ワッフル"]),
            c("Dumpling skin (wheat)", ["馄饨皮", "만두피"]), c("Steamed bun", ["包子", "馒头", "肉まん"]), c("Okonomiyaki", ["お好み焼き"]),
            c("Takoyaki", ["たこ焼き"]), c("Chikuwa (most)", ["ちくわ"]), c("Tonkatsu sauce", ["とんかつソース"]),
            c("Mentsuyu (most)", ["めんつゆ"]), c("Ponzu (most)", ["ポン酢"]), c("Yakisoba sauce", ["焼きそばソース"]),
            c("Black bean sauce", ["豆豉酱", "춘장"]), c("Sweet bean sauce", ["甜面酱"]), c("Tteokbokki sauce (most)", ["떡볶이 소스"]),
            c("Jjajang", ["짜장"]), c("Barley water"), c("Malted milk", ["麦乳精"]), c("Ovaltine (most)"), c("Licorice candy"),
            c("Wheat-based glucose (non-EU)"), c("Hydrolysed wheat protein"), c("Atta", ["全麦面粉"]), c("Maida"),
            c("Stuffing"), c("Gravy (flour-thickened)"), c("Béchamel"), c("Cream soup (flour-thickened)"), c("Battered fish"),
            f("Rice flour", ["米粉", "上新粉", "쌀가루"]), f("Glutinous rice flour", ["白玉粉", "糯米粉"]), f("Potato starch", ["片栗粉", "马铃薯淀粉"]),
            f("Corn starch", ["コーンスターチ", "玉米淀粉"]), f("Sweet potato starch", ["红薯淀粉"]), f("Kudzu", ["葛粉", "くず粉"]),
            f("Rice cake (pure)", ["餅", "年糕", "떡"]), f("Pho noodles", ["河粉"]), f("Vermicelli (rice)", ["米线"]),
            f("Shirataki", ["しらたき", "白滝"]), f("Tofu (plain)", ["豆腐", "두부"]), f("Edamame", ["枝豆"]), f("Natto (plain)", ["納豆"]),
            f("Coconut milk"), f("Olive oil"), f("Sesame oil (pure)", ["ごま油", "香油"]), f("Salt"), f("Sugar"), f("Honey"),
            f("Maple syrup"), f("Plain yogurt"), f("Lentils"), f("Beans"), f("Chickpeas"), f("Peanut butter (plain)"),
            f("Nuts and seeds (plain)"), f("Plain popcorn"), f("Hummus (plain)"), f("Guacamole (plain)"), f("Salsa (plain)"),
            k("Rice wine / mirin", ["みりん", "料酒"]), k("Sake", ["日本酒"]), k("Shochu (barley)", ["麦焼酎"]), k("Whisky"),
            k("Vinegar (grain)", ["穀物酢"]), k("Caramel colour"), k("Yeast extract", ["酵母エキス"]), k("Bouillon powder"),
            k("Furikake", ["ふりかけ"]), k("Kimchi (some)", ["김치"]), k("Seasoned seaweed", ["味付け海苔", "조미김"]),
            k("Sushi rice vinegar"), k("Unagi sauce", ["うなぎのタレ"]), k("Curry powder"), k("Baking powder"),
        ]
    }()

    static func search(_ query: String) -> [Ingredient] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return all }
        return all.filter { item in
            item.name.lowercased().contains(q) || item.aliases.contains { $0.lowercased().contains(q) }
        }
    }
}
