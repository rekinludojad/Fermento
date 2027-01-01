# Fermento

<p align="center">
  <img src="ios-app/Assets.xcassets/FermentoBrand.imageset/FermentoBrand.png" alt="Fermento — pizza na łopacie przed elektrycznym piecem" width="420">
</p>

<p align="center"><strong>Profesjonalna pracownia ciasta na iPhone’a</strong><br>Od receptury i fermentacji po serwis, wypiek i dziennik partii.</p>

<p align="center">
  <a href="https://github.com/rekinludojad/Fermento/releases/latest/download/Fermento-unsigned.ipa"><strong>Pobierz IPA testowe</strong></a> ·
  <a href="https://github.com/rekinludojad/Fermento/releases">Wszystkie wydania</a> ·
  <a href="CHANGELOG.md">Changelog</a>
</p>

Fermento to natywna aplikacja iOS dla pizzaiolo, który codziennie wyrabia ciasto i prowadzi partie od kilku godzin do 7 dni fermentacji. Wszystko dzieje się lokalnie na iPhonie: receptury, kilka aktywnych partii naraz, harmonogram z godzinami zegarowymi, dziennik temperatur, alarmy, Live Activity i widżet.

Repozytorium: [rekinludojad/Fermento](https://github.com/rekinludojad/Fermento)<br>
Bundle ID: `com.rekinludojad.fermento`

## Co potrafi

- **Menu startowe i pięć zakładek** — Start jest głównym menu z narzędziami pogrupowanymi według pracy. Dolna nawigacja prowadzi do Startu, Kuchni, Ciast, Kreatora i osobnego Doradcy. Fermentacja, Wiedza i pozostałe narzędzia są dostępne z menu.
- **Skala pizzerii** — od 1 do 500 kul, z wpisem z klawiatury i presetami 12 / 30 / 60 / 85 / 120.
- **Lievito Madre** — Pasta Madre 45–50%, LiCoLi 100% i opcjonalna hybryda ze śladem drożdży. Gramatura odejmuje mąkę i wodę z zaczynu, a rinfresco liczy porcję do ciasta plus rezerwę.
- **Prowadzi za rączkę** — dokładne godziny autolizy, dosypywania drożdży/zakwasu, soli i oliwy, składań, lodówki, kulkowania i ogrzewania przed wypiekiem. Ukończenie kroku wcześniej lub później przesuwa resztę harmonogramu.
- **Moje ciasta** — zapisane nastawy z Kreatora: wyszukiwanie, edycja, duplikowanie, ulubione i start partii jednym stuknięciem.
- **Kreator ciasta** — najpierw efekt rantu i warunki kuchni (piec góra/dół, temperatury, 4–168 h, mąki, zaczyn, kule), potem receptura z gramaturą, metodą, DDT, harmonogramem oraz startem partii albo zapisem. Pełna kontrola zawiera też krótką ocenę receptury: model Apple przy obsługiwanym języku albo lokalny doradca regułowy.
- **Atlas mąk i wiedza** — polski atlas mąk z W, białkiem, hydracją i oknem fermentacji plus praktyczna diagnostyka ciasta.
- **Model fermentacji** — dziennik etapów, interaktywna krzywa z przesuwaniem palcem, oknem idealnym, scenariuszem „Co jeśli?” i analizą przez Apple Foundation Models przy obsługiwanym języku albo lokalnymi regułami. Harmonogram obejmuje 4–168 h, w tym 120 h / 5 dni, z oceną wytrzymałości mąki W.
- **Alarmy, Live Activity, widżet** — przypomnienia etapów, Dynamic Island / Lock Screen i widżet na ekranie początkowym.
- **Kopia JSON** — eksport i przywracanie bez konta i bez serwera.
- **Doradca kuchenny** — osobny czat z lokalnie zapisywaną rozmową, kontekstem wybranej partii, recepturą, piecem, harmonogramem i dziennikiem. Na obsługiwanym urządzeniu i w obsługiwanym języku korzysta z Apple Foundation Models. Gdy model nie jest dostępny dla języka lub urządzenia, działa polski doradca regułowy offline. Lista języków Apple Intelligence nie obejmuje obecnie polskiego.
- **DDT** — kalkulator temperatury wody z tarciem miksera i podziałem lód/woda.
- **Tryb w mące** — pełnoekranowy tryb kuchenny z wielką typografią, odliczaniem i polskim odczytem głosowym.
- **Poolish i biga** — preferment z podziałem składników na dwa etapy i krokami w harmonogramie.
- **Harmonogram kuchni** — wspólna oś czasu wszystkich aktywnych partii na dziś, jutro i pojutrze.
- **Karta wypieku** — zdjęcie, oceny rantu, rozciągliwości, chrupkości i fermentacji oraz notatki w archiwum.
- **Skróty Siri** — „Jaki jest następny krok w Fermento” i „Oznacz krok ciasta w Fermento”.
- **Ciemny motyw OLED** — stały wygląd pieca: obsydian, terakota i bursztyn. Aplikacja nie przełącza się na tryb jasny.
- **Podgląd rantu i mapa ciepła pieca** — przekrój Canotto/STG/tondy/blachy oraz radiacja góry i kamienia liczą się na żywo z hydracji, W, czasu i temperatur.
- **Wprowadzenie** — trzy karty przy pierwszym uruchomieniu, z pominięciem i ponownym odtworzeniem w Ustawieniach.
- **Atlas 118 mąk** — zweryfikowana baza IT/PL/USA, własne mąki, przypięte Caputo Saccorosso i Pizzeria oraz dobór mieszanki pod docelowe W.
- **Planer, magazyn, ratunek partii, porównanie i food cost** — produkcja zmianowa, lista wydań, korekta harmonogramu i koszt kulki.
- **Karta receptury PNG** — ciemna karta do WhatsApp, iMessage, AirDrop i Zapisu w Zdjęciach.
- **Kuwety, wyjęcie przed serwisem, presety kuchni i korekta po zmianie** — żywy stan kulek, godzina wyjęcia z lodówki, profile Zima/Lato/Przy piecu oraz sugestie na jutrzejszą partię.
- **Dokrętka awaryjna, waga kuli, ściągawka i resztki** — ciasto na dziś w 4–8 h, dobór kuli pod średnicę i kuwetę 60×40, karta dla pomocnika oraz focaccia, panuozzo i grissini z pozostałych kul.
- **Złote nastawy, dzieża i piec** — start ulubionej partii ze zmienną liczbą kul, podział wsadu pod pojemność miksera i podpowiedzi pieca elektrycznego.

## Podgląd wizualny

<p align="center">
  <img src="docs/screenshots/Fermento-Start.png" alt="Zrzut ekranu aplikacji Fermento na iPhonie" width="360">
  <br><sub>Aktualny zrzut ekranu aplikacji z kompilacji GitHub Actions</sub>
</p>

<p align="center">
  <img src="ios-app/Assets.xcassets/HomeHero.imageset/home-hero.png" alt="Tło głównego menu Fermento" width="720">
  <br><sub>Grafika ekranu głównego · menu Fermento</sub>
</p>

Nowa ikona i znak marki pokazują surową pizzę ze składnikami przed dużym elektrycznym piecem. W aplikacji logo wchodzi animacją przy starcie, a przy nazwie na ekranie głównym pracuje delikatny świetlny obrys.

Harmonogram fermentacji przedstawia kolejne etapy na kolorowej osi czasu z godziną startu, czasem całego procesu i planowanym wypiekiem.

## Pobranie IPA

Najnowszy pakiet testowy publikujemy w [GitHub Releases](https://github.com/rekinludojad/Fermento/releases). Pobierz `Fermento-unsigned.ipa`, a następnie wgraj go do Signulous, aby podpisać i zainstalować na iPhonie.

Wydania zawierają changelog i numer buildu. Przedpremierowe paczki są oznaczone jako prerelease; niepodpisany IPA nie instaluje się bezpośrednio.

### Budowanie przez GitHub Actions

1. Otwórz zakładkę **Actions** w repozytorium `rekinludojad/Fermento`.
2. Wybierz workflow **Build iOS IPA**.
3. Uruchom go ręcznie (**Run workflow**) albo wypchnij zmiany do `main`. Workflow nie startuje na pull requestach, żeby nie zużywać minut runnera macOS.
4. Po zakończeniu joba wejdź w przebieg i pobierz artefakt **`Fermento-unsigned-IPA`**.
5. Rozpakuj artefakt — w środku jest `Fermento-unsigned.ipa`. To samo wydanie pojawi się w sekcji Releases.

Workflow działa na macOS, instaluje XcodeGen, uruchamia testy na symulatorze iPhone (preferowany iPhone 17 Pro Max) i buduje niepodpisany pakiet.

## Instalacja przez Signulous

Niepodpisany IPA nie zainstaluje się bezpośrednio z Findera. Najprostsza droga na własnym iPhonie:

1. Wejdź na [Signulous](https://signulous.com) i zaloguj się albo załóż konto.
2. Zainstaluj profil / certyfikat Signulous na iPhonie zgodnie z ich instrukcją.
3. W panelu Signulous wybierz instalację własnego IPA i wgraj `Fermento-unsigned.ipa`.
4. Po podpisaniu zainstaluj aplikację na iPhonie.
5. Przy pierwszym uruchomieniu zezwól na powiadomienia i alarmy — bez tego Fermento nie przypomni o lodówce, kulkowaniu ani ogrzewaniu kul.

Aplikacja jest przeznaczona na iPhone, w tym iPhone 17 Pro Max.

## Budowanie lokalnie

Wymagania: macOS, Xcode 26 lub nowszy, XcodeGen.

```bash
cd ios-app
xcodegen generate --spec project.yml
xcodebuild test -project Fermento.xcodeproj -scheme Fermento -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max'
zsh build-ipa.sh
```

Gotowy plik: `ios-app/build/Fermento-unsigned.ipa`.
