# Fineva: online szinkronizálás, átállási terv

Állapot: terv, kód még nem készült belőle. Készült: 2026-12-29.
Alap: Supabase + PowerSync, a `flutter_learning` projektben kipróbálva.

## 1. Cél és alapelv

A Fineva szinkron nélkül is teljes értékű, helyi app marad. Az online szinkronizálás **fizetős kiegészítő szolgáltatás**:

- **Előfizetés nélkül** nincs fiók, nincs bejelentkezés, a pénzügyi adatokból semmi nem hagyja el a készüléket. Az app minden más funkciója működik.
- **Előfizetéssel** a szinkron folyamatosan, a háttérben működik, mint a `flutter_learning` próbában: a módosítás azonnal helyben mentődik, és ha van net, magától feltöltődik. A másik eszköz változásai maguktól megjelennek.
- **Offline** az app teljes értékűen használható, a módosítások a kapcsolat visszatérésekor mennek fel.
- **Lejárat vagy lemondás után** a szinkron leáll, a helyi adatok minden eszközön megmaradnak.

Az árfolyamok letöltése ettől független, előfizetés nélkül is működik. Oda csak dátumok és pénznemkódok mennek.

## 2. A fő műszaki döntés: valódi táblák („raw tables”)

A PowerSync alapmódja nézeteket használ, idegen kulcsok nélkül. A próbaprojekt is így készült. A Finevához a [raw tables](https://docs.powersync.com/client-sdks/advanced/raw-tables) módot javaslom, amely valódi SQLite-táblákkal dolgozik:

| | Alapmód (nézetek) | Raw tables |
|---|---|---|
| Idegen kulcs, kaszkádolt törlés | nincs, kódban kell megírni | marad |
| `CHECK`, `UNIQUE` feltételek | nincs | marad |
| Mostani SQL-lekérdezések | nagyrészt jók | jók |
| Kikapcsolt szinkron | külön helyi táblák, bekapcsoláskor másolás | nincsenek triggerek, tehát nem gyűlik feltöltési sor |
| Séma frissítése | automatikus | a mi feladatunk (most is az) |

A bekapcsolás itt három triggert jelent táblánként, a kikapcsolás ezek törlését.

Következmények:
- Az idegen kulcsoknak `DEFERRABLE INITIALLY DEFERRED` módúnak kell lenniük, mert a letöltött sorok sorrendje nem garantált.
- A szervernek kell garantálnia, hogy ne legyen árva sor, különben a letöltés a készüléken elakad. Ezért a szerveren is kellenek az idegen kulcsok.
- Ezt a módot a próbaprojekt nem fedte le, ezért az 1. szakasz egy újabb, rövid próba.

Drift nem kell hozzá: a mostani adatréteg kézzel írt SQL-je megtartható.

## 3. Amit a mostani kód miatt meg kell oldani

Ezek szinkron nélkül jól működnek, két eszközzel viszont hibás adatot adnának.

### 3.1 Dupla könyvelés (a legfontosabb)

`_saveInvoice` minden mentéskor törli a számla könyvelt tételeit, és újakat szúr be. Ha két eszközön offline módosítják ugyanazt a számlát, mindkettő új tételeket hoz létre, és a befizetés **kétszer szerepel az egyenlegben és az adóban**. Ugyanez igaz a `saveTransfer` két oldalára.

Megoldás: rögzített, kiszámítható azonosítók (UUID v5), és törlés helyett helyben módosítás.

| Sor | Azonosító alapja |
|---|---|
| Befizetés tétele | befizetés azonosítója + `net` vagy `vat` |
| Átvezetés oldala | átvezetés azonosítója + `from` vagy `to` |
| Adóhónap (`tax_months`) | felhasználó + év + hónap |
| Beépített kategória | felhasználó + `system_key` |
| Kiadott kategória (`given_categories`) | felhasználó + `key` |

A tételek kapnak egy `payment_id` oszlopot is, hogy a befizetés törlésével a tételei is eltűnjenek.

### 3.2 Beépített kategóriák

A `_giveNewBuiltIns` minden induláskor pótolja a hiányzó kategóriákat. Két eszközön ez kettőzött kategóriákat adna. A fenti azonosítók ezt megoldják.

### 3.3 Bevételi nyilvántartás sorszáma

A `record_number` számított érték, a `renumber` írja. Csak helyi oszlop lesz, nem szinkronizáljuk, és minden letöltés után újraszámoljuk.

### 3.4 Sorrend

Hét lekérdezés rendez `id` szerint, ami UUID-val véletlenszerű lenne. Új `created_at` oszlop kell, döntetlennél az `id`. Az átalakításkor a régi `id` sorrendjéből kap értéket, így a mostani sorrend és a sorszámok nem változnak.

### 3.5 Árfolyamok

A letöltött MNB- és EKB-árfolyam nyilvános adat, minden eszköz maga tölti le, nem szinkronizáljuk. A **kézzel beírt** árfolyamok külön, szinkronizált táblába kerülnek (`manual_rates`).

### 3.6 Együtt érvényes szabályok

Két külön-külön helyes módosítás együtt lehet hibás: két részbefizetés összege meghaladja a számlát, vagy lezárt számlára kerül tétel. Letöltés után ellenőrzés kell, amely jelzi ezeket.

## 4. Adatbázis

### 4.1 Új helyi séma

- Minden `id` és `..._id` oszlop szöveges UUID.
- `created_at` minden szinkronizált táblában.
- A már nem használt oszlopok kimaradnak (`initial_balance`, `entries.exchange_rate`, `paid_date`, `paid_amount`).
- Az összegek egészek maradnak a legkisebb egységben, a szerveren `bigint` típussal.

### 4.2 A meglévő adatok átalakítása

A táblák helyben nem építhetők át biztonságosan, mert a törlésük kaszkádolna. Ezért új fájl készül:

1. A régi `fineva.db` felhozása a 20-as sémára, a mostani lépésekkel. Ezek változatlanul megmaradnak.
2. Új adatbázisfájl létrehozása az új sémával.
3. Másolás egy tranzakcióban: régi `id` → új UUID megfeleltetés, minden hivatkozás átírásával.
4. Ellenőrzés: sorok száma táblánként, számlák egyenlege, idegen kulcsok, bevételi sorszámok.
5. Csak hibátlan eredménynél vált át az app. A régi fájl biztonsági másolatként megmarad.

A kiválasztott felhasználó mentett azonosítóját (`SharedPreferences`, most `int`) is át kell írni. A régi mentésfájlok visszaállítása ugyanezen az átalakítón megy át.

### 4.3 Szerver (Supabase, EU régió)

- Szinkronizált táblák: `profiles`, `accounts`, `categories`, `given_categories`, `entries`, `transfers`, `invoices`, `invoice_payments`, `assets`, `tax_months`, `manual_rates`.
- Minden táblában `owner_id uuid default auth.uid()`, erre épül a jogosultság (RLS) és a szinkronszabály. Egy fiókhoz több Fineva-felhasználó tartozhat.
- Idegen kulcsok az `owner_id`-vel együtt, így idegen sorra nem lehet hivatkozni.
- `updated_at` és `version` oszlop, szerveroldali triggerrel.
- Külön Supabase projekt és PowerSync példány a teszthez és az éleshez, a mostani tanulóprojekttől függetlenül.

## 5. Szinkron működése

### 5.1 Feltöltés egy tranzakcióban

A próbában használt feltöltés soronként küld, és félbeszakadhat: egy átvezetésnek csak az egyik oldala érne fel. A Finevánál egy mentés összes sora **egyszerre** érvényesül vagy egyszerre utasítódik el, [Edge Functionnel](https://docs.powersync.com/handling-writes/write-path/supabase-edge-function) vagy Postgres-függvénnyel.

### 5.2 Ütközések

Mezőnkénti összefésülés pénzügyi sornál veszélyes: a nettó az egyik, az áfa a másik eszközről jöhetne.

| Adat | Javasolt szabály |
|---|---|
| Kategória, számla neve, profil | mezőnként, a később feltöltött marad |
| Számla (invoice), befizetés, tétel, átvezetés, eszköz, adóhónap | **egész sorként**, verzióellenőrzéssel |

Ha a feltöltött sor elavult verzióra épül, a szerver nem írja felül a másikat, hanem az ütközést egy listára teszi. Az app megmutatja a két változatot, és a felhasználó választ.

### 5.3 Elutasított módosítás

A próbaprojekt a véglegesen elutasított módosítást eldobja. Itt ez nem elfogadható: bekerül egy „Nem szinkronizált módosítások” listába, és az app jelzi.

### 5.4 Folyamatos működés

- Az app indulásakor, érvényes előfizetéssel, magától kapcsolódik.
- Letöltött változás után: sorszámok újraszámolása, ellenőrzés (3.6), a képernyők frissítése. Most csak a saját mentések után töltődik újra az állapot.
- **Nyitott űrlap:** ha a szerkesztett számla közben a másik eszközön megváltozik, az app mentés előtt szól.
- Állapotjelző: szinkronizálva, folyamatban, offline, hiba, valamint a fel nem töltött módosítások száma.

## 6. Előfizetés

### 6.1 Ki szinkronizálhat

Az előfizetést a **szerver** ellenőrzi, az app csak megjeleníti. Az appban lévő kapcsoló megkerülhető lenne.

- `subscriptions` tábla: fiók, állapot, lejárat, vásárlás forrása. Csak a szerver írhatja, a felhasználó a sajátját olvashatja.
- **Letöltés:** a PowerSynchez külön, rövid életű tokent ad egy szerverfüggvény, kizárólag érvényes előfizetéssel. (A próbában a Supabase saját tokenje volt, azt minden bejelentkezett felhasználó megkapja.)
- **Feltöltés:** a feltöltő függvény is ellenőrzi az előfizetést. A táblák közvetlenül nem írhatók, különben megkerülhető lenne.

**Fontos:** az előfizetést nem szabad a szinkronszabályokban szűrni. Ott a lejárat úgy hatna, mintha a sorok megszűntek volna, és a PowerSync **a készülékről is törölné az adatokat**. A token megtagadása csak a kapcsolatot szünteti meg.

### 6.2 Lejárat

1. Türelmi idő (javaslat: 7 nap), hogy egy sikertelen kártyaterhelés ne állítsa le azonnal.
2. A szinkron leáll, az app helyi módban megy tovább, és ezt jelzi.
3. A szerveren tárolt adat meghatározott ideig megmarad (javaslat: 90 nap), utána előzetes értesítéssel törlődik.
4. Amíg a szerveren megvan az adat, a készülék tovább gyűjti a módosításait. Újbóli előfizetéskor onnan folytatja, ahol abbahagyta, választani nem kell.
5. A szerveres adat törlése után a gyűjtés is leáll. Egy későbbi előfizetés üres szerverrel indul, a teljes helyi adat feltöltésével.

### 6.3 Fizetés

Az értékesítési csatornától függ:

| Csatorna | Fizetés |
|---|---|
| Google Play | digitális szolgáltatásnál jellemzően a Play saját fizetési rendszere kell, jutalékkal |
| Microsoft Store | a Store fizetési rendszere vagy saját megoldás |
| Saját weboldal | fizetési szolgáltató (pl. Stripe), számlázás és áfa a te feladatod |

A bolti szabályokat és jutalékokat a megvalósítás előtt a hivatalos oldalakon ellenőrizni kell. Az előfizetés a **fiókhoz** tartozik, nem a készülékhez: amit Androidon vettek meg, annak Windowson is működnie kell.

Az első változathoz elég, ha az előfizetést **te kapcsolod be kézzel** a Supabase-ben. Így a szolgáltatás pár ügyféllel kipróbálható, mielőtt a fizetés elkészül.

## 7. Be- és kikapcsolás

**Bekapcsolás:** előfizetés és tájékoztató → bejelentkezés → automatikus helyi mentés → irány meghatározása:

| Szerver | Készülék | Teendő |
|---|---|---|
| üres | van adat | feltöltés |
| van adat | üres | letöltés |
| van adat | van adat | a felhasználó dönt: a szerver adatai kerülnek ide (a helyiekről mentés marad), vagy mindkettő megmarad külön felhasználóként |

Automatikus összefésülés nincs, mert kettőzött számlákat adna.

**Kikapcsolás:** a helyi adat marad, a kapcsolat megszűnik, a triggerek és a feltöltési sor törlődnek. A lejárat ettől eltér, lásd 6.2. Külön lehetőség a szerveren tárolt adatok törlése.

**Másik fiók:** az előző fiók adatai és fel nem töltött módosításai nem kerülhetnek át.

**Mentés és visszaállítás:** a mentésből kimarad a PowerSync belső állapota. Visszaállításkor a szinkron kikapcsol, különben a régi mentés felülírná a szervert. Újbóli bekapcsoláskor a fenti táblázat érvényes.

## 8. Szakaszok

Minden szakasz végén működő app van, és a következő csak a jóváhagyásod után indul.

| # | Szakasz | Méret | Szerver kell? |
|---|---|---|---|
| 0 | A `material_ui` átállás commitja | kicsi | nem |
| 1 | Raw tables próba a `flutter_learning`-ben: idegen kulcs, kaszkád, be- és kikapcsolás, feltöltés egy tranzakcióban; Android és Windows is | közepes | a mostani teszt |
| 2 | Rögzített azonosítók előkészítése: mentés helyben módosítással (3.1), `created_at`, sorrend | közepes | nem |
| 3 | UUID a modellekben, az adatrétegben és az oldalakon; adatátalakító (4.2) | nagy | nem |
| 4 | Adatréteg átültetése a PowerSync adatbázisára, hálózat nélkül; mentés és visszaállítás | nagy | nem |
| 5 | Szerver: séma, jogosultságok, feltöltő függvény, szinkronszabályok | közepes | igen |
| 6 | Bejelentkezés, be- és kikapcsolás, folyamatos szinkron, állapotjelző; előfizetés kézi engedélyezéssel (6.1, 6.2) | nagy | igen |
| 7 | Ütközések és elutasított módosítások kezelése | közepes | igen |
| 8 | Fizetés és automatikus előfizetés-kezelés (6.3) | nagy | igen |
| 9 | Kiadás előkészítése (10. pont) | közepes | igen |

A 0–4. szakasz szerver és költség nélkül elvégezhető. **A 4. után az app ugyanazt tudja, mint most**, és itt meg lehet állni.

A 3. szakasz mérete: az `int` azonosítók 21 fájlban szerepelnek, a tesztekben kb. 140 helyen.

## 9. Tesztelés

- A meglévő 236 teszt minden szakasz végén átmegy.
- Átalakító: minden korábbi sémaverzióról, és a 6 tesztfelhasználóval. Az adóeredményeknek előtte és utána egyezniük kell (`FINEVA_RESULTS`).
- Előfizetés nélkül automatikus teszt ellenőrzi, hogy nincs kapcsolat a szinkronszerverrel, és nem gyűlik feltöltési sor.
- Lejárat: a szinkron leáll, és **egyetlen helyi sor sem tűnik el**. Előfizetés nélkül a szerver a módosított appot is elutasítja.
- Két eszköz, offline: ugyanaz a számla, törlés és módosítás, két részbefizetés, átvezetés, új kategória.
- Feltöltés közbeni megszakadás, lejárt munkamenet, fiókváltás.
- Jogosultság: két fiók nem látja és nem módosítja egymás sorait.

## 10. Kiadás előtt

- **Adatvédelem:** adóazonosítók és pénzügyi adatok kerülnek a felhőbe, te leszel az adatkezelő. Kell adatkezelési tájékoztató és adatfeldolgozói szerződés a Supabase-zel és a PowerSynckel. Ezt érdemes jogásszal átnézetni.
- **Fizetős szolgáltatás:** általános szerződési feltételek, lemondás, elállás, számlázás.
- **Fióktörlés:** az appban és weben is elérhetően, a szerveren tárolt adatokkal együtt.
- **Regisztráció:** e-mail-megerősítés, elfelejtett jelszó.
- **Hozzáférés:** a Supabase projekt kezelője technikailag olvashatja az adatokat. Ezt a tájékoztatóban le kell írni. Végponttól végpontig titkosítás lehetséges, de a szerver akkor nem tud ellenőrizni; ez a terv nem tartalmazza.
- **Android:** az alkalmazásazonosító most `com.example.fineva`, ezzel nem lehet kiadni.

**Költség** (hivatalos árlapok, 2026-12-29):

| | Ingyenes | Éles |
|---|---|---|
| [Supabase](https://supabase.com/pricing) | egy hét inaktivitás után leáll | 25 USD/hótól |
| [PowerSync](https://www.powersync.com/pricing) | egy hét inaktivitás után leáll, havi 2 GB, 50 egyidejű kliens | 49 USD/hótól |

Ez kb. havi 74 USD fix költség. Ennyi jut egy előfizetőre, bolti jutalék, áfa és többlethasználat nélkül:

| Előfizetők | USD / fő / hó |
|---|---|
| 10 | 7,40 |
| 50 | 1,48 |
| 100 | 0,74 |

A PowerSync saját szerveren is futtatható, ez a fix költséget csökkentheti, de üzemeltetni kell.

## 11. Kockázatok

| Kockázat | Kezelés |
|---|---|
| Adatvesztés az átalakításkor | új fájl, ellenőrzés, a régi megmarad |
| Dupla könyvelés | rögzített azonosítók, célzott teszt |
| Lejáratkor eltűnő helyi adatok | az előfizetés a tokennél dől el, nem a szinkronszabályban; külön teszt |
| Kevés előfizető, veszteséges szolgáltatás | indulás kézi engedélyezéssel, pár ügyféllel |
| A raw tables nem válik be | az 1. szakasz kideríti, mielőtt a Finevához nyúlunk; tartalék az alapmód külön helyi táblákkal |
| Az app és a szerver sémája eltér | előbb a szerver bővül, a régi app verziója kompatibilis marad; minimális appverzió ellenőrzése |
| Szolgáltató megszűnése, áremelés | a helyi adatbázis a teljes adat, a szinkron kikapcsolható |

## 12. Döntések

**Eldőlt (2026-12-29):** a szinkron fizetős kiegészítő, és előfizetéssel folyamatosan működik.

**Nyitott, az 5. szakasz előtt kell:**

1. **Ütközésnél** a felhasználó válasszon (javasolt), vagy maradjon mindig a később feltöltött?
2. **Bejelentkezés:** elég az e-mail és jelszó, vagy Google-fiók is kell?
3. **Lejárat után** mennyi ideig maradjon meg a szerveren az adat? (javaslat: 90 nap)

**Nyitott, a 8. szakasz előtt kell:**

4. **Hol árulod** az appot: Google Play, Microsoft Store, saját weboldal?
5. **Ár,** havi vagy éves előfizetés, legyen-e próbaidőszak?

Az 1–4. szakaszhoz egyik válasz sem szükséges.
