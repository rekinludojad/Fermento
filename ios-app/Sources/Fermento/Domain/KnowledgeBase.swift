import Foundation

enum KnowledgeBase {
    static let articles: [KnowledgeArticle] = [
        KnowledgeArticle(
            id: "48h",
            title: "Dlaczego 48 godzin w lodówce",
            category: "Fermentacja",
            body: "Przy codziennej produkcji 48 h daje powtarzalny rytm: dziś wyrabiasz, pojutrze pieczesz. Zimno spowalnia drożdże, a enzymy nadal pracują — ciasto zyskuje smak, rozciągliwość i lepszy rant. Klucz to niska dawka zaczynu i stabilne 3–5°C."
        ),
        KnowledgeArticle(
            id: "salt",
            title: "Kiedy dosypać sól",
            category: "Wyrabianie",
            body: "Sól wzmacnia gluten i hamuje drożdże. Po autolizie dodaj zaczyn, a dopiero potem sól. Jeśli sól trafi bezpośrednio na drożdże świeże, może je lokalnie osłabić. Po soli wyrabiaj, aż ciasto znów będzie gładkie."
        ),
        KnowledgeArticle(
            id: "levain",
            title: "Zakwas 100% a bilans mąki i wody",
            category: "Zaczyn",
            body: "Zakwas o hydracji 100% to pół na pół mąka i woda. Jeśli przepis wymaga 1000 g mąki i 18% zakwasu, do miski trafia 180 g zakwasu, czyli 90 g mąki i 90 g wody. Z worka bierzesz 910 g mąki, a wody dolewasz mniej o te 90 g. Inaczej hydracja ucieka w górę."
        ),
        KnowledgeArticle(
            id: "lm",
            title: "Lievito Madre Molino Grassi",
            category: "Zaczyn",
            body: "Sztywna matka ma zwykle około 50% hydracji: w 150 g matki jest około 100 g mąki i 50 g wody. Odświeżaj ją regularnie, zanim wejdziesz w produkcję. Do ciasta bierz aktywną, wypukłą matkę, nie taką, która już opadła."
        ),
        KnowledgeArticle(
            id: "fridge",
            title: "Kiedy wstawić ciasto do lodówki",
            category: "Prowadzenie",
            body: "Po wyrobieniu i krótkim odpoczynku ciasto ma być gładkie i lekko napuszone, nie kwaśne i zapadnięte. Przy schemacie kulkowanie → lodówka skuluj, daj kulom 15–20 minut i wstaw pojemnik. Zbyt ciepłe ciasto w lodówce fermentuje dalej na powierzchni."
        ),
        KnowledgeArticle(
            id: "staglio",
            title: "Kulkowanie (staglio)",
            category: "Prowadzenie",
            body: "Kule tnij wagą, nie okiem. Napinaj powierzchnię, zostaw gładki spód. Za mocne odgazowanie daje płaski rant. Po kulkowaniu ciasto potrzebuje czasu, żeby gluten się rozluźnił — stąd ogrzewanie przed wypiekiem."
        ),
        KnowledgeArticle(
            id: "temper",
            title: "Ogrzewanie przed wypiekiem",
            category: "Wypiek",
            body: "Kule wyjęte prosto z lodówki są twarde i słabo się rozciągają. Przy 48 h zaplanuj około 2 godzin w temperaturze pokojowej. Jeśli w kuchni jest powyżej 26°C, skróć ten czas i obserwuj objętość, nie zegarek."
        ),
        KnowledgeArticle(
            id: "sticky",
            title: "Ciasto klei się i rwie",
            category: "Diagnostyka",
            body: "Najczęściej za krótka autoliza, za słaba mąka albo za wysoka hydracja względem W. Wydłuż autolizę, dodaj składanie, schłódź ciasto. Mąki na blat dosypuj oszczędnie — lepiej zwilżyć dłonie."
        ),
        KnowledgeArticle(
            id: "overproof",
            title: "Ciasto przefermentowane",
            category: "Diagnostyka",
            body: "Kule są płaskie, klejące, pachną ostro i zapadają się przy dotyku. Następnym razem zmniejsz dawkę drożdży, skróć ciepło albo obniż temperaturę lodówki. Z obecnej partii piecz wcześniej i delikatniej formuj."
        ),
        KnowledgeArticle(
            id: "underproof",
            title: "Ciasto niedofermentowane",
            category: "Diagnostyka",
            body: "Kule są zbite, słabo rosną, rant wychodzi blady i ciężki. Daj więcej czasu w cieple, sprawdź czy drożdże były żywe, a zakwas aktywny. Zbyt zimna lodówka potrafi zatrzymać 48-godzinny plan."
        ),
        KnowledgeArticle(
            id: "salt-percent",
            title: "Sól, hydracja i smak",
            category: "Receptura",
            body: "Dla pizzy sól zwykle mieści się w 2,4–3,0% mąki. Wyższa sól spowalnia fermentację i wzmacnia ciasto. Hydrację dobieraj do mąki: 00 na neapolitanę często 60–63%, teglia 75–85%."
        ),
        KnowledgeArticle(
            id: "multi",
            title: "Kilka partii naraz",
            category: "Produkcja",
            body: "Przy 48 h w lodówce zawsze masz wczorajszą i dzisiejszą partię. Oznaczaj pojemniki nazwą i godziną kulkowania. W Fermento każda partia ma własny harmonogram, alarmy i dziennik — nie mieszaj czasów między stylami."
        )
    ]
}
