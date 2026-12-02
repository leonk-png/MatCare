# Country and language coverage decision

Decision date: 2 December 2026

## Launch scope

MatCare's first supported market is **Kenya**. The language targets are
**English and Kiswahili**, matching the app's current locale options; full
translation review and accessibility QA remain launch work. The app may be
available to install elsewhere, but it must not imply that country-specific
emergency resources or curated care listings are available outside Kenya.

| Area | Kenya | Other countries |
|---|---|---|
| App language | English and Kiswahili selectable | Same app languages; translations still need release QA |
| Emergency numbers | Kenya-specific shortcuts are explicitly labeled as Kenya numbers and linked to official sources; no location-based country detection is used | No country-specific data is reviewed; users are told to use local emergency services, while Kenya shortcuts remain visibly labeled as Kenya-specific |
| Care search | Live OpenStreetMap-based results where the upstream service has coverage; a limited Kenya offline directory | Live OpenStreetMap-based results may appear, but are not a MatCare-verified directory and depend on third-party coverage |
| Curated facilities | Kenya entries only; code labels these entries MatCare-verified as of 1 November 2026. This pass did not independently recheck each facility's contact, address, services, or operating status | No curated listings |

For a Kenya facility audit, cross-check each curated record against the [Kenya National Health Facility Registry](https://nhfr.dha.go.ke/), the Digital Health Agency's official facility registry. Check operational status, official name, location, and licensed services; separately confirm public contact details with each facility. The registry is a validation source, not a claim that this app is integrated with it.

The location search can be used outside Kenya, but this is a data-source
capability, not a country support commitment. OpenStreetMap-based listings may
be incomplete, stale, or absent. Emergency and maternity care availability
must be confirmed with the provider or local authorities.

## Kenya emergency source review

On 2 December 2026, the official Kenya National Police Service's 2026 handbook
was checked for police emergency numbers 999, 112, and 911. The Ministry of
Health's National Ambulance Dispatch Centre notice was checked for the 922
SHA Lifeline. The in-app links point to those official source pages. This is a
source-page review; MatCare has not called the numbers or tested dispatch
availability. No live change feed or accountable recurring reviewer is
configured.

Sources:

- [National Police Service 2026 handbook](https://www.nationalpolice.go.ke/sites/default/files/2026-11/NPS%20Handbook_2026_Email_Complete.pdf)
- [Ministry of Health: National Ambulance Dispatch Centre / SHA 922 Lifeline](https://health.go.ke/index.php/president-ruto-launches-national-ambulance-dispatch-centre-strengthen-emergency-care-nationwide)

## Country expansion gate

Do not add a country to the supported list until an accountable local reviewer
has documented all of the following:

1. Official emergency call and text numbers, service scope, source links, and
   source review date. Never infer emergency numbers from a language, SIM, IP,
   or device locale.
2. Care-directory sources, coverage limits, data freshness, reporting/contact
   paths, and local verification for each MatCare-curated facility.
3. App and emergency-screen translations reviewed by a fluent speaker, plus
   date, address, phone, and accessibility checks for the locale.
4. Local privacy, health-product, store, and support requirements reviewed by
   the owner and qualified advisers.
5. An owner and recurring cadence for rechecking emergency contacts and care
   listings, including an incident path for incorrect data.

Suggested next market for assessment: Uganda, because Kiswahili and English
are already present in the app. It is **not supported yet**: its emergency
resources and care listings need independent local verification before any
country-specific content is enabled.
