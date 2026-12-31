# TARN RACE pre obyčajný C64 – plán

## Hotové
- Preteky zhora na obyčajnom C64 (1 MHz, bez REU): 50 obrázkov za sekundu, plynulý posun do všetkých strán, PAL aj NTSC.
- Štyri trate z 3D verzie, sedem súperov, drift s odmenou, skok, strkanie, boxy so zbraňami, míny, štít, strely, zrýchľovacie polia a rampy.
- Titulka ako v 3D verzii: hory s logom, štyri mapky vedľa seba, voľba „1 RACE" alebo „THE CUP", najlepšie kolo na každej trati. Tabuľka výsledkov, pohár s bodmi.
- Cartridge `build/tarn-race.crt` (512 KB) **so všetkými štyrmi verziami**: „2D" zhora, „2D TURN" s otáčavou mapou, „3D" (všetky tri na každom C64) a „3D TURBO" (Ultimate 64 so 64 MHz a REU). Na prvej obrazovke sú štyri obrázky tej istej zákruty.
  Pri štarte hľadá 64 MHz a REU. Nič sa nespustí samo, predvolené je vždy 2D a vyberá sa joystickom a fire (tvoje želania); ak 3D nejde, napíše, čo treba zapnúť.
- Výber verzie, hľadanie hardvéru aj čakanie sú na jednej prvej obrazovke (tvoje želanie). Po výbere 3D je krátko tma a potom hneď titulka, druhé čakanie už nie je vidno.
- Opravené (našiel test vo VICE): box v poslednom riadku prepisoval časovač a hra po čase spadla.
- Opravené (našiel test pohára v ue2emu, NTSC): keď niečo zdržalo prerušenie na začiatku obrazu, hra mohla zamrznúť. Teraz je zlý najviac jeden obrázok.
- RUN/STOP + RESTORE z titulky aj z pretekov, vo všetkých troch verziách, vráti na prvú obrazovku s výberom (keď hra beží z cartridge). Farby sa vrátia na pôvodné.
- 2D je ľahšie (tvoja pripomienka: ťažko sa udržať na ceste): rýchlosť asi o 14 % nižšia, kamera ukazuje viac cesty vpredu, s pákou v strede sa vznášadlo samo mierne stáča po trati, sneh brzdí menej.
  Robot, ktorý jazdí ako začiatočník, bol na tretej trati predtým 24 % času mimo cesty, teraz 10 %, na štvrtej 31 % a 14 % (ue2emu).
- Súperi v 2D sú pomalší a prispôsobia sa: po tvojej výhre trochu zrýchlia, po 6. až 8. mieste spomalia.
- Na GitHube: C64 verzie sú od 30. 12. 2026 v repozitári 3D hry `ultimate-64-tarn-race`, v priečinku `c64/` (predtým samostatný priečinok `tarn-race-c64`).

- **Výsledky ako v 3D verzii** (tvoje želanie, 30. 12. 2026), v oboch 2D verziách: miesto, farba, meno, čas a o koľko neskôr každý prišiel; pod tabuľkou pred kým alebo za kým si skončil a o koľko, tvoje najlepšie kolo a rekord trate („NEW!", keď je nový).
  Fire = znova, vpravo = ďalšia trať, dole = menu. Pohár má body na druhej strane. Tabuľka príde sama, keď sú všetci v cieli, alebo hneď po fire (zvyšok pretekov sa dopočíta bez obrazu, čas súperov je skutočný).
  Rozdiel oproti 3D: tabuľka je na samostatnej obrazovke, pod ňou nebežia preteky.
- Body v pohári počkajú na tvoje potvrdenie (tvoje želanie, 30. 12. 2026): fire berú až po 1,5 s, takže ďalšie kolo sa nespustí omylom ešte od tabuľky. Rovnako v 3D verzii.
- **Meno z 3D hry je aj v oboch 2D verziách** (tvoje želanie, 30. 12. 2026). Spoločný súbor `tarnrace.sav` v pamäti Ultimate: kto dal meno v jednej verzii, má ho vo všetkých troch. Titulka ukáže, kto hrá a kto má rekord trate alebo pohára, kláves N zoznam hráčov
  s ich najlepšími kolami, tabuľka tvoje meno namiesto „YOU". Rekordy má každá verzia vlastné, lebo sa v nich jazdí rôzne rýchlo; tiež to, ako rýchli sú súperi. Kto sa vymaže v jednej verzii, zmizne zo všetkých.
  Na C64 bez Ultimate (alebo s vypnutým Command Interface) mená a rekordy fungujú do vypnutia. Skúška: `spin/test_names.py`, PAL aj NTSC v ue2emu; na skutočnom Ultimate ešte nie.
- Opravené (našiel nový test výsledkov): 2D s otáčavou mapou ťa v tabuľke aj v pohári dala vždy na prvé miesto, nech si skončil kdekoľvek. Preto aj súperi po každých pretekoch zrýchlili, akoby si vyhral.

- Opravené (tvoje hlásenie): RUN/STOP + RESTORE mohlo hru zamraziť. Tlačidlo RESTORE pri stlačení zakmitá a druhý signál prišiel v zlej chvíli, v oboch 2D verziách. Emulátor to sám nerobí, preto je na to nový test (`tools/test_restore.py`).
- 2D s otáčavou mapou nemá bodky na ceste (tvoje želanie): pri otáčaní skákali.
- Opravené (tvoje hlásenie): 2D verzia dala v tabuľke posledné miesto, aj keď si bol druhý. Na konci prvého a druhého kola zapísala súperom cieľ, ako keby už dobehli. Chyba vznikla s novou tabuľkou, je len vo vydaní 1.1.0.
  V 2D s otáčavou mapou bola tabuľka správna, ale tá istá chyba tam na konci kola prepisovala kus pamäte. Skúšky to nevideli, lebo mali skrátené preteky; nová (`spin/test_laps.py`) jazdí celé tri kolá na všetkých tratiach.
- Vydanie 1.1.1 (30. 12. 2026) má tieto tri opravy: miesto v tabuľke, zamŕzanie po RESTORE, bodky.
- Vydanie 1.2.0 (30. 12. 2026) má mená a rekordy, ktoré zostanú aj po vypnutí, a body v pohári čakajú na potvrdenie.

- **3D aj na obyčajnom C64** (tvoje želanie, 30. 12. 2026, vydané v 1.3.0; priečinok `ring/`): tie isté preteky ako na Ultimate 64 so 64 MHz, ale bez turba a bez REU, z cartridge. Spôsob kreslenia vymyslel nezávislý konzultant
  (mapa v kruhoch okolo kamery, hotové programy v cartridge), ty si ho vybral.
  - Je tam: štyri trate s farbami, zrýchľovacie polia, rampy, štartová čiara, pruhované okraje cesty, hory, sedem súperov, boxy, strely, míny, štít, drift, skok, závetrie, veci vedľa cesty, veľké číslo miesta, titulka, výsledky, pohár, mená a rekordy.
  - Nie je tam: hra pre dvoch (split screen sme vynechali, ako si dovolil). Naraz vidno až osem vecí okrem nás (od 31. 12. 2026, predtým štyri).
  - Pribudlo 31. 12. 2026: za cieľom sa hore postupne objavuje, kto kedy prišiel, a dole preteky bežia ďalej; iskry pri drifte a plamene pri zrýchlení; pred ďalším kolom pohára text, o koľko bodov si za kým; pohár pre prvých troch.
    Veci vedľa cesty už neblikajú. Konzultant zrýchlil kreslenie zeme (vzdialené riadky sa kreslia na striedačku, a keď obrázok mešká, robí sa len to dôležité). Zatáčanie je rovnomernejšie, najviac to vidno na NTSC. Okraje cesty v ostrých zákrutách majú menej dier a bielych škvŕn. Lampy a vlajky majú stĺpik aj z diaľky.
  - Rýchlosť vo VICE, celé preteky s robotom, obrázky za sekundu na tratiach 1 až 4: PAL všade 25 (viac sa pri dvoch snímkach na obrázok nedá), NTSC 29,6 / 29,6 / 28,9 / 28,7. Na začiatku to bolo 24 až 25 a 22.
  - Cartridge má teraz štyri voľby (2D, 2D TURN, 3D, 3D TURBO) a 512 KB. Podľa zdrojového kódu Ultimate to chce firmvér aspoň 3.11.
  - Cartridge 1.4.0 (512 KB) na skutočnom Ultimate 31. 12. 2026: funguje, ale pocit z jazdy je horší než v 3D TURBO. Skutočný C64 ešte nie.
  - **Súperi skákali** (tvoj postreh): pri dotyku odskočili naraz o 3 texely, druhá snímka obrázka prestreľovala a veľkosť s natočením kmitali. Opravené 31. 12. 2026 (VICE, PAL a NTSC), vydané v 1.4.1. Tvoj názor na skutočnom Ultimate: pohyb súperov je oveľa príjemnejší.
  - **Súperi vpredu mizli** (tvoj postreh aj nápad so sprite multiplexerom, 31. 12. 2026): v tlačenici chýbal súper v 28 až 37 % prípadov, teraz v 0,4 až 5 % (VICE, PAL, trate 3 a 4). Stojí to trochu času: v najväčšej tlačenici 24,6 až 25 obrázkov za sekundu na PAL, na NTSC 26,6 až 29,6.
  - **Vzdialené ohyby** (tvoj nápad pozvať konzultanta, 31. 12. 2026): okraje cesty v diaľke sú hladšie. V najvzdialenejšom riadku je zle 13 až 17 % bodov, predtým 16 až 20 (model). Kreslenie je pritom o trochu rýchlejšie: PAL 25 obrázkov za sekundu na všetkých tratiach, NTSC 29,6 / 29,4 / 28,5 / 27,9.
  - **Blikanie v strede obrazu** (tvoj postreh, 31. 12. 2026): sprite multiplexer bol príčinou len nepriamo, zobral trochu času. Keď program nestíhal, v každom druhom obrázku nekreslil tri riadky v strede (24 liniek), iba ich posunul, a tie sa potom triasli. Teraz namiesto nich počkajú dva najvzdialenejšie riadky, kde to nevidno. Je to dokonca o kúsok rýchlejšie (VICE). Treba to ešte pozrieť na Ultimate.
    Dalo by sa ísť ešte ďalej (8 až 10 %), ale stálo by to asi 1000 cyklov na obrázok a presné prepnutie znakov medzi dvoma riadkami. Zatiaľ nie.
  - **Blikanie za cieľom** (tvoj postreh): riadky s poradím sa triasli o 2 body, opravené. Oboje si vyskúšal na skutočnom Ultimate 31. 12. 2026: „je to oveľa lepšie", posledná trať je náročná. Zatiaľ nevydané.

- **Disketa D64** (tvoj nápad, 31. 12. 2026, vydaná v 1.4.0; `build/tarn-race.d64`): „2D", „2D TURN" a „3D TURBO" na jednej diskete, 182 blokov je voľných. Tá istá prvá obrazovka, len s tromi políčkami, a RUN/STOP + RESTORE sa na ňu vráti.
  - „3D" pre obyčajný C64 na nej nie je: počas pretekov potrebuje 176 KB hotových programov na kreslenie a C64 má 64 KB. Dve diskety by nepomohli, chýba pamäť, nie miesto na diskete.
  - Vlastné rýchle nahrávanie (merané vo VICE s mechanikou 1541): prvá obrazovka 4 s po RUN, 2D 18 s, 2D TURN 12 s, trať 5 s, návrat na prvú obrazovku 2 s. Obyčajné nahrávanie C64 by 2D nahrávalo asi minútu a pol (odhad).
  - Mená a rekordy oboch 2D verzií sa ukladajú na disketu, aj bez Ultimate. Ukladanie trvá 3 s, dovtedy je v tabuľke riadok s „FIRE" zhasnutý. Na Ultimate zostáva spoločný súbor v jeho pamäti.
  - Treba mechaniku 1541, 1541-II, 1570 alebo 1571, alebo mechaniku v Ultimate. S 1581 a SD2IEC nepôjde, hra to napíše.
  - Opravené (našla nová skúška): asi v jednom z ôsmich prípadov sa ďalšie nahrávanie zaseklo. C64 si niekedy prečítal prvý bajt sektora o chvíľu skôr, ako ho mechanika pripravila. Po oprave 60 nahrávaní za sebou bez chyby, PAL aj NTSC (VICE).
  - Skúšané len v emulátoroch. Skutočná mechanika ani Ultimate ešte nie.

## Skúšané
- 2D verzia ako PRG spustená na skutočnom Ultimate 29. 12. 2026 (ešte so starou titulkou), čakáme na dojmy.
- Cartridge s tromi verziami v ue2emu 29. 12. 2026: 10 prípadov (turbo, REU, voľba do oboch strán, 3D bez turba, nič nestlačené) na PAL aj NTSC, návrat na prvú obrazovku zo všetkých titulkov a pretekov, celý pohár na otáčavej mape.
  Staršia verzia s dvomi hrami na skutočnom Ultimate 29. 12. 2026: REU našla hneď, turbo po 4,4 s a 3D sa spustilo (ešte verzia, ktorá štartovala sama).

## Ďalej
- Disketa: vyskúšať na Ultimate. Možné neskôr: nahrávanie po dvoch bitoch naraz (2D asi za 11 až 13 s, odhad), zmenšená verzia 3D pre obyčajný C64 bez cartridge (asi 16 až 17 obrázkov za sekundu, odhad).
- 3D na obyčajnom C64: vyskúšať na Ultimate viac súperov naraz a riadky za cieľom; návrh: pohyb na ceste (jemné pruhy, nie skákajúce bodky), najprv ako video. Viac ako štyri veci v obraze naraz už idú: sprite multiplexer (tvoj nápad).
- Vyskúšať cartridge na Ultimate: raz s turbom a REU, raz bez nich.
- Doladiť obťažnosť súperov v 2D podľa hrania.
- Tretí režim „otáčavá mapa" (pôvodne „3D s REU bez turba", tvoj nápad pre C64 s Ultimate II+). Ukážka na PC je hotová (`rails/`, vyrobí ju `python3 rails/scene.py`) a má obe možnosti:
  „koľajnice" (711 pohľadov pozdĺž trate, 5,9 MB, s horizontom, jazdí sa len dopredu a do strán) a „otočná mapa" (tvoj nápad: celý ostrov zo 64 uhlov, voľná jazda, bez horizontu).
  Mapa ako bitmapa zaberie 8,0 MB, zo znakov s dvoma sadami a rastrom 2,4 MB. **Zjednodušený ostrov so štyrmi farbami a jednou sadou znakov pre všetky uhly (tvoj nápad)** má pri 128 uhloch 1,6 MB, pri 32 len 0,4 MB,
  a otočiť sa dá v každom obrázku, 50-krát za sekundu (odhad). To je najlepší kandidát pre C64.
  Prvý pokus na C64 je hotový (`turn/`, jedno vznášadlo, bez súperov a zvuku, 1 MHz), v dvoch verziách (merané v ue2emu a VICE 29. 12. 2026):
  - **z REU**: 50 obrázkov za sekundu (NTSC 60), zatiaľ jedna trať. Štyri trate by zbalené mali asi 0,9 MB, na 512 KB cartridge by sa zmestili len s 32 uhlami. Nahrávanie trate 44 s, s turbom Ultimate 64 5,5 s.
  - **z RAM bez REU** (tvoj nápad): 25 obrázkov za sekundu (NTSC 28 až 29), hrany skoro rovnako pekné, všetky štyri trate sú už v jednej 128 KB cartridge a nahrajú sa asi za 3 s. Beží na každom C64.
  Podrobnosti sú v `docs/turn.md`.
  **Celá hra z RAM je hotová** (tvoje želanie „postaviť všetko na RAM, aj súperov"; `spin/`, cartridge `build/spin.crt`, 29. 12. 2026): sedem súperov, boxy, strely, míny, štít, drift, skok, zvuk, titulka, výsledky, pohár, štyri trate, malá mapka.
  Beží na každom C64 bez REU: 25 obrázkov za sekundu na PAL, asi 28 na NTSC, s turbom Ultimate 64 rovno 50, na NTSC 60 (merané v emulátoroch). Podrobnosti sú v `docs/spin.md`.
  - **Plynulejšie otáčanie** (tvoja otázka, 30. 12. 2026): 256 uhlov namiesto 64, krok 1,4° namiesto 5,6°, stále z RAM a bez REU. Otáčanie je asi trikrát rovnomernejšie, pamäte to berie menej než predtým.
  - Opravené: panel pod mapou asi raz za sto obrázkov poskočil o riadok hore. Na 1000 obrázkoch už nie (ue2emu, PAL aj NTSC, s turbom aj bez). Drží aj vtedy, keď sa prerušenie omešká (nový test `spin/test_panel.py`, VICE).
  - Treba ju vyskúšať na Ultimate a povedať, či je obťažnosť dobrá.
  - Rozhodnuté: v spoločnej cartridge je ako tretia možnosť, predvolené ostáva 2D zhora.
