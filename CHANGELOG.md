# Changelog

Zmiany w kolejnych wydaniach PizzApp.

## 1.0.4 · build 5 · wydanie testowe

### Wygląd i obsługa

- Nowa ikona PizzApp: duży elektryczny piec, surowa pizza z sosem i składnikami.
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
- Pobierz `PizzApp-unsigned.ipa` z [GitHub Releases](https://github.com/rekinludojad/PizzApp/releases) i podpisz go przez Signulous.
