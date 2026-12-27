import Foundation

struct GlossaryEntry: Equatable, Identifiable {
    var id: String
    var title: String
    var plain: String
    var effect: String
    var steps: [String]
    var advisorPrompt: String
    var masterTip: String?
}

enum GlossaryCatalog {
    static let requiredIDs = [
        "rinfresco", "lmDoCiasta", "rezerwa", "matkaZLodowki", "kapielWodna",
        "pastaMadre", "licoli", "hydracjaPastaMadre", "hybryda", "proporcjaLM",
        "hydracja", "silaW", "pl", "bialko", "ddt", "temperatury",
        "autoliza", "poolish", "biga", "bassinage", "skladanie", "kulkowanie",
        "puntata", "appretto", "temperowanie", "kuwety", "piec"
    ]

    static func entry(_ id: String) -> GlossaryEntry? {
        all.first { $0.id == id }
    }

    static func id(forTitle title: String) -> String? {
        let key = title.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pl_PL"))
        let map: [(String, String)] = [
            ("rinfresco", "rinfresco"),
            ("lm do ciasta", "lmDoCiasta"),
            ("rezerwa", "rezerwa"),
            ("matka", "matkaZLodowki"),
            ("kapiel", "kapielWodna"),
            ("pasta madre", "pastaMadre"),
            ("licoli", "licoli"),
            ("hydracja pasta", "hydracjaPastaMadre"),
            ("hybryd", "hybryda"),
            ("proporcja", "proporcjaLM"),
            ("hydracja", "hydracja"),
            ("sila maki", "silaW"),
            ("docelowe w", "silaW"),
            ("bialko", "bialko"),
            ("p/l", "pl"),
            ("ddt", "ddt"),
            ("ciasto", "ddt"),
            ("kuchnia", "temperatury"),
            ("lodowka", "temperatury"),
            ("autoliz", "autoliza"),
            ("poolish", "poolish"),
            ("biga", "biga"),
            ("bassinage", "bassinage"),
            ("skladan", "skladanie"),
            ("kulk", "kulkowanie"),
            ("puntata", "puntata"),
            ("appretto", "appretto"),
            ("temper", "temperowanie"),
            ("kuwet", "kuwety"),
            ("piec", "piec"),
            ("temperatura gory", "piec"),
            ("temperatura dolu", "piec"),
            ("fermentacja", "puntata")
        ]
        return map.first { key.contains($0.0) }?.1
    }

    static let all: [GlossaryEntry] = [
        make("rinfresco", "Rinfresco",
             "Rinfresco to odświeżenie zakwasu. Mieszasz starą matkę z nową mąką i wodą, żeby zaczyn znów był silny i gotowy do ciasta.",
             "Za krótkie odświeżenie daje słaby wzrost. Za długie albo za ciepłe robi ostry, octowy zapach.",
             ["Jeśli matka była w lodówce, zrób najpierw kąpiel wodną.", "Odważ matkę, mąkę i wodę według proporcji.", "Wymieszaj, przykryj i trzymaj w 26–28°C przez 3,5–4,5 h.", "Odważ porcję do ciasta, a resztę schowaj jako rezerwę."],
             tip: "Matka jest gotowa, gdy urośnie 2,5–3×, zrobi kopułę i zapachnie słodkawo, nie octem."),
        make("lmDoCiasta", "LM do ciasta",
             "To ilość dojrzałego Lievito Madre, którą wrzucasz do dzieży. Reszta po odświeżeniu wraca do lodówki.",
             "Więcej zaczynu przyspiesza fermentację i mocniej zakwasza ciasto. Mniej zaczynu daje łagodniejszy smak i wolniejszy wzrost.",
             ["Policz, ile zaczynu potrzebuje receptura.", "Odśwież tyle plus rezerwę.", "Do dzieży odważ tylko porcję do ciasta."]),
        make("rezerwa", "Rezerwa",
             "Rezerwa to kawałek odświeżonego zaczynu, którego nie dajesz do pizzy. Wracasz z nim do lodówki, żeby mieć matkę na następny raz.",
             "Bez rezerwy zużyjesz cały zaczyn i nie będziesz mieć czym karmić matki jutro.",
             ["Po rinfresco odważ porcję do ciasta.", "Zostaw około 100 g, chyba że ustawisz inną rezerwę.", "Schowaj rezerwę do lodówki w czystym pojemniku."]),
        make("matkaZLodowki", "Matka z lodówki",
             "Matka to kawałek Lievito Madre, który trzymasz jako stały zaczyn. Z lodówki jest zimna i śpi, więc przed karmieniem trzeba ją obudzić.",
             "Zimna matka startuje wolniej. Jeśli wrzucisz ją prosto do mąki, rinfresco potrwa dłużej.",
             ["Wyjmij matkę z lodówki.", "Zrób kąpiel wodną 10–15 minut.", "Dopiero potem odważ ją do rinfresco."]),
        make("kapielWodna", "Kąpiel wodna / bagno",
             "Kąpiel wodna, czyli bagno, budzi Lievito Madre po chłodni. Zanurzasz zaczyn w letniej wodzie, żeby zszedł z niego nadmiar kwasu i matka szybciej ruszyła.",
             "Bez kąpieli zimna i kwaśna matka wolniej rośnie i może osłabić ciasto.",
             ["Przygotuj miskę z wodą około 38°C.", "Dodaj łyżeczkę cukru i zamieszaj.", "Zanurz matkę na 10–15 minut.", "Odciśnij, osusz ściereczką i dopiero wtedy zrób rinfresco."],
             tip: "Woda ma być letnia jak kąpiel, nie gorąca. Powyżej 40°C osłabisz zaczyn."),
        make("pastaMadre", "Pasta Madre stały",
             "Pasta Madre to stały Lievito Madre. Jest zwarty jak miękkie ciasto i ma zwykle 45–50% wody względem mąki.",
             "Daje bardziej mleczny smak i mocniejszą strukturę. Trzeba go rwać i rozpuszczać w wodzie albo wkruszać do mąki.",
             ["Odśwież w proporcji około 1:1:0,50.", "Po wyrośnięciu porwij na kawałki.", "Rozpuść w części wody albo wkrusz do mąki na 1. biegu."]),
        make("licoli", "LiCoLi płynny",
             "LiCoLi to płynny Lievito Madre. Ma około 100% wody, więc jest gęsty jak gęsta śmietana albo ciasto naleśnikowe.",
             "Łatwiej go wmieszać, ale szybciej się zakwasza. Trzymaj go w chłodzie i pilnuj zapachu.",
             ["Odśwież w proporcji 1:1:1.", "Wymieszaj na gładką masę.", "Po wyrośnięciu wlej do autolizy."]),
        make("hydracjaPastaMadre", "Hydracja Pasta Madre",
             "Hydracja mówi, ile wody jest w stałym zaczynie względem mąki. 50% znaczy, że na 100 g mąki dajesz 50 g wody.",
             "Niższa hydracja daje sztywniejszą matkę i łagodniejszy kwas. Wyższa przyspiesza pracę zaczynu.",
             ["Ustaw 45–50%.", "Przy odświeżaniu odważ wodę dokładnie do tej hydracji.", "Nie lej wody na oko."]),
        make("hybryda", "Hybryda",
             "Hybryda to Lievito Madre plus ślad świeżych albo instant drożdży. Zaczyn daje smak, a drożdże pilnują równego wzrostu na serwisie.",
             "Sama matka bywa kapryśna w chłodzie. Ślad drożdży stabilizuje czas, ale za duża dawka zabija smak zakwasu.",
             ["Zostaw Lievito Madre jako główny zaczyn.", "Dodaj małą dawkę drożdży, zwykle około 0,03%.", "Nie traktuj hybrydy jak zwykłego ciasta drożdżowego."]),
        make("proporcjaLM", "Proporcja odświeżania",
             "Proporcja mówi, ile matki, mąki i wody mieszasz. 1:1:0,50 znaczy równe części matki i mąki oraz pół części wody.",
             "Więcej starej matki przyspiesza start. Więcej świeżej mąki daje łagodniejszy zaczyn.",
             ["Dla Pasta Madre użyj około 1:1:0,45–0,50.", "Dla LiCoLi użyj 1:1:1.", "Odważ wszystkie trzy składniki."]),
        make("hydracja", "Hydracja",
             "Hydracja to ilość wody względem mąki. 65% znaczy 650 g wody na 1 kg mąki.",
             "Wyższa hydracja daje bardziej otwarty miękisz i większe ranty, ale ciasto jest luźniejsze. Niższa jest łatwiejsza w rękach i bardziej zbita.",
             ["Sprawdź, ile wody uniesie Twoja mąka.", "Przy Lievito Madre odejmij wodę, która już jest w zaczynie.", "Dolewaj część wody później, jeśli ciasto jest za twarde."]),
        make("silaW", "Siła mąki W",
             "W mówi, jak mocna jest mąka i jak długo utrzyma fermentację. Wyższe W wytrzymuje dłuższy chłód i więcej wody.",
             "Za słaba mąka przy 72–120 h puszcza gluten. Za mocna może dać gumowate, słabo rosnące ciasto.",
             ["Sprawdź W na worku albo w atlasie.", "Do 5 dni chłodu wybierz mocniejszą mąkę albo mieszankę.", "Nie podnoś hydracji ponad to, co mąka uniesie."],
             tip: "Saccorosso W 310 z Pizzerią W 270 daje mieszankę około W 290, jeśli obie mąki są po połowie."),
        make("pl", "P/L",
             "P/L opisuje, czy ciasto z tej mąki jest bardziej sprężyste, czy bardziej rozciągliwe. Niskie P/L łatwiej się rozciąga, wysokie stawia opór.",
             "Za wysokie P/L utrudnia formowanie. Za niskie sprawia, że placek się rozlewa.",
             ["Znajdź P/L w atlasie mąk.", "Przy wysokim P/L daj dłuższą autolizę.", "Przy niskim P/L nie przesadzaj z wodą."],
             tip: "Jeśli placek wraca jak guma, P/L jest za wysokie albo ciasto jest za zimne."),
        make("bialko", "Białko",
             "Białko w mące buduje gluten. Więcej białka zwykle oznacza mocniejsze ciasto, ale nie zastępuje wskaźnika W.",
             "Za mało białka i ciasto się rwie. Bardzo dużo białka może dać twardy rant, jeśli ciasto jest słabo nawodnione.",
             ["Porównaj białko razem z W.", "Przy słabszej mące nie rób bardzo długiego chłodu.", "Oceń ciasto w rękach, nie tylko liczbą."]),
        make("ddt", "DDT — docelowa temperatura ciasta",
             "DDT to temperatura, jaką ciasto ma mieć na koniec miesienia. Dla pizzy cel to zwykle 23–25°C.",
             "Za ciepłe ciasto pędzi i kwaśnieje. Za zimne stoi w miejscu.",
             ["Zmierz kuchnię i mąkę. Domyślnie licz 22°C i 20°C, jeśli nie masz termometru pod ręką.", "Dobierz temperaturę wody wzorem DDT.", "Po miesieniu zmierz ciasto. Cel to 23–25°C."],
             tip: "Przy prefermencie albo Lievito Madre licz też temperaturę zaczynu, zwykle około 24°C."),
        make("temperatury", "Temperatury mąki, kuchni i chłodni",
             "Te trzy temperatury sterują tempem ciasta. Ciepła kuchnia przyspiesza, zimna lodówka spowalnia.",
             "Jeśli zignorujesz temperaturę, harmonogram godzin przestaje być prawdziwy.",
             ["Zmierz kuchnię i mąkę przed miesieniem.", "Ustaw lodówkę na 3–4°C przy długim chłodzie.", "Wpisz prawdziwe wartości, nie życzeniowe."]),
        make("autoliza", "Autoliza",
             "Autoliza to odpoczynek mąki z wodą bez soli i drożdży. Mąka sama się nawilża i gluten zaczyna się układać.",
             "Dłuższa autoliza ułatwia późniejsze miesienie. Za długa w cieple może osłabić ciasto.",
             ["Wsyp mąkę do miski.", "Wlej wodę i mieszaj tylko do nawilżenia, bez soli i drożdży.", "Przykryj na 30–60 minut.", "Dopiero potem dodaj zaczyn i sól."],
             tip: "Po autolizie ciasto powinno być mniej poszarpane i łatwiej się łączyć."),
        make("poolish", "Poolish",
             "Poolish to rzadki preferment: mąka, woda i odrobina drożdży. Po nocy jest luźny jak ciasto naleśnikowe.",
             "Daje aromat i bardziej otwarty miękisz. Przefermentowany poolish pachnie octem i opada.",
             ["Odważ mąkę, wodę i drożdże.", "Rozpuść drożdże w wodzie.", "Wsyp mąkę i wymieszaj na gładką papkę.", "Przykryj i zostaw miejsce na 3× wzrost.", "Dodaj do ciasta, gdy środek lekko opada."],
             tip: "Dobry poolish pachnie słodkawo i ma pęcherzyki. Ocet i zapadnięty środek oznaczają, że jest za stary."),
        make("biga", "Biga",
             "Biga to suchszy preferment. Ma być grudkowata, nie gładka jak kula ciasta.",
             "Wzmacnia rant i smak. Jeśli wyrobisz ją na gładko, straci swój charakter.",
             ["Odważ mąkę, zimną wodę i drożdże.", "Rozpuść drożdże w wodzie.", "Mieszaj 2–3 minuty tylko do suchawych grudek.", "Fermentuj w 16–18°C.", "Przed ciastem porwij bigę na kawałki."],
             tip: "Biga ma zostać grudkowata. Jeśli wyrobisz ją na gładką kulę, straci swój charakter."),
        make("bassinage", "Bassinage",
             "Bassinage to dolewanie reszty wody cienkim strumieniem pod koniec miesienia, gdy ciasto już trzyma gluten.",
             "Pozwala dać więcej wody bez zamiany ciasta w zupę na starcie.",
             ["Najpierw wymieś ciasto z częścią wody.", "Gdy masa jest gładka, dolewaj resztę powoli.", "Czekaj, aż woda się wchłonie, zanim dolejesz kolejną porcję."]),
        make("skladanie", "Składanie",
             "Składanie wzmacnia ciasto bez długiego wyrabiania. Coil fold to delikatne podwijanie, slap and fold to składanie na blacie.",
             "Za mało składać i ciasto jest słabe. Za dużo i robi się ciepłe oraz zbite.",
             ["Zwilż dłonie, nie podsypuj od razu mąki.", "Coil fold: unieś środek i pozwól brzegom złożyć się pod spód.", "Slap and fold: uderz ciastem o blat i złóż je na siebie.", "Zrób serię i zostaw ciasto w spokoju na 20–30 minut."],
             tip: "Ciasto jest gotowe, gdy jest gładkie, trzyma kształt i nie rozlewa się od razu."),
        make("kulkowanie", "Kulkowanie / staglio",
             "Kulkowanie, czyli staglio, to dzielenie ciasta na kule o zadanej wadze i napinanie powierzchni.",
             "Słabo zamknięta kula rozlewa się w kuwecie. Za mocne odgazowanie daje płaski rant.",
             ["Podziel ciasto wagą na równe kawałki.", "Podwijaj brzegi pod spód, aż powierzchnia się napnie.", "Zamknij łączenie na spodzie.", "Ułóż kule w kuwecie 60×40 z odstępem."],
             tip: "Nie zgniataj kuli na placek. Gaz w środku później zrobi rant."),
        make("puntata", "Puntata",
             "Puntata to fermentacja całego ciasta w masie, zanim podzielisz je na kule.",
             "Za krótka puntata daje słaby rant. Za długa osłabia strukturę.",
             ["Zostaw ciasto w masie, przykryte.", "Pilnuj temperatury.", "Dziel dopiero, gdy masa jest napowietrzona i sprężysta."]),
        make("appretto", "Appretto",
             "Appretto to końcowe wyrastanie już uformowanych kul.",
             "Za krótkie i kula jest zbita. Za długie i rozlewa się przy rozciąganiu.",
             ["Ułóż kule w kuwecie.", "Przykryj, żeby nie obeschły.", "Przed pieczeniem zrób test palca."]),
        make("temperowanie", "Temperowanie",
             "Temperowanie to ogrzanie kul wyjętych z lodówki, zanim je rozciągniesz.",
             "Zimna kula się rwie. Za długo w cieple i kula przefermentuje.",
             ["Wyjmij kuwetę przed serwisem.", "Zostaw pokrywkę, żeby kule nie obeschły.", "Zrób test palca: naciśnij kulę.", "Rozciągaj, gdy wgłębienie wraca powoli."],
             tip: "Szybki powrót = jeszcze poczekaj. Dziura, która zostaje = kula jest przefermentowana."),
        make("kuwety", "Kuwety 60×40",
             "Kuweta 60×40 to standardowa skrzynka na kule. Trzyma odstęp i wilgoć w chłodni.",
             "Za dużo kul w jednej kuwecie i zrastają się w jeden placek.",
             ["Policz, ile kul mieści się z odstępem.", "Układaj łączeniem do dołu.", "Przykryj pokrywką."]),
        make("piec", "Piec góra / dół",
             "W piecu elektrycznym osobno ustawiasz temperaturę góry i dołu. Góra robi rant, dół piecze spód.",
             "Za gorący dół przypala spód, zanim rant urośnie. Za chłodna góra daje blady rant.",
             ["Dla szybkiej pizzy ustaw około 450°C góra i 350°C dół.", "Rozgrzej kamień.", "Obracaj pizzę, aż rant będzie wypieczony."])
    ]

    private static func make(_ id: String, _ title: String, _ plain: String, _ effect: String, _ steps: [String], tip: String? = nil) -> GlossaryEntry {
        GlossaryEntry(
            id: id,
            title: title,
            plain: plain,
            effect: effect,
            steps: steps,
            advisorPrompt: "Wytłumacz mi po ludzku: \(title). Co to jest, co zmienia w cieście i jak to zrobić krok po kroku?",
            masterTip: tip
        )
    }
}
