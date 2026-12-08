import Foundation

enum CardLanguage: String, CaseIterable, Codable, Identifiable {
    case en, ja, zh, ko, es, fr, de, it
    var id: String { rawValue }

    var flag: String {
        switch self {
        case .en: "🇺🇸"
        case .ja: "🇯🇵"
        case .zh: "🇨🇳"
        case .ko: "🇰🇷"
        case .es: "🇪🇸"
        case .fr: "🇫🇷"
        case .de: "🇩🇪"
        case .it: "🇮🇹"
        }
    }

    var nativeName: String {
        switch self {
        case .en: "English"
        case .ja: "日本語"
        case .zh: "中文"
        case .ko: "한국어"
        case .es: "Español"
        case .fr: "Français"
        case .de: "Deutsch"
        case .it: "Italiano"
        }
    }

    var emergencyNumber: String {
        switch self {
        case .en: "911 / 112 / 999"
        case .ja: "119"
        case .zh: "120"
        case .ko: "119"
        case .es, .fr, .de, .it: "112"
        }
    }

    static let freeCount = 2
}

enum CardText {
    typealias Row = [CardLanguage: String]

    static func text(_ id: String, _ lang: CardLanguage) -> String {
        table[id]?[lang] ?? table[id]?[.en] ?? id
    }

    static func has(_ id: String) -> Bool { table[id] != nil }

    static let table: [String: Row] = core
        .merging(checklist) { a, _ in a }
        .merging(emergency) { a, _ in a }
        .merging(library) { a, _ in a }
        .merging(kitchen) { a, _ in a }
        .merging(allergens) { a, _ in a }
        .merging(answers) { a, _ in a }

    static let core: [String: Row] = [
        "card.celiac.title": [
            .en: "I have celiac disease",
            .ja: "私はセリアック病です",
            .zh: "我患有乳糜泻",
            .ko: "저는 셀리악병이 있습니다",
            .es: "Tengo celiaquía",
            .fr: "Je suis cœliaque",
            .de: "Ich habe Zöliakie",
            .it: "Sono celiaco/a",
        ],
        "card.celiac.body": [
            .en: "I cannot eat any gluten: wheat, barley, rye, spelt, malt or regular oats. Even a crumb makes me ill.",
            .ja: "グルテン（小麦・大麦・ライ麦・スペルト小麦・麦芽・通常のオーツ麦）を一切食べられません。パンくず一粒でも体調を崩します。",
            .zh: "我完全不能吃麸质：小麦、大麦、黑麦、斯佩尔特小麦、麦芽和普通燕麦。哪怕一点碎屑也会让我生病。",
            .ko: "저는 글루텐(밀, 보리, 호밀, 스펠트밀, 맥아, 일반 귀리)을 전혀 먹을 수 없습니다. 빵 부스러기 하나만 들어가도 몸이 아픕니다.",
            .es: "No puedo comer nada de gluten: trigo, cebada, centeno, espelta, malta ni avena normal. Incluso una miga me enferma.",
            .fr: "Je ne peux manger aucun gluten : blé, orge, seigle, épeautre, malt ou avoine ordinaire. Même une miette me rend malade.",
            .de: "Ich darf kein Gluten essen: Weizen, Gerste, Roggen, Dinkel, Malz oder normaler Hafer. Schon ein Krümel macht mich krank.",
            .it: "Non posso mangiare glutine: frumento, orzo, segale, farro, spelta, malto o avena normale. Anche una briciola mi fa stare male.",
        ],
        "card.allergy.title": [
            .en: "I have a food allergy",
            .ja: "私には食物アレルギーがあります",
            .zh: "我有食物过敏",
            .ko: "저는 음식 알레르기가 있습니다",
            .es: "Tengo una alergia alimentaria",
            .fr: "J'ai une allergie alimentaire",
            .de: "Ich habe eine Lebensmittelallergie",
            .it: "Ho un'allergia alimentare",
        ],
        "card.avoid": [
            .en: "Please make sure my meal contains none of the following:",
            .ja: "私の料理に次のものが入っていないか確認してください：",
            .zh: "请确认我的饭菜里不含以下任何一种：",
            .ko: "제 음식에 다음 재료가 전혀 들어가지 않도록 확인해 주세요:",
            .es: "Por favor, asegúrese de que mi comida no contenga nada de lo siguiente:",
            .fr: "Merci de vérifier que mon plat ne contient aucun des éléments suivants :",
            .de: "Bitte achten Sie darauf, dass mein Essen nichts davon enthält:",
            .it: "Per favore, verifichi che il mio piatto non contenga nessuno di questi:",
        ],
        "card.trace.strict": [
            .en: "Even traces and shared pans, fryers or boards are a problem for me.",
            .ja: "ごく微量や、共用の鍋・フライヤー・まな板でもだめです。",
            .zh: "哪怕微量，或用过的共用锅、炸锅、砧板，对我也不行。",
            .ko: "아주 소량이나 같이 쓰는 냄비, 튀김기, 도마도 문제가 됩니다.",
            .es: "Incluso trazas, sartenes, freidoras o tablas compartidas son un problema para mí.",
            .fr: "Même des traces, des poêles, friteuses ou planches partagées posent problème.",
            .de: "Schon Spuren und gemeinsam benutzte Pfannen, Fritteusen oder Bretter sind ein Problem.",
            .it: "Anche tracce e padelle, friggitrici o taglieri condivisi sono un problema.",
        ],
        "card.trace.small": [
            .en: "Small traces are OK, but please do not add these ingredients.",
            .ja: "微量なら大丈夫ですが、これらの材料は入れないでください。",
            .zh: "微量没关系，但请不要加这些食材。",
            .ko: "소량은 괜찮지만 이 재료들은 넣지 말아 주세요.",
            .es: "Pequeñas trazas no importan, pero por favor no añada estos ingredientes.",
            .fr: "De petites traces vont, mais merci de ne pas ajouter ces ingrédients.",
            .de: "Kleine Spuren sind in Ordnung, aber bitte diese Zutaten nicht verwenden.",
            .it: "Piccole tracce vanno bene, ma per favore non aggiunga questi ingredienti.",
        ],
        "card.ask": [
            .en: "Could you please check with the chef? Thank you very much!",
            .ja: "シェフに確認していただけますか？よろしくお願いします！",
            .zh: "能麻烦您跟厨师确认一下吗？非常感谢！",
            .ko: "셰프님께 확인해 주실 수 있을까요? 정말 감사합니다!",
            .es: "¿Podría consultarlo con el cocinero? ¡Muchas gracias!",
            .fr: "Pourriez-vous vérifier avec le chef ? Merci beaucoup !",
            .de: "Könnten Sie bitte beim Koch nachfragen? Vielen Dank!",
            .it: "Potrebbe chiedere allo chef? Grazie mille!",
        ],
        "card.checklist.title": [
            .en: "Please tap one answer for each question",
            .ja: "各質問に答えをタップしてください",
            .zh: "请为每个问题点一个答案",
            .ko: "각 질문마다 답을 하나씩 눌러 주세요",
            .es: "Por favor, toque una respuesta en cada pregunta",
            .fr: "Merci de toucher une réponse pour chaque question",
            .de: "Bitte tippen Sie bei jeder Frage eine Antwort an",
            .it: "Per favore, tocchi una risposta per ogni domanda",
        ],
        "card.custom.original": [
            .en: "(original)",
            .ja: "（原文）",
            .zh: "（原文）",
            .ko: "(원문)",
            .es: "(original)",
            .fr: "(original)",
            .de: "(Original)",
            .it: "(originale)",
        ],
        "card.kitchen.title": [
            .en: "Our kitchen rules",
            .ja: "わが家のキッチンルール",
            .zh: "我们家的厨房小规矩",
            .ko: "우리 집 부엌 규칙",
            .es: "Normas de nuestra cocina",
            .fr: "Les règles de notre cuisine",
            .de: "Unsere Küchenregeln",
            .it: "Le regole della nostra cucina",
        ],
    ]

    static let checklistIDs = ["q.fryer", "q.pan", "q.flour", "q.sauce", "q.gloves", "q.garnish"]

    static let checklist: [String: Row] = [
        "q.fryer": [
            .en: "Can it be fried in oil never used for breaded or battered food?",
            .ja: "衣やパン粉の揚げ物に使っていない油で揚げられますか？",
            .zh: "能用没炸过裹粉/面包糠食物的油来炸吗？",
            .ko: "빵가루나 튀김옷 음식에 쓰지 않은 기름으로 튀길 수 있나요?",
            .es: "¿Se puede freír en aceite que nunca se usó para rebozados o empanados?",
            .fr: "Peut-on le frire dans une huile jamais utilisée pour des produits panés ou en pâte ?",
            .de: "Kann es in Öl frittiert werden, das nie für Paniertes oder Ausgebackenes benutzt wurde?",
            .it: "Si può friggere in olio mai usato per impanati o pastelle?",
        ],
        "q.pan": [
            .en: "Can it be cooked on a clean pan or grill not shared with bread?",
            .ja: "パンと共用していない、きれいな鍋やグリルで調理できますか？",
            .zh: "能用没和面包共用的干净锅或烤架来做吗？",
            .ko: "빵과 같이 쓰지 않은 깨끗한 팬이나 그릴로 조리할 수 있나요?",
            .es: "¿Se puede cocinar en una sartén o plancha limpia que no se comparta con pan?",
            .fr: "Peut-on le cuire dans une poêle ou sur un grill propre, non partagé avec du pain ?",
            .de: "Kann es in einer sauberen Pfanne oder auf einem Grill zubereitet werden, die nicht auch für Brot benutzt werden?",
            .it: "Si può cuocere in una padella o griglia pulita, non condivisa con il pane?",
        ],
        "q.flour": [
            .en: "Is it prepared away from flour, dough and breadcrumbs?",
            .ja: "小麦粉・生地・パン粉から離れた場所で調理しますか？",
            .zh: "是在远离面粉、面团和面包糠的地方做的吗？",
            .ko: "밀가루, 반죽, 빵가루와 떨어진 곳에서 준비하나요?",
            .es: "¿Se prepara lejos de harina, masa y pan rallado?",
            .fr: "Est-il préparé loin de la farine, de la pâte et de la chapelure ?",
            .de: "Wird es getrennt von Mehl, Teig und Paniermehl zubereitet?",
            .it: "Viene preparato lontano da farina, impasti e pangrattato?",
        ],
        "q.sauce": [
            .en: "Are sauces, stock, miso and marinades free of wheat, barley, malt and regular soy sauce?",
            .ja: "ソース・だし・味噌・漬けダレに小麦・大麦・麦芽・普通の醤油は入っていませんか？",
            .zh: "酱汁、高汤、味噌和腌料里没有小麦、大麦、麦芽和普通酱油吗？",
            .ko: "소스, 육수, 된장·미소, 양념에 밀, 보리, 맥아, 일반 간장이 들어가지 않나요?",
            .es: "¿Las salsas, caldos, miso y marinados están libres de trigo, cebada, malta y salsa de soja normal?",
            .fr: "Les sauces, bouillons, miso et marinades sont-ils sans blé, orge, malt ni sauce soja ordinaire ?",
            .de: "Sind Soßen, Brühe, Miso und Marinaden frei von Weizen, Gerste, Malz und normaler Sojasoße?",
            .it: "Salse, brodi, miso e marinature sono senza frumento, orzo, malto e salsa di soia normale?",
        ],
        "q.gloves": [
            .en: "Can the cook use clean gloves, utensils and a clean board?",
            .ja: "調理の方は清潔な手袋・器具・まな板を使えますか？",
            .zh: "厨师能换干净的手套、用具和砧板吗？",
            .ko: "조리하시는 분이 깨끗한 장갑, 도구, 도마를 쓸 수 있나요?",
            .es: "¿El cocinero puede usar guantes, utensilios y una tabla limpios?",
            .fr: "Le cuisinier peut-il utiliser des gants, ustensiles et une planche propres ?",
            .de: "Kann der Koch saubere Handschuhe, Utensilien und ein sauberes Brett benutzen?",
            .it: "Il cuoco può usare guanti, utensili e un tagliere puliti?",
        ],
        "q.garnish": [
            .en: "Are toppings, garnishes and dessert free of croutons, crumbs, cookies and cake?",
            .ja: "トッピング・付け合わせ・デザートにクルトン・パン粉・クッキー・ケーキは入っていませんか？",
            .zh: "配料、装饰和甜点里没有面包丁、碎屑、饼干和蛋糕吗？",
            .ko: "토핑, 가니시, 디저트에 크루통, 빵가루, 쿠키, 케이크가 없나요?",
            .es: "¿Los toppings, guarniciones y postres están libres de picatostes, migas, galletas y bizcocho?",
            .fr: "Les garnitures et le dessert sont-ils sans croûtons, miettes, biscuits ni gâteau ?",
            .de: "Sind Toppings, Beilagen und Dessert frei von Croutons, Bröseln, Keksen und Kuchen?",
            .it: "Guarnizioni, contorni e dolce sono senza crostini, briciole, biscotti e torta?",
        ],
    ]

    static let answers: [String: Row] = [
        "a.yes": [.en: "Yes", .ja: "はい", .zh: "是", .ko: "예", .es: "Sí", .fr: "Oui", .de: "Ja", .it: "Sì"],
        "a.no": [.en: "No", .ja: "いいえ", .zh: "否", .ko: "아니요", .es: "No", .fr: "Non", .de: "Nein", .it: "No"],
        "a.unsure": [.en: "Not sure", .ja: "わからない", .zh: "不确定", .ko: "모르겠음", .es: "No sé", .fr: "Je ne sais pas", .de: "Weiß nicht", .it: "Non so"],
    ]

    static let emergency: [String: Row] = [
        "e.title": [
            .en: "I am having a severe allergic reaction",
            .ja: "重いアレルギー反応が起きています",
            .zh: "我正在发生严重过敏反应",
            .ko: "심한 알레르기 반응이 일어나고 있습니다",
            .es: "Estoy teniendo una reacción alérgica grave",
            .fr: "Je fais une réaction allergique grave",
            .de: "Ich habe eine schwere allergische Reaktion",
            .it: "Sto avendo una grave reazione allergica",
        ],
        "e.call": [
            .en: "Please call an ambulance now",
            .ja: "すぐに救急車を呼んでください",
            .zh: "请马上叫救护车",
            .ko: "지금 구급차를 불러 주세요",
            .es: "Por favor, llame a una ambulancia ahora",
            .fr: "Appelez une ambulance tout de suite, s'il vous plaît",
            .de: "Bitte rufen Sie sofort einen Krankenwagen",
            .it: "Per favore, chiami subito un'ambulanza",
        ],
        "e.pen": [
            .en: "My epinephrine pen is here:",
            .ja: "エピペン（アドレナリン自己注射）の場所：",
            .zh: "我的肾上腺素笔在这里：",
            .ko: "제 에피네프린 펜은 여기 있습니다:",
            .es: "Mi autoinyector de adrenalina está aquí:",
            .fr: "Mon stylo d'adrénaline est ici :",
            .de: "Mein Adrenalin-Pen ist hier:",
            .it: "La mia penna di adrenalina è qui:",
        ],
        "e.number": [
            .en: "Emergency number",
            .ja: "緊急番号",
            .zh: "急救电话",
            .ko: "응급 번호",
            .es: "Número de emergencia",
            .fr: "Numéro d'urgence",
            .de: "Notrufnummer",
            .it: "Numero di emergenza",
        ],
    ]

    static let libraryIDs = ["x.soy", "x.fryer", "x.pasta", "x.board", "x.gloves", "x.sauce", "x.beer",
                             "x.malt", "x.croutons", "x.toaster", "x.notsure", "x.kid", "x.severe", "x.thanks"]

    static let library: [String: Row] = [
        "x.soy": [
            .en: "Regular soy sauce contains wheat. Only soy sauce labelled wheat-free / gluten-free, or no soy sauce, please. Miso can also contain barley or wheat.",
            .ja: "普通の醤油には小麦が入っています。「小麦不使用」と表示された醤油か、醤油なしでお願いします（たまり醤油にも小麦入りがあります）。麦味噌など、味噌にも大麦や小麦が入っていることがあります。",
            .zh: "普通酱油含小麦。请只用标明「不含小麦/无麸质」的酱油，或者不放酱油。味噌（如麦味噌）也可能含大麦或小麦。",
            .ko: "일반 간장에는 밀이 들어 있습니다. '밀 무첨가/글루텐 프리' 표시가 있는 간장만 쓰거나 간장을 빼 주세요. 된장·미소에도 보리나 밀이 들어 있을 수 있습니다.",
            .es: "La salsa de soja normal lleva trigo. Solo salsa de soja etiquetada sin trigo / sin gluten, o sin soja, por favor. El miso también puede llevar cebada o trigo.",
            .fr: "La sauce soja ordinaire contient du blé. Uniquement une sauce soja étiquetée sans blé / sans gluten, ou pas de sauce soja, merci. Le miso peut aussi contenir de l'orge ou du blé.",
            .de: "Normale Sojasoße enthält Weizen. Bitte nur Sojasoße mit der Kennzeichnung weizenfrei / glutenfrei oder keine Sojasoße. Auch Miso kann Gerste oder Weizen enthalten.",
            .it: "La salsa di soia normale contiene frumento. Solo salsa di soia etichettata senza frumento / senza glutine, o niente soia, per favore. Anche il miso può contenere orzo o frumento.",
        ],
        "x.fryer": [
            .en: "Please do not use oil that was used for breaded or battered food.",
            .ja: "衣やパン粉の揚げ物に使った油は使わないでください。",
            .zh: "请不要用炸过裹粉或面包糠食物的油。",
            .ko: "빵가루나 튀김옷 음식을 튀긴 기름은 쓰지 말아 주세요.",
            .es: "Por favor, no use aceite donde se hayan frito rebozados o empanados.",
            .fr: "Merci de ne pas utiliser l'huile des produits panés ou en pâte.",
            .de: "Bitte kein Öl verwenden, in dem Paniertes oder Ausgebackenes frittiert wurde.",
            .it: "Per favore, non usi olio in cui sono stati fritti impanati o pastelle.",
        ],
        "x.pasta": [
            .en: "Please do not cook my food in water used for pasta or noodles.",
            .ja: "パスタや麺をゆでたお湯で調理しないでください。",
            .zh: "请不要用煮过面条或意面的水来煮我的菜。",
            .ko: "파스타나 면을 삶은 물로 조리하지 말아 주세요.",
            .es: "Por favor, no cocine mi comida en agua usada para pasta o fideos.",
            .fr: "Merci de ne pas cuire mon plat dans l'eau des pâtes ou nouilles.",
            .de: "Bitte mein Essen nicht in Nudelwasser kochen.",
            .it: "Per favore, non cuocia il mio cibo nell'acqua della pasta.",
        ],
        "x.board": [
            .en: "Please use a clean cutting board and knife.",
            .ja: "清潔なまな板と包丁を使ってください。",
            .zh: "请用干净的砧板和刀。",
            .ko: "깨끗한 도마와 칼을 사용해 주세요.",
            .es: "Por favor, use una tabla y un cuchillo limpios.",
            .fr: "Merci d'utiliser une planche et un couteau propres.",
            .de: "Bitte ein sauberes Schneidebrett und Messer benutzen.",
            .it: "Per favore, usi un tagliere e un coltello puliti.",
        ],
        "x.gloves": [
            .en: "Please wash hands or change gloves before preparing my meal.",
            .ja: "私の料理を作る前に手を洗うか、手袋を替えてください。",
            .zh: "做我的菜之前请洗手或换手套。",
            .ko: "제 음식을 만들기 전에 손을 씻거나 장갑을 바꿔 주세요.",
            .es: "Por favor, lávese las manos o cambie de guantes antes de preparar mi plato.",
            .fr: "Merci de vous laver les mains ou de changer de gants avant de préparer mon plat.",
            .de: "Bitte vor der Zubereitung Hände waschen oder Handschuhe wechseln.",
            .it: "Per favore, si lavi le mani o cambi i guanti prima di preparare il mio piatto.",
        ],
        "x.sauce": [
            .en: "Please serve sauces and dressings on the side.",
            .ja: "ソースやドレッシングは別添えでお願いします。",
            .zh: "酱汁和沙拉酱请另外装。",
            .ko: "소스와 드레싱은 따로 주세요.",
            .es: "Por favor, sirva las salsas y aliños aparte.",
            .fr: "Merci de servir les sauces et vinaigrettes à part.",
            .de: "Bitte Soßen und Dressings separat servieren.",
            .it: "Per favore, serva salse e condimenti a parte.",
        ],
        "x.beer": [
            .en: "Beer contains gluten. Please do not cook with it.",
            .ja: "ビールにはグルテンが含まれます。料理に使わないでください。",
            .zh: "啤酒含麸质，请不要用它做菜。",
            .ko: "맥주에는 글루텐이 있습니다. 요리에 쓰지 말아 주세요.",
            .es: "La cerveza tiene gluten. Por favor, no cocine con ella.",
            .fr: "La bière contient du gluten. Merci de ne pas cuisiner avec.",
            .de: "Bier enthält Gluten. Bitte nicht damit kochen.",
            .it: "La birra contiene glutine. Per favore, non la usi per cucinare.",
        ],
        "x.malt": [
            .en: "Malt, malt vinegar and barley tea contain gluten.",
            .ja: "麦芽・モルトビネガー・麦茶にはグルテンが含まれます。",
            .zh: "麦芽、麦芽醋和大麦茶都含麸质。",
            .ko: "맥아, 맥아 식초, 보리차에는 글루텐이 있습니다.",
            .es: "La malta, el vinagre de malta y el té de cebada tienen gluten.",
            .fr: "Le malt, le vinaigre de malt et le thé d'orge contiennent du gluten.",
            .de: "Malz, Malzessig und Gerstentee enthalten Gluten.",
            .it: "Malto, aceto di malto e tè d'orzo contengono glutine.",
        ],
        "x.croutons": [
            .en: "No bread, croutons or breadcrumbs on the plate, please.",
            .ja: "お皿にパン・クルトン・パン粉をのせないでください。",
            .zh: "盘子里请不要放面包、面包丁或面包糠。",
            .ko: "접시에 빵, 크루통, 빵가루를 올리지 말아 주세요.",
            .es: "Sin pan, picatostes ni pan rallado en el plato, por favor.",
            .fr: "Pas de pain, croûtons ni chapelure dans l'assiette, merci.",
            .de: "Bitte kein Brot, keine Croutons und kein Paniermehl auf den Teller.",
            .it: "Niente pane, crostini o pangrattato nel piatto, per favore.",
        ],
        "x.toaster": [
            .en: "Please toast my gluten-free bread separately, not in the shared toaster.",
            .ja: "グルテンフリーのパンは共用トースターを使わず、別に焼いてください。",
            .zh: "我的无麸质面包请单独烤，不要用共用的烤面包机。",
            .ko: "글루텐 프리 빵은 같이 쓰는 토스터 말고 따로 구워 주세요.",
            .es: "Por favor, tueste mi pan sin gluten aparte, no en la tostadora compartida.",
            .fr: "Merci de griller mon pain sans gluten à part, pas dans le grille-pain commun.",
            .de: "Bitte mein glutenfreies Brot separat toasten, nicht im gemeinsamen Toaster.",
            .it: "Per favore, tosti il mio pane senza glutine a parte, non nel tostapane comune.",
        ],
        "x.notsure": [
            .en: "If you are not sure, please just tell me. I am happy to order something else.",
            .ja: "わからない場合は遠慮なく教えてください。別の料理を注文します。",
            .zh: "如果不确定，直接告诉我就好，我可以点别的。",
            .ko: "잘 모르시면 그냥 말씀해 주세요. 다른 걸 주문할게요.",
            .es: "Si no está seguro, dígamelo. Pediré otra cosa sin problema.",
            .fr: "Si vous n'êtes pas sûr, dites-le-moi simplement. Je commanderai autre chose.",
            .de: "Wenn Sie unsicher sind, sagen Sie es mir einfach. Ich bestelle gern etwas anderes.",
            .it: "Se non è sicuro, me lo dica pure. Ordinerò qualcos'altro.",
        ],
        "x.kid": [
            .en: "This meal is for my child. Please be extra careful.",
            .ja: "これは子どもの食事です。特に気をつけてください。",
            .zh: "这份是给我孩子吃的，请格外小心。",
            .ko: "이 음식은 제 아이가 먹습니다. 특히 조심해 주세요.",
            .es: "Esta comida es para mi hijo/a. Por favor, tenga mucho cuidado.",
            .fr: "Ce repas est pour mon enfant. Merci d'être particulièrement prudent.",
            .de: "Dieses Essen ist für mein Kind. Bitte besonders vorsichtig sein.",
            .it: "Questo pasto è per mio figlio/a. Per favore, faccia molta attenzione.",
        ],
        "x.severe": [
            .en: "My reaction can be severe.",
            .ja: "私の症状は重くなることがあります。",
            .zh: "我的反应可能会很严重。",
            .ko: "제 반응은 심각할 수 있습니다.",
            .es: "Mi reacción puede ser grave.",
            .fr: "Ma réaction peut être grave.",
            .de: "Meine Reaktion kann schwer sein.",
            .it: "La mia reazione può essere grave.",
        ],
        "x.thanks": [
            .en: "Thank you so much for your care!",
            .ja: "ご配慮ありがとうございます！",
            .zh: "非常感谢您的用心！",
            .ko: "신경 써 주셔서 정말 감사합니다!",
            .es: "¡Muchas gracias por su atención!",
            .fr: "Merci beaucoup pour votre attention !",
            .de: "Vielen Dank für Ihre Sorgfalt!",
            .it: "Grazie mille per l'attenzione!",
        ],
    ]

    static let kitchenIDs = ["k.board", "k.toaster", "k.spread", "k.wipe", "k.ask"]

    static let kitchen: [String: Row] = [
        "k.board": [
            .en: "Gluten-free food uses its own board, knife and colander.",
            .ja: "グルテンフリーの食べ物は専用のまな板・包丁・ザルを使う。",
            .zh: "无麸质食物用专用的砧板、刀和沥水篮。",
            .ko: "글루텐 프리 음식은 전용 도마, 칼, 채반을 쓴다.",
            .es: "La comida sin gluten usa su propia tabla, cuchillo y colador.",
            .fr: "Les aliments sans gluten ont leur planche, leur couteau et leur passoire.",
            .de: "Glutenfreies Essen hat eigenes Brett, Messer und Sieb.",
            .it: "Il cibo senza glutine ha tagliere, coltello e scolapasta dedicati.",
        ],
        "k.toaster": [
            .en: "Use the gluten-free toaster only for gluten-free bread.",
            .ja: "グルテンフリー用トースターにはグルテンフリーのパンだけ。",
            .zh: "无麸质烤面包机只烤无麸质面包。",
            .ko: "글루텐 프리 토스터에는 글루텐 프리 빵만.",
            .es: "La tostadora sin gluten, solo para pan sin gluten.",
            .fr: "Le grille-pain sans gluten, uniquement pour le pain sans gluten.",
            .de: "Der glutenfreie Toaster nur für glutenfreies Brot.",
            .it: "Il tostapane senza glutine solo per pane senza glutine.",
        ],
        "k.spread": [
            .en: "No double-dipping: use a clean knife for butter and jam.",
            .ja: "バターやジャムは二度づけ禁止。清潔なナイフで。",
            .zh: "黄油和果酱不要二次蘸，用干净的刀。",
            .ko: "버터와 잼은 두 번 찍지 말고 깨끗한 칼로.",
            .es: "Nada de mojar dos veces: cuchillo limpio para mantequilla y mermelada.",
            .fr: "Pas de double trempage : couteau propre pour le beurre et la confiture.",
            .de: "Nicht doppelt eintauchen: sauberes Messer für Butter und Marmelade.",
            .it: "Niente doppio intingere: coltello pulito per burro e marmellata.",
        ],
        "k.wipe": [
            .en: "Wipe the counter before cooking gluten-free food.",
            .ja: "グルテンフリーを作る前に調理台をふく。",
            .zh: "做无麸质食物前先擦台面。",
            .ko: "글루텐 프리 음식을 만들기 전에 조리대를 닦는다.",
            .es: "Limpia la encimera antes de cocinar sin gluten.",
            .fr: "Essuyez le plan de travail avant de cuisiner sans gluten.",
            .de: "Vor dem glutenfreien Kochen die Arbeitsfläche abwischen.",
            .it: "Pulisci il piano prima di cucinare senza glutine.",
        ],
        "k.ask": [
            .en: "Not sure? Ask before sharing food.",
            .ja: "迷ったら、分ける前に聞いてね。",
            .zh: "不确定？分享食物前先问一下。",
            .ko: "잘 모르겠으면 음식을 나누기 전에 물어보기.",
            .es: "¿Dudas? Pregunta antes de compartir comida.",
            .fr: "Un doute ? Demandez avant de partager.",
            .de: "Unsicher? Vor dem Teilen fragen.",
            .it: "Dubbi? Chiedi prima di condividere il cibo.",
        ],
    ]

    static let allergens: [String: Row] = [
        "al.gluten": [.en: "Gluten (wheat, barley, rye, oats)", .ja: "グルテン（小麦・大麦・ライ麦・オーツ麦）", .zh: "麸质（小麦、大麦、黑麦、燕麦）", .ko: "글루텐(밀, 보리, 호밀, 귀리)", .es: "Gluten (trigo, cebada, centeno, avena)", .fr: "Gluten (blé, orge, seigle, avoine)", .de: "Gluten (Weizen, Gerste, Roggen, Hafer)", .it: "Glutine (frumento, orzo, segale, avena)"],
        "al.crustaceans": [.en: "Shellfish (shrimp, crab, lobster)", .ja: "甲殻類（えび・かに）", .zh: "甲壳类（虾、蟹、龙虾）", .ko: "갑각류(새우, 게, 랍스터)", .es: "Crustáceos (gamba, cangrejo, langosta)", .fr: "Crustacés (crevette, crabe, homard)", .de: "Krebstiere (Garnele, Krabbe, Hummer)", .it: "Crostacei (gamberi, granchio, aragosta)"],
        "al.eggs": [.en: "Eggs", .ja: "卵", .zh: "鸡蛋", .ko: "달걀", .es: "Huevo", .fr: "Œufs", .de: "Eier", .it: "Uova"],
        "al.fish": [.en: "Fish", .ja: "魚", .zh: "鱼", .ko: "생선", .es: "Pescado", .fr: "Poisson", .de: "Fisch", .it: "Pesce"],
        "al.peanuts": [.en: "Peanuts", .ja: "落花生（ピーナッツ）", .zh: "花生", .ko: "땅콩", .es: "Cacahuete", .fr: "Arachides", .de: "Erdnüsse", .it: "Arachidi"],
        "al.soy": [.en: "Soy", .ja: "大豆", .zh: "大豆", .ko: "대두", .es: "Soja", .fr: "Soja", .de: "Soja", .it: "Soia"],
        "al.milk": [.en: "Milk / dairy", .ja: "乳・乳製品", .zh: "牛奶/乳制品", .ko: "우유/유제품", .es: "Leche / lácteos", .fr: "Lait / produits laitiers", .de: "Milch / Milchprodukte", .it: "Latte / latticini"],
        "al.nuts": [.en: "Tree nuts (almond, walnut, cashew…)", .ja: "木の実（アーモンド・くるみ・カシューナッツ等）", .zh: "坚果（杏仁、核桃、腰果等）", .ko: "견과류(아몬드, 호두, 캐슈넛 등)", .es: "Frutos de cáscara (almendra, nuez, anacardo…)", .fr: "Fruits à coque (amande, noix, cajou…)", .de: "Schalenfrüchte (Mandel, Walnuss, Cashew…)", .it: "Frutta a guscio (mandorla, noce, anacardo…)"],
        "al.celery": [.en: "Celery", .ja: "セロリ", .zh: "芹菜", .ko: "셀러리", .es: "Apio", .fr: "Céleri", .de: "Sellerie", .it: "Sedano"],
        "al.mustard": [.en: "Mustard", .ja: "マスタード", .zh: "芥末/芥菜籽", .ko: "겨자", .es: "Mostaza", .fr: "Moutarde", .de: "Senf", .it: "Senape"],
        "al.sesame": [.en: "Sesame", .ja: "ごま", .zh: "芝麻", .ko: "참깨", .es: "Sésamo", .fr: "Sésame", .de: "Sesam", .it: "Sesamo"],
        "al.sulphites": [.en: "Sulphites", .ja: "亜硫酸塩", .zh: "亚硫酸盐", .ko: "아황산염", .es: "Sulfitos", .fr: "Sulfites", .de: "Sulfite", .it: "Solfiti"],
        "al.lupin": [.en: "Lupin", .ja: "ルピナス", .zh: "羽扇豆", .ko: "루피너스", .es: "Altramuz", .fr: "Lupin", .de: "Lupine", .it: "Lupini"],
        "al.molluscs": [.en: "Molluscs (squid, clams, oysters)", .ja: "軟体動物（いか・貝類）", .zh: "软体动物（鱿鱼、蛤蜊、牡蛎）", .ko: "연체동물(오징어, 조개, 굴)", .es: "Moluscos (calamar, almejas, ostras)", .fr: "Mollusques (calmar, palourdes, huîtres)", .de: "Weichtiere (Tintenfisch, Muscheln, Austern)", .it: "Molluschi (calamari, vongole, ostriche)"],
    ]
}

enum Allergen: String, CaseIterable, Codable, Identifiable {
    case gluten, crustaceans, eggs, fish, peanuts, soy, milk, nuts, celery, mustard, sesame, sulphites, lupin, molluscs
    var id: String { rawValue }
    var key: String { "al." + rawValue }
    func name(_ lang: CardLanguage) -> String { CardText.text(key, lang) }
}
