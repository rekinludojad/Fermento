import Foundation

enum FlourAtlas {
    static let all: [FlourRecord] = [
        FlourRecord(id: "caputo-pizzeria", name: "Caputo Pizzeria", mill: "Mulino Caputo", country: "Włochy", typeLabel: "00", strengthW: 260, proteinPercent: 12.5, hydrationMin: 55, hydrationMax: 62, fermentHoursMin: 8, fermentHoursMax: 24, tips: "Klasyka neapolitańska. Przy 48 h w lodówce trzymaj drożdże nisko i sól około 2,8%."),
        FlourRecord(id: "caputo-cuoco", name: "Caputo Cuoco", mill: "Mulino Caputo", country: "Włochy", typeLabel: "00", strengthW: 300, proteinPercent: 13, hydrationMin: 60, hydrationMax: 70, fermentHoursMin: 24, fermentHoursMax: 72, tips: "Lubi długie prowadzenie. Dobra baza pod rzymską i allę palę."),
        FlourRecord(id: "caputo-nuvola", name: "Caputo Nuvola", mill: "Mulino Caputo", country: "Włochy", typeLabel: "0", strengthW: 340, proteinPercent: 13.5, hydrationMin: 70, hydrationMax: 85, fermentHoursMin: 24, fermentHoursMax: 72, tips: "Wysoka hydracja i teglia. Składaj cierpliwie, nie dosypuj mąki na blat."),
        FlourRecord(id: "caputo-saccorosso", name: "Caputo Saccorosso", mill: "Mulino Caputo", country: "Włochy", typeLabel: "00", strengthW: 320, proteinPercent: 13, hydrationMin: 62, hydrationMax: 72, fermentHoursMin: 24, fermentHoursMax: 72, tips: "Czerwony worek — dłuższa fermentacja i wyższa hydracja niż Pizzeria."),
        FlourRecord(id: "5stagioni-napoletana", name: "Le 5 Stagioni Napoletana", mill: "Agugiaro & Figna", country: "Włochy", typeLabel: "00", strengthW: 280, proteinPercent: 12.6, hydrationMin: 58, hydrationMax: 65, fermentHoursMin: 12, fermentHoursMax: 48, tips: "Stabilna w codziennej produkcji. Dobrze znosi 48 h w 4°C."),
        FlourRecord(id: "5stagioni-superiore", name: "Le 5 Stagioni Superiore", mill: "Agugiaro & Figna", country: "Włochy", typeLabel: "00", strengthW: 320, proteinPercent: 13.2, hydrationMin: 62, hydrationMax: 75, fermentHoursMin: 24, fermentHoursMax: 72, tips: "Do długich fermentacji i mieszanek z manitoba."),
        FlourRecord(id: "manitoba", name: "Manitoba", mill: "różne młyny", country: "Włochy", typeLabel: "0", strengthW: 380, proteinPercent: 14.5, hydrationMin: 65, hydrationMax: 80, fermentHoursMin: 24, fermentHoursMax: 72, tips: "Dodatek 10–30% wzmacnia słabsze 00. Sama bywa zbyt ciągnąca na neapolitanę."),
        FlourRecord(id: "rimacinata", name: "Semola rimacinata", mill: "różne młyny", country: "Włochy", typeLabel: "semola", strengthW: 220, proteinPercent: 12, hydrationMin: 60, hydrationMax: 72, fermentHoursMin: 8, fermentHoursMax: 36, tips: "Sycylia i sfincione. Daje złoty kolor i chrupkość; mieszaj z 00, jeśli chcesz lżejszy rant."),
        FlourRecord(id: "petra-5037", name: "Petra 5037", mill: "Molino Quaglia", country: "Włochy", typeLabel: "0", strengthW: 320, proteinPercent: 13, hydrationMin: 65, hydrationMax: 80, fermentHoursMin: 24, fermentHoursMax: 72, tips: "Mąka z zarodkiem. Prowadź chłodniej i obserwuj kolor — szybciej łapie rumieniec."),
        FlourRecord(id: "petra-0102", name: "Petra 0102", mill: "Molino Quaglia", country: "Włochy", typeLabel: "1", strengthW: 300, proteinPercent: 12.5, hydrationMin: 62, hydrationMax: 75, fermentHoursMin: 24, fermentHoursMax: 48, tips: "Więcej otrąb i smaku. Hydrację podnoś stopniowo, bo otręby piją wodę z opóźnieniem."),
        FlourRecord(id: "grassi-organic", name: "Molino Grassi Bio", mill: "Molino Grassi", country: "Włochy", typeLabel: "00", strengthW: 280, proteinPercent: 12.8, hydrationMin: 58, hydrationMax: 68, fermentHoursMin: 12, fermentHoursMax: 48, tips: "Dobra para z Lievito Madre Molino Grassi. Przy zakwasie licz mąkę i wodę z matki."),
        FlourRecord(id: "polskie-typ500", name: "Mąka typ 500 luksusowa", mill: "polskie młyny", country: "Polska", typeLabel: "typ 500", strengthW: 180, proteinPercent: 10.5, hydrationMin: 55, hydrationMax: 60, fermentHoursMin: 4, fermentHoursMax: 16, tips: "Słabsza od włoskiej 00. Krótsza fermentacja albo mieszanka z manitoba 20–30%."),
        FlourRecord(id: "polskie-typ650", name: "Mąka typ 650", mill: "polskie młyny", country: "Polska", typeLabel: "typ 650", strengthW: 200, proteinPercent: 11.5, hydrationMin: 58, hydrationMax: 64, fermentHoursMin: 6, fermentHoursMax: 24, tips: "Chlebowa baza. Na pizzę lepiej jako 30–50% mieszanki, nie solo przy 48 h."),
        FlourRecord(id: "szczepanki-00", name: "Młyny Szczepanki 00", mill: "Młyny Szczepanki", country: "Polska", typeLabel: "00", strengthW: 240, proteinPercent: 12, hydrationMin: 58, hydrationMax: 64, fermentHoursMin: 8, fermentHoursMax: 36, tips: "Lokalna 00 do codziennej produkcji. Sprawdź W z worka — partie potrafią się różnić."),
        FlourRecord(id: "basia-pizza", name: "Basia Pizza", mill: "GoodMills Polska", country: "Polska", typeLabel: "typ 00", strengthW: 260, proteinPercent: 12.4, hydrationMin: 58, hydrationMax: 65, fermentHoursMin: 12, fermentHoursMax: 48, tips: "Polska mąka pizzowa. Przy 48 h trzymaj lodówkę stabilnie i nie przesadzaj z drożdżami."),
        FlourRecord(id: "mlyn-kopytowa", name: "Mąka pszenna typ 00 Kopytowa", mill: "Młyn Kopytowa", country: "Polska", typeLabel: "00", strengthW: 250, proteinPercent: 12.2, hydrationMin: 57, hydrationMax: 64, fermentHoursMin: 8, fermentHoursMax: 36, tips: "Dobra do mieszanek. Jeśli ciasto rwie się przy formowaniu, wydłuż autolizę."),
        FlourRecord(id: "farina-vino", name: "Farina di grano tenero tipo 1", mill: "różne młyny", country: "Włochy", typeLabel: "1", strengthW: 270, proteinPercent: 12.8, hydrationMin: 62, hydrationMax: 72, fermentHoursMin: 16, fermentHoursMax: 48, tips: "Więcej smaku niż 00. Autoliza 40–60 min pomaga nawilżyć otręby.")
    ]

    static func flour(id: String) -> FlourRecord? {
        all.first { $0.id == id }
    }

    static func search(_ query: String, country: String?, minW: Double?) -> [FlourRecord] {
        all.filter { flour in
            let matchesQuery: Bool
            if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                matchesQuery = true
            } else {
                let q = query.lowercased()
                matchesQuery = flour.name.lowercased().contains(q)
                    || flour.mill.lowercased().contains(q)
                    || flour.typeLabel.lowercased().contains(q)
                    || flour.country.lowercased().contains(q)
            }
            let matchesCountry = country == nil || country == "Wszystkie" || flour.country == country
            let matchesW = minW == nil || flour.strengthW >= (minW ?? 0)
            return matchesQuery && matchesCountry && matchesW
        }
    }

    static var countries: [String] {
        ["Wszystkie"] + Array(Set(all.map(\.country))).sorted()
    }
}
