# TARN RACE – plán

## Hotové (prototyp jazdy)
- Celá obrazovka 320 x 200, podlaha 320 x 110 so 16 farbami, plynulé oblúky, 25 obrázkov za sekundu (NTSC 30).
- Jedna trať: 3 kolá, odpočet, časy, najlepšie kolo, zrýchľovacie polia, rampy, skratka skokom cez lagúnu.
- Šmyk s tromi stupňami odmeny, hop, zrýchlenie, sneh a voda spomaľujú. Zvuk motora, šmyku a pípanie.

- Prví traja súperi (červený rýchly na rovinkách, tyrkysový, fialový rád naráža), poradie 1 až 4, strkanie sa, vedúci trochu spomalí a posledný zrýchli.
- Drift: fire so smerom do strany začne drift hneď, bez výskoku; fire bez smeru je výskok.
- Predmety z boxov: strela, mína, štít, zrýchlenie. Použitie: páka hore alebo druhé tlačidlo. Súperi ich používajú tiež.
- Upozornenie na zlý smer; po 2 sekundách vo vode návrat na trať; ľavý okraj hôr už nebliká.
- Hra teraz potrebuje zapnuté REU.
- Súperi vyskúšaní na skutočnom Ultimate (PAL, 28. 12. 2026), predmety ešte nie.
- Dvaja hráči na rozdelenej obrazovke (nad sebou), k tomu dvaja súperi. V menu páka hore alebo dole vyberá 1 alebo 2 hráčov, fire spustí hru. RUN/STOP + RESTORE = späť do menu. Hráč 1 má joystick v porte 2, hráč 2 v porte 1.
  Každý má svoje kolá, časy, poradie, predmety a drift. PAL 25 obrázkov za sekundu, NTSC 30 (ue2emu). Dva riadky dole v každom obrázku sú čierne: oddeľujú obrázky od seba aj od textu.

- Zrýchlené kreslenie (ue2emu, PAL): jeden hráč 26 -> 21 ms, dvaja hráči 36 -> 24,5 ms zo 40. Kvalita rovnaká, okraje cesty majú 12 smerov namiesto 13. Vyskúšané na skutočnom Ultimate, vyzerá dobre.
- Štyri trate, v menu páka vľavo alebo vpravo: Lagoon Loop (3,7 km), Night Crossing (4,0 km, noc, cesta sa križuje sama so sebou), The Furnace (5,0 km, púšť), The Long Thaw (5,5 km, západ slnka).
  Každá má svoje farby a svoj rekord kola (do vypnutia). Trate sú zbalené v programe a pri štarte idú do REU.
- Úvodná obrazovka: logo, štyri mapky tratí vo svojich farbách, po vybranej jazdia štyri bodky; pod nimi vznášadlá pre jedného a dvoch hráčov. Ešte neskúšané na skutočnom Ultimate.
- Uvoľnené miesto: v pamäti asi 1,1 KB (7 druhov podlahy z 3 dlaždíc namiesto 7), súbor je zbalený z 46 na 24 KB a pri štarte sa sám rozbalí. Disk ani cartridge preto netreba.

- Osem vznášadiel: sedem súperov, každý inej farby, s inou rýchlosťou, miestom v poli a predmetom; štartujeme poslední. Súperi držia okolo nás: slabší jazdec má stále spoločnosť, dobrý môže vyhrať, v poslednom kole sa dá utiecť.
- Podľa nezávislého konzultanta: po zásahu sa rýchlejšie rozbehneme a 2 sekundy máme štít, strelu a mínu sa dá preskočiť, boxy sa rýchlo vracajú, prvý nedostane strelu, krátke drifty za sebou už nie sú najrýchlejšie, kolo sa počíta aj po skratke.
- Okolie trate: šípky pred ostrými zákrutami, vlajky pri cieli a na každej trati tri vlastné veci (kryštály, snehuliaci a bóje; lampy, majáky a zábrany; skaly, komíny a rúry; kryhy, plutvy a stĺpiky). Sú pevné: náraz spomalí a odstrčí, dajú sa preskočiť.
- Výsledky: hneď po cieli je na mieste oblohy tabuľka ôsmich vznášadiel (farba, meno, čas, o koľko neskôr), súperi do nej postupne dobiehajú. Pod ňou preteky idú ďalej a naše vznášadlo sa riadi samo. Dole: o koľko sme boli pred niekým alebo za niekým, rekord kola.
  Fire = znova, vpravo = ďalšia trať, dole = menu. Pri dvoch hráčoch je tam, kto vyhral a o koľko.
- Súperi majú mená podľa farieb: Cinder (červený), Brine (modrozelený), Thistle (fialový), Sulphur (žltý), Basalt (tmavý), Coral (ružový), Glacier (ľadový).
- Druhá prehliadka konzultanta, opravené: kolo platí len po celej trati (dalo sa vyhrať otočením v polovici), tabuľka nezmizne, keď ešte zatáčaš, zrýchlenie druhého hráča pri náraze platí tiež, strely v boxoch podľa vlastného poradia,
  medzera medzi obrazmi je čierna aj pri opakovaní, za skratkou cez lagúnu nič nestojí, pípnutie varuje už len pred strelou.
- Nové: súperi sa mierne prispôsobia tvojmu umiestneniu; zrýchlenie na štarte treba trafiť (fire tesne pred GO); jazda v závese dá krátke zrýchlenie; nápis LAST LAP; kto sa 5 sekúnd nedostane k ďalšiemu bodu trate, toho hra vráti na cestu.

- Pohár cez štyri trate: v úvode vľavo od prvej (alebo vpravo od poslednej) trate, svietia všetky štyri mapky. Body 10, 8, 6, 5, 4, 3, 2, 1. Po každých pretekoch fire ukáže tabuľku bodov, ďalší fire spustí nasledujúcu trať.
  Pred ďalším štartom sa ukáže, koho treba poraziť a o koľko bodov. Páka dole v tabuľkách pohára nič nerobí (body by zmizli), von sa ide cez RUN/STOP + RESTORE.
  Po štvrtej: kto vyhral pohár, naše miesto a pre prvých troch soška (zlatá, strieborná, bronzová). Ide aj pre dvoch hráčov. Najvyšší počet bodov je v úvode (do vypnutia).

- Vyrovnaní súperi (tvoja pripomienka z hrania na Ultimate): všetci siedmi majú takmer rovnakú základnú rýchlosť (170 až 174, ty máš na ceste 168 a k tomu drifty), takže neutečie jeden. Kto ide vpredu, má najnižšiu rýchlosť, zozadu v poslednom kole doťahujú.
  Od začiatku sú o kúsok rýchlejší a dobiehajú dvakrát silnejšie, lebo si vyhrával o 3 až 6 sekúnd. Robot, ktorý jazdí ako ty (kolo na prvej trati 23,76 s), na prvých dvoch tratiach vyhral 3 zo 4 pretekov, o 0,4 až 1,3 s. Ty na Ultimate: výhra, prehra o 2 s, prehra o 0,78 s a výhra o 0,40 s.
  V boxoch nájde každý všetko rovnako často (dvaja mali vždy zrýchlenie), v poslednom závode pohára už nikto nedostane najvyššiu rýchlosť navyše a kto je ako rýchly, sa žrebuje pred každými pretekmi.
- V menu po RUN/STOP + RESTORE už nehučí motor.
- Medzi tabuľkou výsledkov a obrazom sú dva čierne riadky.
- Drift sa skončí aj vtedy, keď sa páka vráti do stredu (predtým len pustením fire, na joysticku to pôsobilo zaseknuto). Vznášadlo už občas neskočí samo. V drifte zatáča o 12 % pomalšie.
- Keď vyhráš, všetci súperi v ďalších pretekoch o kúsok zrýchlia (najviac 4-krát po sebe), po 2. až 5. mieste sa vracajú späť a po 6. až 8. trochu spomalia.
- Verejné repo na GitHube: havran/ultimate-64-tarn-race, licencia MIT.  Vydania: 1.0.0 (3D), 1.1.0 (30. 12. 2026: cartridge so všetkými tromi verziami a samotná 3D verzia ako PRG), 1.1.1 (30. 12. 2026: opravy oboch 2D verzií, 3D je rovnaká), 1.2.0 (30. 12. 2026: mená a trvalé rekordy vo všetkých troch verziách), 1.3.0 (31. 12. 2026: 3D aj na obyčajnom C64, cartridge so štyrmi verziami, 512 KB), 1.4.0 (31. 12. 2026: k tomu disketa D64 s tromi verziami, cartridge a PRG sú rovnaké ako v 1.3.0), 1.4.1 (31. 12. 2026: súperi v 3D pre obyčajný C64 sa hýbu plynulo), 1.5.0 (31. 12. 2026: tam až osem súperov naraz, čistejšie ohyby v diaľke, nič nebliká).
- `CHANGELOG.md` (tvoj nápad, 31. 12. 2026): čo pribudlo v ktorom vydaní. V `README.md` je jednoducho vysvetlené, ktorý súbor si vybrať a prečo 3D pre obyčajný C64 potrebuje cartridge.
- **Mená a uložené rekordy** (tvoj nápad, 30. 12. 2026; zatiaľ len 3D verzia, ešte nevydané):
  - Pri prvom štarte sa hra opýta na meno: joystickom alebo na klávesnici, najviac 8 písmen, fire bez mena = hráš ako doteraz. Pod tým je upozornenie, že pri aktualizácii firmvéru netreba dovoliť formátovanie flash disku.
  - Kláves N v titulke: kto jazdí. Najviac šesť mien, hosť a nový hráč, pri každom najlepšie kolo na každej trati a najviac bodov v pohári; rekordy sú žlté. INST/DEL dvakrát meno aj s rekordmi vymaže. Pri dvoch hráčoch sa vyberá dvakrát.
  - Meno je v titulke, v tabuľkách, pri rekorde kola a v pohári („BOB IS AHEAD OF ANNA"). Súperi si pamätajú, ako rýchlo majú jazdiť proti komu.
  - Uložené je to v pamäti Ultimate, v súbore `/Flash/tarnrace.sav`. Ukladá sa len pri novom rekorde alebo mene: pri tabuľke po pretekoch, v titulke, nikdy počas jazdy. Vyžaduje zapnuté Command Interface; bez neho sa hrá normálne, len po vypnutí všetko zabudne.
  - Vyskúšané v ue2emu na PAL aj NTSC: vypnutie a zapnutie, pohár dvoch hráčov, mazanie, RUN/STOP + RESTORE uprostred pretekov, hra bez Command Interface. Skutočný Ultimate ešte nie.
- Pohár: ďalšie preteky sa spustia len na fire a body vydržia aspoň 1,5 sekundy (v 2D verziách tiež), aby ich nepreskočil fire z jazdy (tvoja pripomienka).
- Čistý štart: do titulky je tma, nápis o čakaní na 64 MHz sa ukáže len vtedy, keď turbo naozaj chýba (od vydania 1.1.0). Z cartridge sa RUN/STOP + RESTORE vráti na výber verzie.
- C64 verzie (2D zhora, 2D s otáčavou mapou) a cartridge so všetkými tromi sú v priečinku `c64/`, plán k nim je v `c64/PLAN.md`.

## Ďalej
1. Skúsiť na skutočnom Ultimate: celý pohár, vyrovnaní súperi, medzera pod tabuľkou.
2. **Rebríček na internete, C64Cade** (tvoj nápad, 30. 12. 2026). Mená a rekordy sú hotové (hore), toto ešte nie:
   - Ich [doplnok](https://www.c64cade.com) si číta pamäť Ultimate asi raz za sekundu, hra nič neposiela, meno dáva účet hráča. Do [c64-cheevos](https://github.com/hayesmaker/c64-cheevos) (MIT) treba pridať triedu našej hry; štyri trate a pohár = päť variantov.
     U nás: 16 bajtov na pevnej adrese, rovnakej vo všetkých verziách (značka, verzia hry, stav, trať, miesto, čas, najlepšie kolo, body, počítadlo pretekov). Ich rebríčky sú na body, preto body = o koľko si bol rýchlejší ako 5 minút, v stotinách sekundy.
     Čítanie 16 bajtov raz za sekundu dalo v 3D verzii 1 oneskorený riadok na 20 čítaní, PAL aj NTSC (ue2emu); na skutočnom Ultimate treba vyskúšať.
   - Skóre ide vždy na účet prihlásený v prehliadači, preto preteky dvoch hráčov naraz neposielať.
   - Mená a rekordy sú už aj v oboch 2D verziách (`c64/PLAN.md`). Obyčajný C64 bez Ultimate by ich mohol mať na diskete v mechanike 8.
3. Hudba. V súbore je na to asi 3 KB (od 30. 12. 2026), v pamäti asi 60 bajtov (zriedkavé veci idú do REU).
