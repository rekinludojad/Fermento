# Changelog

Zmiany w kolejnych wydaniach Fermento.

## 1.0.5 · build 6 · wydanie testowe

### Marka i harmonogram

- Aplikacja, repozytorium, bundle ID, widżet, logo i pakiet IPA noszą nazwę Fermento.
- Widok fermentacji pokazuje kolorowy przebieg procesu od startu do wypieku z godzinami i podziałem na etapy.
- Harmonogram procesu zachowuje skalę czasu i osobno oznacza przygotowanie, fermentację oraz wypiek.

### Wygląd i obsługa

- Nowa ikona Fermento: duży elektryczny piec, surowa pizza z sosem i składnikami.
- Animowany ekran startowy z logo, ciepłym światłem i ruchem ograniczanym przez ustawienie „Redukuj ruch”.
- Krótkie wejścia zakładek i sprężyste reakcje ikon nawigacji.
- Ciemny OLED z półprzezroczystymi kartami i spójnymi ilustracjami składników.
- Nowe ilustracje mąki, wody, soli morskiej, oliwy, drożdży, zakwasów i bigi.

### Kreator i obliczenia

- Receptura jest podzielona na mąkę, wodę, zaczyn i dodatki; każdy etap pokazuje procenty piekarskie oraz gramy.
- Szybkie kafelki mąk pokazują siłę W i stan dodania do mieszanki.
- Uwzględniono wkład mąki i wody z zakwasu oraz prefermentu w docelowej masie ciasta i temperaturze DDT.
- Ręczne W, hydracja, sól i prowadzenie fermentacji są zachowywane podczas przeliczania pozostałych pól Auto.
- Rozpiska wsadów uwzględnia limity dzieży Maxima MSM 50.

### Testy i instalacja

- GitHub Actions uruchamia testy Swift na symulatorze i buduje niepodpisany IPA.
- Pobierz `Fermento-unsigned.ipa` z [GitHub Releases](https://github.com/rekinludojad/Fermento/releases) i podpisz go przez Signulous.
