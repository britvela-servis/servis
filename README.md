# Britvela servis – servisni nalozi

- **servis.britvela.hr** – aplikacija za osoblje (prijava e-mailom i lozinkom)
- **servis.britvela.hr/status.html** – kupci provjeravaju status (broj naloga + šifra ili QR kod s naloga)

## Postavljanje (jednom)

### 1. Supabase (baza)
1. Na supabase.com otvoriti račun i novi projekt (regija **Frankfurt**).
2. **SQL Editor → New query** → zalijepiti cijeli `supabase.sql` → **Run**.
3. **Authentication → Sign In / Providers → Email**: isključiti *Allow new users to sign up*.
4. **Authentication → Users → Add user**: za svakog kolegu e-mail + lozinka (uključiti *Auto confirm*).
5. **Table Editor → osoblje → Insert row**: upisati iste e-mail adrese (samo one smiju vidjeti naloge).
6. **Project Settings → API**: kopirati *Project URL* i *anon public* ključ u `config.js`.
   **service_role** ključ nikad ne ide u ovaj repozitorij.

### 2. Domena
Kod registrara domene britvela.hr dodati DNS zapis:

| Tip | Naziv | Vrijednost |
| --- | --- | --- |
| CNAME | servis | IME-RACUNA.github.io (GitHub račun Britvele) |

Zatim u GitHubu: **Settings → Pages** → Source *Deploy from a branch*, grana `main`, mapa `/ (root)`; Custom domain `servis.britvela.hr`; uključiti *Enforce HTTPS* kad postane dostupno.

## Tijek rada
1. Zaprimanje stroja → **Novi nalog** → *Spremi* → **Zaprimanje – 3 lista**: vlasnik (šifra + QR), interni (ostaje u radnji), serviser (ide uz stroj).
2. Serviser rukom piše nalaz, dijelove i cijenu servisa. Dijelovi: cijena iz kase **s PDV-om**; servis (rad) **bez PDV-a** – PDV se dodaje samo na servis.
3. Upisati to u nalog, status *Spreman za preuzeti* (ili *Servis neisplativ* / *Nemoguće popraviti*) → **Za vlasnika (PDF)** s obračunom i PDV-om.
4. Kod preuzimanja upisati datum *Preuzeto* (gumb *Danas*) – nalog prelazi u Preuzete.

Ležarina se računa od datuma obavijesti kupcu (rok i iznos u *Postavkama*).
