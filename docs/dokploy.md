# IceHRM i Dokploy med eksisterende MySQL

Dette oppsettet bruker de ferdigbygde frontend-filene og Composer-avhengighetene
som følger med prosjektet. Ingen ekstra MySQL-container opprettes.

## Opprett Compose-tjenesten

1. Deploy MySQL-tjenesten i Dokploy først. Databasen må være tom ved installasjon.
2. Push Dokploy-filene til Git-repositoryet og branchen Dokploy henter fra.
   Hvis filene leveres som en PR, må PR-en merges eller Dokploy settes til PR-branchen
   før deploy. Ellers får du «Compose file not found».
3. Opprett en **Docker Compose**-tjeneste i Dokploy, med Git-repositoryet som kilde.
   Bruk Compose-modus, ikke Stack. En innlimt YAML alene inneholder ikke kildekoden
   og filene som Docker-bygget trenger.
4. Sett Compose Path til `./docker-compose.dokploy.yaml`.
5. Bruk det eksisterende eksterne nettverket `dokploy-network`.
   MySQL må være tilgjengelig på samme nettverk. Ikke aktiver Isolated Deployments
   uten å ordne tilkobling til den eksterne databasen separat.
6. Under **Domains**, legg til ønsket domene med tjeneste **icehrm**,
   Container Port **8080**, Path **/** og HTTPS. Ingen host-port må publiseres.
7. Deploy Compose-tjenesten.

## Installer én gang

Åpne `https://DITT-DOMENE/app/`. Du blir sendt til installasjonsveiviseren.
Bruk verdiene fra MySQL-tjenestens **Internal Credentials**:

| Felt | Verdi |
| --- | --- |
| Database host | `icehrmdb-1fquw8` (kontroller mot Internal Host i Dokploy) |
| Database name | `icehrm` |
| Database user | `icehrm` |
| Database password | Passordet for brukeren `icehrm`, ikke root-passordet |
| Base URL | `https://DITT-DOMENE/` med avsluttende skråstrek |
| Log path, hvis feltet vises | `/var/www/html/app/data/icehrm.log` |

Velg administratorens e-postadresse og passord i veiviseren.
Installasjonen oppretter tabeller og grunndata. Ikke importer SQL i tillegg.
Databasepassordet angis i veiviseren, ikke i Compose-filen eller Git.

`app/config.php` peker til `app/data/config.php` i det permanente volumet.
Konfigurasjon og opplastinger overlever derfor redeploy. Worker starter cron
hvert minutt etter at installasjonen har skrevet konfigurasjonen.

## Drift og verifikasjon

- Kontroller `/app/health.php`, innlogging, filopplasting og worker-loggene.
  Healthcheck bekrefter PHP/webserver; den tester ikke databasen.
- Sjekk at innlogging og opplastede filer fortsatt fungerer etter redeploy.
- Ta backup av både MySQL-databasen og Compose-volumet `app_data`.
  Volumet inneholder også databasepassordet i konfigurasjonen.
- Behold samme Compose-prosjekt og volum ved oppdatering. Ikke bruk sletting
  av volumer ved redeploy.
- Programoppdateringer og utvidelser installert i containerens øvrige filsystem
  forsvinner ved redeploy. Legg varige kodeoppdateringer i kildekoden og bygg på nytt.

Lokalt kan Compose-filen kontrolleres uten databasepassord:

```sh
docker compose -f docker-compose.dokploy.yaml config --quiet
docker compose -f docker-compose.dokploy.yaml build
```

Nettverket og databaseverten ovenfor finnes på Dokploy-serveren; lokal oppstart
krever et tilsvarende nettverk og en tilgjengelig testdatabase.

## Kontroller utført lokalt

Compose og shell-syntaks, Docker-bygg, Nginx/PHP-FPM-konfigurasjon, healthcheck
og installasjon mot en separat MySQL 8.0-testdatabase er kontrollert.
Innloggingssiden svarte HTTP 200 etter utskifting av containeren med samme volum,
API-et avviste uautentiserte kall med HTTP 401, og cron fullførte i worker-imaget.
Hadolint fant ingen feil og én advarsel: Alpine-pakker er ikke låst til eksakt
pakkeversjon. Dette er bevisst for å få oppdateringer fra Alpine 3.22 ved nybygg.

Testinstallasjonen avdekket også eksisterende feil i enkelte IceHRM-migreringer
(blant annet for lange migreringsfilnavn, duplikate kolonner og manglende `Job`-tabell).
Compose-oppsettet retter ikke disse applikasjonsfeilene. Kontroller migreringsloggen
`app/data/icehrm.log` og de HR-funksjonene dere vil bruke før produksjonssetting.
