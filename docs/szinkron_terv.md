# Fineva: online szinkronizálás, átállási terv

Állapot: az 1–7. szakasz kész. A szerver üzemel, a bejelentkezés és a feltöltés a valódi szerverrel is működik. Androidon is működik a szinkron. Windowson, valamint ütközéssel a valódi szerveren még nincs igazolva. Készült: 2026-12-29.
Alap: Supabase + PowerSync, a `flutter_learning` projektben kipróbálva.

## 1. Cél és alapelv

A Fineva szinkron nélkül is teljes értékű, helyi app marad. Az online szinkronizálás **fizetős kiegészítő szolgáltatás**:

- **Előfizetés nélkül** nincs fiók, nincs bejelentkezés, a pénzügyi adatokból semmi nem hagyja el a készüléket. Az app minden más funkciója működik.
- **Előfizetéssel** a szinkron folyamatosan, a háttérben működik, mint a `flutter_learning` próbában: a módosítás azonnal helyben mentődik, és ha van net, magától feltöltődik. A másik eszköz változásai maguktól megjelennek.
- **Offline** az app teljes értékűen használható, a módosítások a kapcsolat visszatérésekor mennek fel.
- **Lejárat vagy lemondás után** a szinkron leáll, a helyi adatok minden eszközön megmaradnak.

Az árfolyamok letöltése ettől független, előfizetés nélkül is működik. Oda csak dátumok és pénznemkódok mennek.

### Első lépés: teszt üzem

Először **fizetés és előfizetés nélkül** készül el, egy egyszerű kapcsolóval, napi használatú kipróbálásra:

- Beállítások → Adatok → **„Online szinkronizálás (teszt)”**, alapból kikapcsolva. Az első bekapcsolás bejelentkezést kér, és mentést készít.
- **Ki:** szünetel, a kapcsolat megszűnik. A készülék tovább gyűjti a módosításait.
- **Be:** onnan folytatja, ahol abbahagyta. Napi ki-be kapcsolásnál így semmi nem vész el, és választani sem kell.
- Külön gomb: „Leválasztás a szerverről”, ez a végleges kikapcsolás (7. pont).
- A 6. pont (előfizetés) csak a sikeres teszt után készül el, de a szerver szerkezete már most alkalmas rá.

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

**A próba eredménye** (`flutter_learning/test/raw_tables_test.dart`, helyi álszerverrel, Linuxon):

| Kérdés | Eredmény |
|---|---|
| Kikapcsolva gyűlik-e feltöltési sor | nem |
| Meglévő adatok feltöltése bekapcsoláskor | jó, a szülő sorok mennek előbb |
| Kaszkádolt törlés, kategória törlése | felmegy, a törléssel egy tranzakcióban |
| Csak helyi oszlop (sorszám) | nem megy fel, a letöltés nem írja felül |
| Gyermek sor a szülője előtt érkezik | jó |
| Árva sor a szerveren | **az egész letöltés megáll**, amíg ki nem javítják |
| Letöltési token nélkül | a helyi sorok megmaradnak, de **a feltöltés tovább megy** |
| Végleges kikapcsolás, törlés, újra bekapcsolás | a kikapcsolva törölt sor **visszajön** a szerverről |
| Ugyanaz a befizetés két offline eszközön, új azonosítókkal | **duplán könyvel** (300 a 150 helyett) |
| Ugyanez rögzített azonosítóval | jó (150) |
| `VACUUM INTO` mentés, `user_version` | működik, szabadon használható |

Nem fedte le: Android és Windows, valamint a feltöltés egy tranzakcióban a valódi szerveren.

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

A `_giveNewBuiltIns` minden induláskor pótolja a hiányzó kategóriákat. Két eszközön ez kettőzött kategóriákat adna. A fenti azonosítók ezt megoldják. A szerveren a beszúrás (`PUT`) nem írhat felül meglévő kategóriát, különben egy később frissített eszköz visszaállítaná az átnevezettet.

### 3.3 Bevételi nyilvántartás sorszáma

A `record_number` számított érték, a `renumber` írja. Csak helyi oszlop lesz, nem szinkronizáljuk, és minden letöltés után újraszámoljuk.

### 3.4 Sorrend

Hét lekérdezés rendez `id` szerint, ami UUID-val véletlenszerű lenne. Új `created_at` oszlop van (egész szám, mikroszekundum 1970 óta, a szerveren `bigint`), döntetlennél az `id`. Az átalakított sorokban a régi `id` áll benne, így azok minden új sor elé kerülnek, a régi sorrendben.

### 3.5 Árfolyamok

A letöltött MNB- és EKB-árfolyam nyilvános adat, minden eszköz maga tölti le, nem szinkronizáljuk. A **kézzel beírt** árfolyamok külön, szinkronizált táblába kerülnek (`manual_rates`). Ezek azonosítója pénznemből és napból készül, tehát **minden fióknál ugyanaz**: a szerveren az elsődleges kulcs az `owner_id` és az `id` együtt.

### 3.6 Együtt érvényes szabályok

Két külön-külön helyes módosítás együtt lehet hibás: két részbefizetés összege meghaladja a számlát, vagy lezárt számlára kerül tétel. Letöltés után ellenőrzés kell, amely jelzi ezeket.

## 4. Adatbázis

### 4.1 Új helyi séma

A sémát az `AppSchema` (`lib/data/datasource/app_schema.dart`) tartalmazza, 21-es verziótól.

- Minden `id` és `..._id` oszlop szöveges UUID.
- `created_at` minden szinkronizált táblában.
- A már nem használt oszlopok kimaradnak (`initial_balance`, `entries.exchange_rate`, `paid_date`, `paid_amount`).
- Az összegek egészek maradnak a legkisebb egységben, a szerveren `bigint` típussal.

### 4.2 A meglévő adatok átalakítása

A táblák helyben nem építhetők át biztonságosan, mert a törlésük kaszkádolna. Ezért új fájl készül (`fineva_data.db`), az első indításkor:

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
- A táblák közvetlenül nem írhatók és nem olvashatók: írni csak az `upload_changes` és a `resolve_conflict` függvény tud, olvasni a PowerSync.
- A szerver nem kaszkádol törléskor. Az eszköz minden törölt sort feltölt; ha marad rá hivatkozó sor, az a másik eszközé, és ütközés lesz belőle. Kivétel a kategória: a tétel kategória nélkül marad.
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

**Döntés: a felhasználó választ.** Verziószám nem kell: az eszköz minden módosítással elküldi a sor korábbi állapotát is. Ha a szerveren már más áll, a szerver a tranzakcióból semmit nem alkalmaz, hanem a `sync_conflicts` táblába teszi, és visszaadja a saját sorait. Az app megmutatja a két változatot. A választott módosítást helyben, teljes sorokként menti, és az a szokásos úton megy fel; a `resolve_conflict` ezután csak leveszi a listáról. (Az „enyém” ága oszloponként írna, így a nettó és az áfa két változatból jöhetne, ezért az app nem használja.) Ha mindkét eszköz ugyanarra módosított, az nem ütközés.

Az ütközés után a PowerSync magától visszaállítja a szerver sorait az eszközön, a következő letöltéssel (`test/sync_test.dart`).

### 5.3 Elutasított módosítás

A próbaprojekt a véglegesen elutasított módosítást eldobja. Itt ez nem elfogadható: a szerver ezt is a `sync_conflicts` táblába teszi (`refused`), és bekerül egy „Nem szinkronizált módosítások” listába, és az app jelzi.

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
- **Feltöltés:** a feltöltő függvény is ellenőrzi az előfizetést. (A próba igazolta: a letöltési token hiánya a feltöltést nem állítja meg.) A táblák közvetlenül nem írhatók, különben megkerülhető lenne.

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

Ha ugyanaz a felhasználó mindkét oldalon megvan (leválasztás vagy visszaállítás után), csak a szerver adatai választhatók: a két változat keveredne. A helyi mentés megmarad.

Új eszközön a bevezető első oldaláról is be lehet jelentkezni (`Már használom a Finevát egy másik eszközön`).

**Kikapcsolás:** a helyi adat marad, a kapcsolat megszűnik, a triggerek és a feltöltési sor törlődnek. A lejárat ettől eltér, lásd 6.2. Külön lehetőség a szerveren tárolt adatok törlése.

**Másik fiók:** az előző fiók adatai és fel nem töltött módosításai nem kerülhetnek át.

**Mentés és visszaállítás:** a mentésből kimarad a PowerSync belső állapota. Visszaállításkor a szinkron kikapcsol, különben a régi mentés felülírná a szervert. Újbóli bekapcsoláskor a fenti táblázat érvényes.

## 8. Szakaszok

A 2–4. szakasz a döntésed szerint egyben készült el, a `main` ágon.

| # | Szakasz | Méret | Szerver kell? |
|---|---|---|---|
| 0 | A `material_ui` átállás commitja. **Kész** | kicsi | nem |
| 1 | Raw tables próba a `flutter_learning`-ben. **Kész** Linuxon, álszerverrel | közepes | nem |
| 2 | Rögzített azonosítók: mentés helyben módosítással (3.1), `created_at`, sorrend. **Kész** | közepes | nem |
| 3 | UUID a modellekben, az adatrétegben és az oldalakon; adatátalakító (4.2). **Kész** | nagy | nem |
| 4 | Adatréteg átültetése a PowerSync adatbázisára, hálózat nélkül; mentés és visszaállítás. **Kész** Linuxon | nagy | nem |
| 5 | Szerver: séma, jogosultságok, feltöltő függvény, szinkronszabályok. **Kész**, a teszt projekt üzemel | közepes | igen |
| 6 | Bejelentkezés, **teszt kapcsoló**, folyamatos szinkron, állapotjelző. **Kész**, Linuxon és Androidon a valódi szerverrel is működik; Windows hátravan | nagy | igen |
| 7 | Ütközések és elutasított módosítások kezelése, ellenőrzés letöltés után, nyitott űrlap védelme. **Kész**, álszerverrel tesztelve | közepes | igen |
| – | **Napi használat teszt üzemben**, több eszközön | | igen |
| 8 | Előfizetés és fizetés (6. pont), csak a sikeres teszt után | nagy | igen |
| 9 | Kiadás előkészítése (10. pont) | közepes | igen |

A 0–4. szakasz szerver és költség nélkül elvégezhető. **A 4. után az app ugyanazt tudja, mint most**, és itt meg lehet állni.

A 3. szakasz mérete: az `int` azonosítók 21 fájlban szerepelnek, a tesztekben kb. 140 helyen.

### Az 5. szakasz üzembe helyezése

1. Új Supabase projekt a Finevának, EU régióban. A tanulóprojekttől külön.
2. SQL Editor: `supabase/schema.sql`, majd `supabase/powersync.sql`. A jelszót csak a szerkesztőben írd át, a fájlba ne mentsd.
3. Authentication: e-mailes bejelentkezés bekapcsolva. A saját tesztfiókod létrehozása után az új regisztráció tiltása, mert most minden bejelentkezett fiók szinkronizálhat.
4. Új PowerSync példány az EU-ban, a `powersync_role` felhasználóval, Supabase hitelesítéssel.
5. Sync Streams: a `supabase/sync-config.yaml` tartalma, validálás, deploy.
6. Az appba a Project URL, a publishable key és a PowerSync URL kell. Ezek nyilvánosak. `secret` vagy `service_role` kulcs nem kerülhet az appba.

## 9. Tesztelés

- A teljes tesztsor minden szakasz végén átmegy.
- Átalakító: minden korábbi sémaverzióról, és a 6 tesztfelhasználóval. Az adóeredmények, tételek, egyenlegek és sorszámok a régi és az új kóddal megegyeztek (2026-12-29).
- Előfizetés nélkül automatikus teszt ellenőrzi, hogy nincs kapcsolat a szinkronszerverrel, és nem gyűlik feltöltési sor.
- Lejárat: a szinkron leáll, és **egyetlen helyi sor sem tűnik el**. Előfizetés nélkül a szerver a módosított appot is elutasítja.
- Két eszköz, offline: ugyanaz a számla, törlés és módosítás, két részbefizetés, átvezetés, új kategória.
- Feltöltés közbeni megszakadás, lejárt munkamenet, fiókváltás.
- Szerver: `flutter test tool/server_test.dart` (Podman kell hozzá) eldobható PostgreSQL-lel, két valódi app-adatbázissal mint eszközzel.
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
| A raw tables gondot okoz Androidon vagy Windowson | a próbateszt és az app futtatása ott is, az 5. szakasz előtt |
| Hiba a teszt üzemben, valódi adatokkal | automatikus helyi mentés naponta, amíg a teszt kapcsoló be van kapcsolva |
| Az app és a szerver sémája eltér | előbb a szerver bővül, a régi app verziója kompatibilis marad; minimális appverzió ellenőrzése |
| Szolgáltató megszűnése, áremelés | a helyi adatbázis a teljes adat, a szinkron kikapcsolható |

## 12. Döntések

**Eldőlt (2026-12-29):**
- A szinkron fizetős kiegészítő lesz, és előfizetéssel folyamatosan működik.
- Előbb teszt jelleggel készül el, egyszerű ki-be kapcsolóval, napi használatra.
- Ütközésnél a felhasználó választ (5.2).
- Bejelentkezés: e-mail és jelszó.

**Nyitott, a 8. szakasz előtt kell:**

1. **Lejárat után** mennyi ideig maradjon meg a szerveren az adat? (javaslat: 90 nap)
2. **Hol árulod** az appot: Google Play, Microsoft Store, saját weboldal?
3. **Ár,** havi vagy éves előfizetés, legyen-e próbaidőszak?
