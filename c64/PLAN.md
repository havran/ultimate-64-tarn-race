# TARN RACE pre obyčajný C64 – plán

## Hotové
- Preteky zhora na obyčajnom C64 (1 MHz, bez REU): 50 obrázkov za sekundu, plynulý posun do všetkých strán, PAL aj NTSC.
- Štyri trate z 3D verzie, sedem súperov, drift s odmenou, skok, strkanie, boxy so zbraňami, míny, štít, strely, zrýchľovacie polia a rampy.
- Titulka ako v 3D verzii: hory s logom, štyri mapky vedľa seba, voľba „1 RACE" alebo „THE CUP", najlepšie kolo na každej trati. Tabuľka výsledkov, pohár s bodmi.
- Cartridge `build/tarn-race.crt` s oboma hrami: pri štarte hľadá 64 MHz a REU. Nájde oboje = predvolí 3D, inak 2D. Nič sa nespustí samo, vyberá sa vždy joystickom a fire (tvoje želanie); ak 3D nejde, napíše, čo treba zapnúť.
- Výber 2D/3D, hľadanie hardvéru aj čakanie sú na jednej prvej obrazovke (tvoje želanie). Po výbere 3D je krátko tma a potom hneď titulka, druhé čakanie už nie je vidno.
- Opravené (našiel test vo VICE): box v poslednom riadku prepisoval časovač a hra po čase spadla.
- Opravené (našiel test pohára v ue2emu, NTSC): keď niečo zdržalo prerušenie na začiatku obrazu, hra mohla zamrznúť. Teraz je zlý najviac jeden obrázok.

## Skúšané
- 2D verzia ako PRG spustená na skutočnom Ultimate 29. 12. 2026 (ešte so starou titulkou), čakáme na dojmy.
- Cartridge v ue2emu: 8 prípadov (turbo, REU, ručná voľba, nič nestlačené), PAL aj NTSC. Vo VICE spustí 2D. Na skutočnom Ultimate 29. 12. 2026: REU našla hneď, turbo po 4,4 s a 3D sa spustilo (ešte verzia, ktorá štartovala sama).

## Ďalej
- Vyskúšať cartridge na Ultimate: raz s turbom a REU, raz bez nich.
- Doladiť obťažnosť súperov v 2D podľa hrania.
- Rozhodnúť, kam to dať na GitHub: do repozitára 3D verzie alebo samostatne.
