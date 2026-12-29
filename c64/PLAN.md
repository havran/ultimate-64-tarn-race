# TARN RACE pre obyčajný C64 – plán

## Hotové
- Preteky zhora na obyčajnom C64 (1 MHz, bez REU): 50 obrázkov za sekundu, plynulý posun do všetkých strán, PAL aj NTSC.
- Štyri trate z 3D verzie, sedem súperov, drift s odmenou, skok, strkanie, boxy so zbraňami, míny, štít, strely, zrýchľovacie polia a rampy.
- Titulka ako v 3D verzii: hory s logom, štyri mapky vedľa seba, voľba „1 RACE" alebo „THE CUP", najlepšie kolo na každej trati. Tabuľka výsledkov, pohár s bodmi.
- Cartridge `build/tarn-race.crt` s oboma hrami: pri štarte hľadá 64 MHz a REU. Nájde oboje = 3D, inak 2D. Dá sa vybrať aj joystickom; ak 3D nejde, napíše, čo treba zapnúť.
- Opravené (našiel test vo VICE): box v poslednom riadku prepisoval časovač a hra po čase spadla.

## Skúšané
- 2D verzia ako PRG spustená na skutočnom Ultimate 29. 12. 2026 (ešte so starou titulkou), čakáme na dojmy.
- Cartridge v ue2emu: všetkých 6 kombinácií turba, REU a ručnej voľby, PAL aj NTSC. Vo VICE spustí 2D. Na skutočnom Ultimate ešte nie.

## Ďalej
- Vyskúšať cartridge na Ultimate: raz s turbom a REU, raz bez nich.
- Doladiť obťažnosť súperov v 2D podľa hrania.
- Rozhodnúť, kam to dať na GitHub: do repozitára 3D verzie alebo samostatne.
