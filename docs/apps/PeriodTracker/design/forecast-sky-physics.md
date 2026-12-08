# ForecastSky physical reference

Status: research synthesis for engineer review, 2026-12-09. Source reports: six research notes (sunny sky, red sky, rain, lightning, clouds and wind, solar position and colour). Product rules: [ui-spec.md](../ui-spec.md) and [iphone-forecast.md](iphone-forecast.md).

## 1. Purpose and scope

This document is the physical reference for the `ForecastSky` scenes. It records, for each scene, the physical model, its parameters with units and ranges, the sources, a confidence rating, and what is still unverified. It maps each physical parameter to the current Swift name and file, with the current value and a proposed value. Each Swift value is marked as physics or art direction.

Principle: this document does not change the approved palettes, the weather mapping, or the fixed 06:00 and 18:00 day/night rule. Proposals in section 3 are candidates. Nothing here is implemented, and each open product decision in section 4 stays pending until the engineer decides. Where a proposal would alter approved behaviour, the spec change is listed as a decision, not made.

Physical terms used below: "pt" is a point in the app's layout coordinates; the scale from points to metres is undecided (section 4.3).

## 2. Scenes

### 2.1 Sunny (clear day sky, sun disc, bloom, glints, ghosts)

Confidence for team consensus: 6/10. Reason: the Perez, Bruneton and NASA values were read at source; the Hosek-Wilkie coefficients, the Neckel and Labs limb-darkening fit, the Bird and Riordan Rayleigh form and the lens-ghost citation were not.

**Physical model.** A clear-sky radiance model (Perez or Hosek-Wilkie, or Bruneton's precomputed scattering) is not implemented; the app has no sky-radiance evaluator. The physical content that applies to the sunny scene is: the solar disc's angular size, the glare falloff around a bright source, and lens-ghost geometry along the optical axis.

**Parameters**

| Parameter | Value and range | Units | Status |
|---|---|---|---|
| Solar apparent diameter (mean) | 1919″ (0.5331°); 1952″ max, 1887″ min over the year | arcsec | Verified (NASA fact sheet) |
| Solar angular radius | about 0.2667° (16′) | degrees | Verified (NASA, almanac) |
| Nominal solar radius | 695,700 km | km | Verified (IAU 2015 B3, exact) |
| Bruneton sun angular radius | 0.00935/2 rad (about 0.2679°) | rad | Verified in demo.cc; agrees with NASA within 0.6% |
| Glare veiling luminance | L_veil = k · E_eye / θ², k about 10 | dimensionless | Medium; k depends on age and pigmentation; valid 0.1° to 100° |
| Rayleigh coefficient (Bruneton) | 1.24062e-6 · λ⁻⁴ with λ in µm; gives 5.8e-6, 13.5e-6, 33.1e-6 per m at 680, 550, 440 nm | m⁻¹ | High for values; Medium for the µm unit reading (inferred from arithmetic) |
| Rayleigh scale height | 8000 m | m | Bruneton demo |
| Mie aerosol (Bruneton, Angström α = 0) | β = 5.328e-3 (optical depth, all λ); scale height 1200 m; single-scattering albedo 0.9; phase g = 0.8 | — | High for values; Medium for the Ångström reading (inferred) |
| Mie sea-level scattering (derived) | about 4.0e-6 per m | m⁻¹ | Medium (derived from the Bruneton set, not quoted) |
| Ground albedo (Bruneton) | 0.1 | — | Bruneton demo |
| Planet radii (Bruneton) | 6360 km bottom, 6420 km top | km | Bruneton demo |
| Perez all-sites table, 8 clearness bins | F1 and F2 are three-term functions per bin (table in source) | — | Medium-High; table not used by the app |
| Hosek-Wilkie inputs | turbidity 1 to 10; ground albedo; solar elevation (examples 0.25° to 48°) | — | High for inputs; coefficients UNVERIFIED |
| Limb darkening, visible continuum, linear u | about 0.6 | — | **UNVERIFIED** (no source; Neckel and Labs P5 table not read) |

**Sources**

| Source | Used for | Status |
|---|---|---|
| Perez, Ineichen, Seals, Michalsky, Mathewson (1990), Solar Energy 44(5). Table via pvlib `_get_perez_coefficients`, key `allsitescomposite1990`, https://raw.githubusercontent.com/pvlib/pvlib-python/main/pvlib/irradiance.py | Perez table | Medium-High (one retrieved implementation) |
| Perez, Seals, Michalsky (1993), Solar Energy 50(3), pp. 235–245, Eqn. 1 (per Radiance source comment) | Luminance form | Form Medium; A to E tables **UNVERIFIED** |
| Bruneton and Neyret (2008), EGSR, HAL inria-00288758; demo.cc, https://raw.githubusercontent.com/ebruneton/precomputed_atmospheric_scattering/master/atmosphere/demo/demo.cc | Reference constants | High for values |
| Bruneton (2017), IEEE TVCG 23(12), model comparison | Comparison | **UNVERIFIED**, not read |
| NASA Sun fact sheet, https://nssdc.gsfc.nasa.gov/planetary/factsheet/sunfact.html | Angular diameter, volumetric radius | High |
| Mamajek et al., IAU 2015 Resolution B3, arXiv:1510.07674 (abstract) | Nominal radius | High |
| Hosek and Wilkie (2012), ACM TOG 31(4), SIGGRAPH 2012; https://cgg.mff.cuni.cz/projects/SkylightModelling/ | Citation and inputs | High; coefficient equations **UNVERIFIED** (Blender source partly read, data header not) |
| Preetham, Shirley, Smits (1999), SIGGRAPH | Turbidity fit (coefficients from memory) | **UNVERIFIED**, not fetched |
| Neckel and Labs (1994), Solar Physics 153, 91–114, DOI 10.1007/BF00712494 | Limb darkening | Citation only; P5 coefficients not read |
| CIE 146:2002 glare, https://cie.co.at/publications/cie-collection-glare-2002 | Glare form, k | Medium (from search snippet) |
| Spencer, Shirley, Zimmerman, Greenberg (1995), SIGGRAPH, "Physically-based glare effects" | Bloom kernel | **UNVERIFIED**, not fetched |
| Hullin, Eisemann, Lensch, Hanika (2011), SIGGRAPH, "Physically-based real-time lens flare rendering" | Ghost geometry | Geometry argument Medium; citation **UNVERIFIED**, not fetched |
| Scratchapixel, Rayleigh and Mie text values | Compared against Bruneton | Text values agree with Bruneton (Rayleigh); Mie text value rejected (section 5). URL not recorded in the source report |
| WCAG 2.x relative-luminance definition | Legibility cap formula | High (not physics) |

**Mapping to the implementation.** See section 3.1.

### 2.2 Red sky (late phase, day and night)

Confidence for team consensus: 6/10. Reason: the air-mass and Rayleigh values were confirmed by two forms. The 1966 Kasten constants, Bird and Riordan, aerosol and ozone coefficients were not.

**Physical model.** The red-sun code has no physical model. Colours are fixed palette constants, and brightness is an alpha multiplier on the disc. A direct-beam transmittance model (Beer-Lambert through air mass) can set the disc colour above the horizon. Afterglow and sky colour need a scattering sky model, which is outside this scene's evidence.

**Physical model equations**
- Beer-Lambert: T(λ) = exp(−m · τ_total(λ)), with τ_total = τR + τa + τO3.
- Air mass (Kasten and Young 1989): m(z) = 1 / (cos z + 0.50572 · (96.07995° − z)^(−1.6364)), z the zenith angle in degrees, valid to 90.83°.
- Rayleigh optical depth (Bucholtz form): τ(λ) = A · λ^−(B + Cλ + D/λ), λ in µm.
  - 0.2 to 0.5 µm: A = 6.50362e-3, B = 3.55212, C = 1.35579, D = 0.11563.
  - Above 0.5 µm: A = 8.64627e-3, B = 3.99668, C = 1.10298e-3, D = 2.71393e-2.
  - Agrees with Hansen and Travis form τR = 0.008569 λ^−4 (1 + 0.0113 λ^−2 + 0.00013 λ^−4) to within 0.2% at 0.45 to 0.70 µm.

**Parameters**

| Parameter | Value and range | Units | Status |
|---|---|---|---|
| Zenith angle z | 0 to 90.83 | degrees | Model range |
| Air mass m | 1.99 at z = 60°; 8.84 at 84°; 19.43 at 88°; 37.92 at 90° (recomputed); about 38 at horizon (secondary) | — | High (form and horizon value) |
| Rayleigh optical depth τR (550 nm) | 0.0972 (Bucholtz Table 4 gives 0.09721 for the 1962 US Standard) | — | High |
| Rayleigh-only transmittance at m = 37.92 | T(450 nm) = 2.3e-4; T(700 nm) = 0.250 | — | High (arithmetic) |
| Aerosol optical depth τ550 | candidate 0.05 to 0.2 (clean to moderately hazy) | — | **UNVERIFIED** |
| Ångström exponent α | 1.3 (assumed) | — | **UNVERIFIED** |
| Ozone column | 250 to 400 DU (typical) | DU | **UNVERIFIED**; Chappuis band about 500 to 650 nm, peak near 600 nm (textbook) |
| Twilight depression | sunrise and sunset −0.833°; civil −6°; nautical −12°; astronomical −18° | degrees | High (USNO and NWS conventions) |

**Sources**

| Source | Used for | Status |
|---|---|---|
| Kasten and Young (1989), Applied Optics 28(22), pp. 4735–4738, https://opg.optica.org/abstract.cfm?URI=ao-28-22-4735 | Air mass | Formula via secondary quote (PVEducation, https://www.pveducation.org/pvcdrom/properties-of-sunlight/air-mass); equation number and full text **UNVERIFIED** (paywalled) |
| Rozenberg (1966), Twilight: A Study in Atmospheric Optics, Plenum | Alternative air mass, m = 1/(cos z + 0.025 exp(−11 cos z)) | Secondary only; horizon value 40 |
| Kasten (1966), Archiv für Meteorologie, Geophysik und Bioklimatologie | Earlier air-mass constants | **UNVERIFIED**, not used |
| Bucholtz (1995), Applied Optics 34(15), pp. 2765–2773, DOI 10.1364/AO.34.002765 | Rayleigh constants (Tables 3 and 5) | Constants VERIFIED from table excerpt; equations paywalled |
| Hansen and Travis (1974), quoted by Teillet (1990), Applied Optics 29(33) | Rayleigh form | Verified via secondary attribution |
| Bird and Riordan (1986), J. Climate Applied Meteorology 25(1), pp. 87–97 (SPECTRAL2) | Alternative Rayleigh form | **UNVERIFIED** (AMS page returned 403; OCR-only form 1/(115.6406 λ⁴ − 1.3366 λ²)) |
| Aerosol Ångström and ozone references (CIE ozone reference, Bass and Paur 1985, AERONET) | τ550, α, ozone | **UNVERIFIED** |

### 2.3 Rain

Confidence for team consensus: 7/10. Reason: the Marshall-Palmer constants and the terminal-speed bins were read from primary or open text. The 3 mm and 5 mm fall speeds, the splash values and the intensity mapping were not.

**Physical model.** Marshall-Palmer drop-size distribution with terminal speed from the drop-size bins, quadratic drag for fall speed, and streak length from exposure time. Koschmieder's law gives visibility from extinction. The app has no optical term.

**Equations**
- Drop-size distribution: N(D) = N0 · exp(−Λ D), D in mm, N in m⁻³ mm⁻¹.
- Drag relaxation: dv/dt = g (1 − (v/v_t)²).
- Streak length on image: l = v · T.
- Koschmieder: V = −ln(ε) / β. With ε = 0.02, V = 3.912/β; with ε = 0.05, V = 2.996/β.
- Extinction from the distribution (geometric optics, Q_ext = 2): β = π N0 / Λ³ (after unit conversion).
- Wind-induced slant: tan θ = v_h / v_t.

**Parameters**

| Parameter | Value and range | Units | Status |
|---|---|---|---|
| N0 | 8000 (= 0.08 cm⁻⁴), constant for any rain rate | m⁻³ mm⁻¹ | Verified (Marshall and Palmer 1948) |
| Λ | 4.1 · R^−0.21, R the rain rate; 4.74 at 0.5 mm/h, 4.10 at 1 mm/h, 2.68 at 7.6 mm/h, 1.80 at 50 mm/h | mm⁻¹ | Verified; equation numbers garbled in PDF text |
| Fit validity | falls short below about 1.5 mm; use 0.5 to 5 mm | mm | Verified (fit caveat); 0.5 to 5 mm range is a proposal |
| Mean drop size 1/Λ | 0.21 mm (0.5 mm/h) to 0.56 mm (50 mm/h) | mm | Derived |
| Total drop number N0/Λ | 1687 to 4437 | m⁻³ | Derived |
| Terminal speed, 0.6–0.8 mm bin | expected 2.5 to 3.3; measured 2.6 (MPS), 2.5 (2DVD) | m/s | Verified (Foote and du Toit 1969 bins, open 2DVD paper Table 1) |
| 0.8–1.0 mm | expected 3.3 to 4.0; measured 3.4 / 3.3 | m/s | Verified |
| 1.0–1.2 mm | expected 4.0 to 4.6; measured 4.2 / 4.1 | m/s | Verified |
| 1.2–1.4 mm | expected 4.6 to 5.2; measured 4.9 | m/s | Verified |
| 1.4–1.6 mm | expected 5.2 to 5.7; measured 5.4 | m/s | Verified |
| 1.6–1.8 mm | expected 5.7 to 6.1; measured 6.0 / 5.8 | m/s | Verified |
| 1.8–2.0 mm | expected 6.1 to 6.5; measured 6.5 / 6.3 | m/s | Verified |
| Terminal speed, 0.5 mm | 1.8 measured mean (verified); Atlas-type fit 2.0 | m/s | Measured verified; fit **UNVERIFIED** |
| Terminal speed, 3 mm and 5 mm | recalled about 8.1 and 9.1 | m/s | **UNVERIFIED** |
| Atlas et al. (1973) fit, v = 9.65 − 10.3 exp(−0.6 D) | agrees with verified 1 and 2 mm values | m/s | **UNVERIFIED** (recalled) |
| Garg and Nayar velocity law, v = 200 √a (a radius) | 3.16 m/s at 0.5 mm; overestimates small drops by about 75% | m/s | Text verified; units inferred (metres) |
| Gravity | 9.81 m/s² (about 27,800 pt/s² at 1 pt = 0.3528 mm) | m/s² | Standard |
| Relaxation time v_t/g | about 0.41 s (495 pt/s) to 0.75 s (900 pt/s) | s | Derived |
| Exposure time T | about 30 ms typical camera; a drop crosses a pixel in under 1.18 ms | s | Verified (Garg and Nayar) |
| Extinction β | 0.24 km⁻¹ (0.5 mm/h), 0.37 (1), 0.65 (2.5), 1.31 (7.6), 2.77 (25), 4.29 (50) | km⁻¹ | Derived; Medium-Low (not measured against rain visibility) |
| Visibility, ε = 0.02 | 16.6 km (0.5 mm/h) to 0.91 km (50 mm/h) | km | Derived |
| Rain-rate categories | light below 2.5 mm/h; moderate 2.5 to 7.6; heavy above 7.6; violent above 50 | mm/h | Medium for 2.5 and 7.6 (PacIOOS; AMS Glossary); 50 Low (single secondary) |
| Slant | tan θ = v_h / v_t; app slope 0.05 to 0.11 (2.9° to 6.3°) | — | High (form); wind values not sourced |

**Sources**

| Source | Used for | Status |
|---|---|---|
| Marshall and Palmer (1948), J. Meteorology 5(4), pp. 165–166, DOI 10.1175/1520-0469(1948)005<0165:TDORWS>2.0.CO;2; https://www.radartutorial.eu/15.weather/pubs/marshall-palmer-1948.pdf | N0, Λ | Verified from primary text; equation numbers **UNVERIFIED** |
| Laws and Parsons (1943), Trans. AGU 24, pp. 452–460 | Measured distributions | **UNVERIFIED**, not opened |
| Gunn and Kinzer (1949), J. Meteorology 6, pp. 243–248, DOI 10.1175/1520-0469(1949)006<0243:TTVOFF>2.0.CO;2 | Fall speeds | Primary table not opened; values via the 2DVD paper and Garg and Nayar |
| Foote and du Toit (1969), via open 2DVD study (Table 1, sea-level Huntsville column). URL not recorded in the source report | Fall-speed bins | Verified from paper text |
| Atlas, Srivastava, Sekhon (1973) | Fall-speed fit | **UNVERIFIED** (recalled) |
| Beard (1976), J. Atmos. Sci. 33(5), pp. 851–864, DOI 10.1175/1520-0469(1976)033<0851:TVASOC>2.0.CO;2 | Altitude correction | Existence verified; equations not read; sea-level values sufficient |
| Garg and Nayar (2007), "Vision and Rain," IJCV 75(1), pp. 3–27 | l = vT; velocity law; exposure | Text verified; volume and page numbers from memory |
| Koschmieder (1924) | Visibility law | Constant verified; primary **UNVERIFIED** (2% threshold secondary); WMO uses 0.05 (secondary, **UNVERIFIED**) |
| Garrett and Yuter (2014) | Cited by 2DVD paper | **UNVERIFIED**; not used |
| Splash, spray, bead values | App constants | No physical source (art direction, section 3.2) |

### 2.4 Thunderstorm (period night, lightning and strokes)

Confidence for team consensus: 6/10. Reason: the NWS return-stroke speed, the 30 s flash-to-bang rule and the flash rate were confirmed. The Berger 1975 medians and sigma come from a secondary excerpt. The CIGRE TB 549 parameters and the fractal value were not reached.

**Physical model.** Stepped leader descends in steps of about 50 m, then a return stroke of about one-third the speed of light traverses the channel in tens of microseconds. Peak current is log-normal per stroke (medians and sigma from one secondary excerpt). Published counts for negative ground flashes are 3 to 5 typical, with means of 2.7 to 3.7 depending on definition; the interstroke interval is about 60 ms (geometric mean, CIGRE). Thunder arrives after light, at c = 331.3 + 0.606 T m/s. The app has no thunder delay.

**Parameters**

| Parameter | Value and range | Units | Status |
|---|---|---|---|
| Speed of sound | c(T) = 331.3 + 0.606 T; exact 331.3 √(1 + T/273.15); c(20 °C) = 343.4; 319 to 355 for −20 to 40 °C | m/s | High (Wikipedia; several references) |
| Flash-to-bang safety rule | 30 s or less (about 10 km): go indoors; stay 30 min after last thunder | s | High (NWS; NOAA Fast Facts). Older NSSL 15 s superseded |
| Stepped leader step length | about 50 m (about 90% about 45 m) | m | Medium |
| Stepped leader pause | about 50 µs | s | Medium (NOAA, search excerpt) |
| Leader speed | 1.5e5 m/s (Britannica); mean 4.4e5 m/s over ten flashes, range 1.0e5 to 1.4e6 (Wikipedia, reference not identified) | m/s | Medium-Low; spread over one order of magnitude |
| Return-stroke speed | about 8.9e7 m/s (about 0.3 c; one-third c per Wikipedia) | m/s | Medium-High (NWS); Rakov and Uman table not read |
| Return-stroke rise | 1 to 10 µs to peak | s | **UNVERIFIED** (uncited Wikipedia) |
| Return-stroke decay | 50 to 200 µs | s | **UNVERIFIED** (uncited Wikipedia) |
| Individual stroke duration | about 60 to 70 µs | s | Low-Medium |
| First-stroke peak current | median 30 kA; natural-log sigma about 0.61 (log10 sigma 0.265) | kA | Medium (secondary excerpt; CIGRE TB 549 also about 30 kA) |
| Subsequent-stroke peak current | median 12 kA; same sigma | kA | Medium (one excerpt for sigma); first-stroke peak typically 2 to 3 times subsequent |
| Strokes per negative CG flash | CIGRE 3 to 5 typical; Poelman mean 3.67 (about one-third single-stroke); NLDN mean 2.7 excluding single-stroke | count | Medium; definitions differ (section 5) |
| Interstroke interval | geometric mean about 60 ms (CIGRE); 40 to 50 ms (Wikipedia, uncited) | ms | Medium |
| Flash duration | median 0.52 s; megaflashes over 5 s; longest 17.1 s | s | Medium (single secondary source) |
| Global flash rate | 44 ± 5 per second (about 1.4 billion per year); seasonal 35 to 55 per second; land-to-ocean about 10:1 | s⁻¹ | High for global value (Christian et al. 2003); Medium for range |
| Channel temperature | 20,000 to 30,000 K | K | **UNVERIFIED** (Uman 1987, not read) |
| Fractal dimension, 2D projection | 1.1 to 1.3 (secondary); about 1.2 used | — | Medium for range; the named value is **UNVERIFIED**; depends on viewing angle |
| Leader box-counting | 1.4 to 1.6 | — | Low (non-peer-reviewed poster) |
| Branch angle | 20° to 46° (app code range 0.35 to 0.8 rad) | degrees | **UNVERIFIED** (no source) |
| Spatial and temporal strike statistics | Poisson with mean 10 s gives gaps under 6 s, which the spec forbids | — | Low (spec choice, not physics) |

**Sources**

| Source | Used for | Status |
|---|---|---|
| Christian et al. (2003), J. Geophys. Res. 108(D1), 4005, doi:10.1029/2002JD002347 | Flash rate 44 ± 5 s⁻¹ | Global value from EarthRef and NTRS listings; full PDF not read |
| Berger, Anderson, Kroninger (1975), Electra 41, pp. 23–37 | Peak-current medians and sigma | Via Rakov and Uman (2003), Fig. 3.1, distribution 4 (USP-hosted copy); primary not reached |
| Rakov and Uman (2003), Lightning: Physics and Effects | Fig. 3.1 | Secondary excerpt |
| Uman (1987), The Lightning Discharge | Channel temperature, return-stroke duration | **UNVERIFIED**, not read |
| CIGRE TB 549 (2013) | Stroke counts, lognormal fit, interstroke | Excerpt only; official copy at e-cigre.org (member-priced) **UNVERIFIED** |
| Poelman et al. (2021), NHESS 21, p. 1909 | Mean 3.67 strokes per flash | Verified from abstract; secondary within this review |
| NWS, "Understanding Lightning: Negative Flash" (weather.gov); NWS shv lightning pages | Return-stroke speed, step length | High at NWS level |
| NOAA Fast Facts, noaa.gov/node/10810; NWS 30/30 rule | Safety rule | High |
| Wikipedia, "Lightning" and "Speed of sound" | Leader speed, duration, c(T) | Secondary; uncited passages marked |
| Britannica (search excerpt) | Leader speed 1.5e5 m/s | Medium-Low |
| Technical Physics Letters (2010), DOI 10.1134/S1063785010040036 | Candidate for fractal dimension | **UNVERIFIED**, page redirected to login |
| 2026 arXiv preprint (secondary, no identifier recorded), citing Matsui et al. (2002) and Maggio et al. (2009) | Fractal range 1.1 to 1.3 | Secondary |

### 2.5 Clouds and wind

Confidence for team consensus: 7/10. Reason: the Nubis, Worley, Wood and Field and Gillespie points were read from primary text. Gust factors, the Jendersie fit equations and perceptual motion limits were not.

**Physical model.** Cloud lighting by Beer-Lambert attenuation with a phase function. Clouds advect with the mean wind over their depth, with height shear. Turbulent eddy statistics (Kolmogorov, Tatarskii) apply to texture analogies only. Wind speed follows a boundary-layer profile over terrain roughness.

**Parameters**

| Parameter | Value and range | Units | Status |
|---|---|---|---|
| Beer-Lambert attenuation | T = exp(−τ), τ = ∫ σ_t ds | — | High (form, Nubis slides 75 and 84). Water-cloud extinction magnitude **UNVERIFIED** |
| Henyey-Greenstein phase | p(θ) = (1 − g²) / (4π (1 + g² − 2 g cos θ)^(3/2)) | — | High (form) |
| Nubis base eccentricity | e = 0.6 (artistic licence, per the deck) | — | High (read) |
| Nubis silver-lining term | max(HG(cos, e), silver · HG(cos, 0.99 − spread)); intensity and spread art-directed | — | High (read); not a physical double-HG |
| Jendersie and d'Eon droplet model | HG plus Draine; droplet diameter 5 to 50 µm; refractive index 1.333; log-normal σ 0.25 | µm | Structure High; fitted equations **UNVERIFIED** (garbled extraction) |
| Comparison value g = 0.85 | comparison baseline in Jendersie Figure 1; not a cloud measurement | — | Not a cloud value (dropped as a claim) |
| Nubis in-scatter depth term | 0.05 + ρ^(remap(h, 0.3, 0.85, 0.5, 2.0)) | — | Structure High; slide parentheses garbled, read slide before porting |
| Nubis in-scatter vertical term | pow(remap(h, 0.07, 0.14, 0.1, 1.0), 0.8) | — | Read; garbled, check slide |
| Multiple-scatter approximation | max(exp(−d), 0.7 · exp(−0.25 d)), credited to Wrenninge 2013 | — | Read (slide 85); Wrenninge paper **UNVERIFIED** |
| Powder formula 1 − exp(−2τ) | none in sources | — | **WITHDRAWN** (no source) |
| Worley density | Poisson mean λ ≈ 4 per unit cell; clamp 1 to 9 points per cell | points per cell | High (Worley 1996, text) |
| Perlin-Worley remap | remap(perlin, 1 − worley, 1, 0, 1) | — | High (Nubis slide 34) |
| Texture sizes | base 128³; detail 32³; curl 128² | voxels | High (Schneider 2015 and Nubis 2017) |
| Perlin fade (quintic) | 6t⁵ − 15t⁴ + 10t³ | — | High (Perlin 2002) |
| Perlin octave gain | 0.5 default (Perlin 1985); no published gain in Nubis | — | Low (gain not sourced in these decks) |
| Kolmogorov spectrum | E(k) = C_K ε^(2/3) k^(−5/3), C_K about 1.5 | — | High form; C_K from memory (Pope 2000) |
| Tatarskii spectrum | Φ_n(κ) = 0.033 C_n² κ^(−11/3); D(r) = C_n² r^(2/3) | — | High form (arXiv 2204.00349 summary; OSA abstract) |
| Cloud size power-law exponent | b = 1.66 ± 0.04 over 0.1 to 1500 km; Sc/Cu NE Atlantic b = 1.69 ± 0.05 | — | High (read directly) |
| Fair-weather cumulus | exponent "very close" to broken stratocumulus (Welch et al. 1988 cited) | — | Medium |
| Cloud fractal perimeter dimension | none verified | — | **UNVERIFIED** |
| Wind power law | u(z) = u_r (z/z_r)^α, α ≈ 1/7 (open terrain); 1.39 speed ratio between 10 m and 1 m | — | Medium (secondary, Wikipedia) |
| Log law | u(z) = (u* / κ) ln(z / z0), κ 0.40 to 0.41; 1.66 ratio between 10 m and 1 m at z0 = 0.03 m | — | Medium (Stull 1988, from memory) |
| Roughness length z0 (WMO-No. 8, I.5-13, via Wikipedia) | open sea 0.0002 m; flat grass 0.03 m; parkland 0.5 m; suburb or forest 1.0 m; city centre 2 m or more | m | Medium (WMO-No. 8 not opened) |
| Beaufort scale (10 min mean, 10 m) | force 3 = 3.4 to 5.4 m/s; force 5 = 8.0 to 10.7; force 12 = 32.7 and above (full table in source) | m/s | High for bands; reference height Medium (1939 table used 6 m) |
| Gust factor, 2 s peak to 10 min mean (extratropical) | 1.40 (Durst, via Krayer and Marshall 1992); hurricanes 1.55; ASCE 7-98 1.51 (3 s over 1 h) | — | Low-Medium; working range 1.3 to 1.5 (Medium-Low) |
| Perceptual frame-rate or drift-speed limit | none found | — | **UNVERIFIED**; device test needed |
| Ornstein-Uhlenbeck velocity | dv = −θ(v − μ)dt + σ dW; stationary variance σ²/(2θ); exact discrete update per Gillespie | — | High for method; exact expression derived, Medium |

**Sources**

| Source | Used for | Status |
|---|---|---|
| Schneider and Vos (2017), "Nubis: Authoring Realtime Volumetric Cloudscapes with the Decima Engine," SIGGRAPH 2017 Advances, https://advances.realtimerendering.com/s2017/Nubis%20-%20Authoring%20Realtime%20Volumetric%20Cloudscapes%20with%20the%20Decima%20Engine%20-%20Final%20.pdf | Slides 33, 34, 45, 50, 59, 75 to 91 | High (read as text); slide parentheses garbled in places |
| Schneider (2015), SIGGRAPH slides | Slides 31 to 35, 39, 52, 54 to 58, 61, 64 | High (read); no octave gains or Worley frequencies given |
| Henyey and Greenstein (1941), ApJ 93, pp. 70–83 | Phase function | Form High; original not retrieved |
| Jendersie and d'Eon (2023), "An Approximate Mie Scattering Function for Fog and Cloud Rendering," SIGGRAPH Talks, https://research.nvidia.com/labs/rtr/approximate-mie/publications/approximate-mie.pdf | Droplet phase model | Structure High; equations 4 to 7 **UNVERIFIED** |
| Worley (1996), "A Cellular Texture Basis Function," SIGGRAPH 96, pp. 291–294 | Feature-point density and clamp | High (read) |
| Perlin (2002), "Improving Noise," SIGGRAPH 2002; GPU Gems 2, ch. 26, https://developer.nvidia.com/gpugems/GPUGems2/gpugems2_chapter26.html | Quintic fade | High |
| Wrenninge (2013), Oz | Multiple-scatter credit | **UNVERIFIED**, not retrieved |
| Pope (2000), Turbulent Flows, ch. 6 | Kolmogorov constant, inner scale | From memory; **UNVERIFIED** |
| Tatarskii spectrum: arXiv 2204.00349 summary; OSA abstract | Refractive-index spectrum | Summary-level |
| Wood and Field (2011), J. Climate 24, pp. 4800–4816 (DOI not recorded in source report) | Size exponent | High (read) |
| Plank (1969), J. Applied Meteorology 8, pp. 46–67 | Florida cumulus sizes | Secondary: exponential fit, not power law |
| Lovejoy (1982), Science 216 | Fractal clouds | **UNVERIFIED** (number not read) |
| Wikipedia, "Wind profile power law" (citing secondary sources) | Power law | Secondary |
| Stull (1988), Introduction to Boundary Layer Meteorology, ch. 8 | Log law | From memory; **UNVERIFIED** |
| WMO-No. 8 (I.5-13), via Wikipedia "Roughness length" | z0 table | Quoted, not opened |
| MeteoSwiss table; Wikipedia Beaufort scale (agree) | Beaufort bands | Secondary; WMO table not retrieved |
| Durst (1960); Krayer and Marshall (1992), BAMS 73(5), pp. 613–617 | Gust factors | Secondary only |
| Daly et al. (2014), SMPTE Motion Imaging J. 124(7); Larimer et al. (2001); Wilcox et al. (2015); Chapiro et al. (2019); Bouthors (2008) | Motion perception | Search summaries only; **UNVERIFIED** |
| Gillespie (1996), Phys. Rev. E 54, pp. 2084–2091, DOI 10.1103/PhysRevE.54.2084 | Exact OU update | DOI verified; expression derived |

**Advection versus bounded wobble.** This is an open decision (section 4.5). The physical point is that clouds advect; the current thunder clouds use a bounded sine.

### 2.6 Solar position and colour

Confidence for team consensus: 7/10. Reason: the NOAA declination, equation of time and hour-angle equations were read from the primary PDF text. The azimuth was checked numerically against an independent reference. The Apple guidance and CIE coefficients were not verified.

**Physical model.** Solar position from the NOAA general solar position method (after Meeus). Twilight thresholds on solar elevation. A perceptual colour space (OKLab) for blending palette anchors along elevation. The app does not use solar position; the day/night rule is a clock rule (section 6).

**Equations**
- Fractional year: γ = (2π / N) (doy − 1 + (hr − 12)/24), N = 365 or 366 (numerator from a secondary transcription).
- Equation of time (minutes): eqtime = 229.18 (0.000075 + 0.001868 cos γ − 0.032077 sin γ − 0.014615 cos 2γ − 0.040849 sin 2γ).
- Declination (rad): δ = 0.006918 − 0.399912 cos γ + 0.070257 sin γ − 0.006758 cos 2γ + 0.000907 sin 2γ − 0.002697 cos 3γ + 0.00148 sin 3γ.
- Time offset (min): eqtime + 4 · longitude − 60 · timezone (east positive; timezone in hours from UTC; see section 5).
- True solar time (min): tst = hr · 60 + mn + sc/60 + offset. Hour angle: ha = tst/4 − 180.
- Zenith: cos φ = sin lat sin δ + cos lat cos δ cos ha; elevation = 90 − φ.
- Azimuth (degrees clockwise from north): cos(180 − Θ) = −(sin lat cos φ − sin δ) / (cos lat sin φ); azimuth = 180 + Θ for ha > 0, 180 − Θ for ha < 0. Undefined at φ = 0 (equator, noon, δ = 0).
- Sunrise and sunset hour angle: cos(ha0) = cos(90.833°) / (cos lat cos δ) − tan lat tan δ.
- Refraction (elevation h, degrees): 85 to 90: 0; 5 to 85: (1/3600)(58.1/tan h − 0.07/tan³ h + 0.000086/tan⁵ h); −0.575 to 5: (1/3600)(1735 − 518.2h + 103.4h² − 12.79h³ + 0.711h⁴); below −0.575: (1/3600)(−20.774/tan h).

**Parameters**

| Parameter | Value and range | Units | Status |
|---|---|---|---|
| Declination δ | −0.409 to +0.409 | rad | High (NOAA PDF) |
| Equation of time | about −14 to +16 | min | High (NOAA PDF) |
| Sunrise and sunset zenith | 90.833 (−0.833° centre; 16′ semidiameter plus 34′ refraction) | degrees | High (NOAA; USNO; Wikipedia agree) |
| Civil twilight | −6° | degrees | High (NWS) |
| Nautical twilight | −12° | degrees | High (USNO) |
| Astronomical twilight | −18° | degrees | High (USNO) |
| Azimuth accuracy | agrees with independent atan2 reference to 0.001° at seven test points | degrees | Medium-High (secondary source) |
| Sun elevation rate, mid latitudes | about 0.25° per minute (15° per hour) | degrees | High (arithmetic); a per-minute update is enough |
| McCamy CCT | CCT = −449 n³ + 3525 n² − 6823.3 n + 5520.33, n = (x − 0.3320)/(0.1858 − y); valid 2856 to 6504 K | K | Medium-High (Wikipedia, secondary) |
| Hernandez-Andres CCT fit (3 to 800 kK) | two-range exponential; constants from Wikipedia | K | Medium-Low (paper not read) |
| Krystek (1985) | Planckian locus, validity 1000 to 15000 K | K | Low-Medium (paper not read) |
| OKLab matrices | M1 (XYZ to LMS), M2 (LMS' to Lab) as in Ottosson (2020, matrices 2021); D65 with Y = 1 maps to L = 1, a = b = 0 | — | High (primary page) |
| Purkinje shift | scotopic peak 507 nm (about 1700 lm/W); photopic 555 nm (683 lm/W) | nm | High (Wikipedia, secondary) |
| Mesopic range | about 0.01 to 3.0 cd/m² | cd/m² | Medium |
| CIE S 011/E:2003 sky coefficients | 15 sky types; open-source transcription only | — | Low-Medium; not used |

**Sources**

| Source | Used for | Status |
|---|---|---|
| Cornwall (2017), NOAA GML, "General Solar Position Calculations," https://gml.noaa.gov/grad/solcalc/solareqns.PDF | Declination, equation of time, zenith, sunrise | High (PDF text layer); azimuth and γ numerator not recovered from PDF |
| Meeus (1991), Astronomical Algorithms, ch. 25 and 28 | Method | Chapter numbers from memory; **UNVERIFIED** |
| NOAA calculator details, https://gml.noaa.gov/grad/solcalc/calcdetails.html | Refraction formula (image alt text) | High for transcription; check against image |
| jgiesen transcription of NOAA JavaScript, https://jgiesen.hier-im-netz.de/astro/suncalc/calculations.htm | Azimuth, γ numerator | Secondary; cross-check only |
| Sandia PVPMC, https://pvpmc.sandia.gov/modeling-guide/1-weather-design-inputs/sun-position/basic-solar-position-models/ | Simplified declination | Secondary; not used (coarser) |
| NWS, https://www.weather.gov/lmk/twilight-types; USNO, https://aa.usno.navy.mil/faq/RST_defs | Twilight depths | High |
| Ottosson (2020; matrices 2021), OKLab, https://bottosson.github.io/posts/oklab/ | Colour space | High (fetched) |
| McCamy (1992); Hernandez-Andres et al. (1999), Applied Optics; Robertson (1968); Krystek (1985), Color Research and Application 10(1), pp. 38–40, DOI 10.1002/col.5080100109 | CCT methods | McCamy Medium-High; others as stated above |
| Wikipedia, "Mesopic vision" | Purkinje values | Secondary |
| CIE 191:2010, "Recommended System for Mesopic Photometry" | Mesopic model | Title confirmed; equations **UNVERIFIED** |
| CIE S 011/E:2003 (ISO 15469:2004), https://cie.co.at/node/4049 | Standard general sky | Identity confirmed; coefficients from BSD-3 transcription, **UNVERIFIED** |
| Apple TimelineView, Canvas and Reduce Motion pages; WWDC26 session 322 (secondary transcript) | Motion and accessibility | Apple pages title only; **UNVERIFIED** |

## 3. Parameter map

Each row gives the current Swift name and file, the current value, and the proposed value. Class: **physics** is a value taken from a source; **art** is art direction, kept as stylisation and labelled as such; **pending** is blocked by a decision in section 4. Values not re-read in this pass are marked "not re-checked"; the reports give line numbers.

### 3.1 Sunny, red sky and solar colour

| Parameter | Swift name and file | Current | Proposed | Class |
|---|---|---|---|---|
| Sun position on screen | `SunnyOptics.sunUnit`, `SunnyOptics.swift:34` | (0.9, 0.1) | Physical placement needs a stated field of view (pending) | art, pending |
| Disc radius | `SunnyOptics.discRadius`, `SunnyOptics.swift:36` | 0.035 of shorter side | Angular radius 0.2667° through camera field of view; keep 0.035 only as a documented stylisation | pending |
| Bloom radius | `SunnyOptics.bloomRadius`, `SunnyOptics.swift:37` | 0.35 of shorter side | keep; document as stylised | art |
| Bloom falloff | `SunnyOptics.bloomStops`, `SunnyOptics.swift:41–48` | (0, 1), (0.12, 0.5), (0.25, 0.12), (0.40, 0.04), (0.70, 0.01), (1, 0) | keep as artistic falloff; document that mid-field tracks 1/θ²; or physical 1/θ² kernel with near-field clamp | art |
| `bloomAlphaAtBand` | `SunnyOptics.swift:63` | derived from the stops | stays in step with the table | — |
| Corona radius and pulse | `SunnyOptics.coronaRadius` 0.18 (`SunnyOptics.swift:39`); `coronaPulse` (`:97–100`) | 0.18; breathing | keep; comment that the pulse has no physical basis | art |
| Ray fan | `SunnyOptics.rayTurnRate` 0.035 rad/s (`:50`); `maxRays` 9 (`:52`) | one turn per about 3 minutes | label as decorative, or static with occluder geometry | art |
| Lens-ghost chain targets | `SunnyFlares.chainTargets`, `SunnyOptics.swift:120` | (0, 0), (1, 1) | move onto c + t (c − s) for a small t range (range not set by the research) | physics, pending |
| Glint legibility | `SunnyGlints.swift:100–122` | feather 0.22; cap 0.03 inside 0.2 to 0.8 band | keep; legibility choice, not physics | art |
| Red-sun disc radius | `RedSunGeometry.radiusShareOfWidth`, `RedSunGeometry.swift:9` | 0.20 of width | Physical 0.2667° implies a much smaller disc; decision (section 4.3 and 5) | pending |
| Red-sun disc radius (height) | `RedSunGeometry.radiusShareOfHeight`, `:10` | 0.30 of height | as above | pending |
| Horizon line | `RedSunGeometry.horizonShare`, `:7` | 0.82 of height | keep | art |
| Centre lift | `RedSunGeometry.centreLift`, `:12` | 0.30 | keep; the code does not set the disc | art |
| Sink at dimmest | `RedSunFade.maximumSink`, `RedSunFade.swift:14` | 0.35 of radius | Optional full set below −0.833° equivalent (open question) | pending |
| Strength range | `RedSunFade.strengthRange`, `:10` | 0.22 to 0.48 | keep | art |
| Static strength | `RedSunFade.staticStrength`, `:12` | 0.35 | keep | art |
| Disc hue | `RedSunLight.discCore`, `RedSunLight.swift:72` | 0xCC380F (linear about 0.604, 0.0397, 0.00491) | Candidate from direct-beam table (section 2.2), G/R 0.066, B/R 0.008 target; offline lookup table | pending |
| Disc hue, night | `RedSunLight.discCore`, `RedSunLight.swift:89` | 0x7A1A12 | not re-checked against the model | pending |
| Luminance cap | `RedSunLight.luminanceCap`, `RedSunLight.swift:50` | 0.18 | keep as the final tone-mapping step | art |
| Cloud rim offset | `RedSunPainter.swift:173` | y + 0.16 r (fixed) | Respond to sun direction (open question) | pending |
| Cloud body light | `RedSunPainter.swift:182` | fixed point y − 0.25 r | as above | pending |
| Cloud drift | `RedSunClouds.driftSpeed(depth:)`, `RedSunClouds.swift:57–61` | 3 + 22 depth² points/s, wrapping loop | Keep monotonic wrap (Nubis precedent); decision in section 4.5 | pending |
| Cloud scale | `RedSunClouds.swift:64–66` | 0.55 + 0.45 depth | keep | art |
| Haze | `RedSunPainter.swift:265–279` | fixed gradient in palette.bottom | keep; a sky model is needed for physical colour | art |
| Palette stops (ForecastSky) | `ForecastPalette`, `ForecastSky.swift:4`; `LinearGradient` in `ForecastSky` | fixed sRGB hex, two stops | Multi-stop OKLab blend at elevation anchors (pending decision 4.6); approved hex kept as anchors | pending |
| Day/night boundary | `WeatherCondition.isNight(hour:)`, `dayStartHour` 6, `nightStartHour` 18, `WeatherCondition.swift` | fixed 06:00 and 18:00 | **Unchanged** by this document | — |
| Twilight tiers | none in code | — | proposed tiers (−0.833, −6, −12, −18) for palette anchors only if a solar model is adopted | pending |
| Duplicate smoothstep | `SunnyMath`, `RedSunMath` | two copies | cleanup candidate | — |

### 3.2 Rain

| Parameter | Swift name and file | Current | Proposed | Class |
|---|---|---|---|---|
| Gravity | `RainSimulation.gravity`, `RainSimulation.swift:86` | 1200 pt/s² | Physical 9.81 m/s² is 27,800 pt/s² at 1 pt = 0.3528 mm; the scale must be fixed first (section 4.3) | pending |
| Far and near speed, phone | `RainSimulation.Configuration.phone`, `:22` | 495 and 900 pt/s | v_pt(D) = k · v(D) with k set so the largest near drop reaches nearSpeed | physics, pending |
| Far and near speed, pad | `:24` | 605 and 1100 pt/s | as above | pending |
| Far and near speed, desktop | `:26` | 500 and 800 pt/s | as above | pending |
| Maximum streaks | `RainSimulation.maxStreaks`, `:82` | 120 | keep | art |
| Streak count | `RainSimulation.streakTarget(intensity:)`, `:119–121` | linear: 120 × intensity | N = round(120 (R/50)^0.21) (count rule, section 4.7) | pending |
| Intensity to rain rate | `RainScene.swift:8` (intensity documented 0 to 1) | not defined physically | R(u) = 0.5 × 100^u mm/h (candidate; not sourced) | art, pending |
| Low Power intensity factor | `RainScene.swift:20` | 0.5 | a performance rule, not lighter rain; if kept, label it | art |
| Drop size | `RainSimulation` depth-driven radius, `:180–203` | depth sets size and speed | Sample D from exp(−Λ D), truncated to 0.5 to 5 mm; depth stays a parallax variable | pending |
| Slope | `RainSimulation.swift:184–185` | vx/vy 0.05 to 0.11 | tan θ = wind / v(D), default wind 0 | pending |
| Streak length | `RainArtwork.swift:48` | speed × 0.034 s | l = vT is verified; T of 16 to 30 ms is typical; keep 34 ms as stylised or change | physics, art |
| Far-drop blur | `RainArtwork.swift:19–20` | depth < 0.5 blurred, radius 1.2 | keep; defocus widens streaks, not velocity | physics (consistent) |
| Impact strength | `RainSimulation.swift:240` | min(vy / 1000, 1) | keep; unsourced | art |
| Splash count | `RainSimulation.swift:255` | 2 + Int(strength × 3) + 40% chance of one more | keep; unsourced | art |
| Crown size | `RainSimulation.swift:247–248` | width 4 + 12s; height 3 + 9s | keep; unsourced | art |
| Spray launch | `RainSimulation.swift:257–258` | upward 160 to 460 pt/s; sideways ±240 pt/s | keep; unsourced | art |
| Spray life | `RainSimulation.swift:260` | 0.5 to 0.8 s | keep | art |
| Bounce restitution and retention | `RainSimulation.swift:285–286` | 0.32 and 0.6 | keep | art |
| Splash timing | `RainArtwork.swift:151–177`; `RainSimulation.impactLifetime`, `:97` | squash 0.07 s; crown 0.42 s; ripple 0.6 s | keep | art |
| Glass beads | `RainBeads.swift:44–55` | slideRadius 3.6; min 1.0; max 9.0; slideGravity 380 pt/s²; water loss 0.3; evaporation after 12 s at 0.05 pt/s | keep; slide law matches drag relaxation | art |
| Sky wash (optical term) | none in code | — | opacity 1 − exp(−β x), β from section 2.3, x a chosen column height (sky-wash strength, section 4.7) | pending |

### 3.3 Thunderstorm

| Parameter | Swift name and file | Current | Proposed | Class |
|---|---|---|---|---|
| Flash duration | `LightningStrike.flashDuration`, `LightningStrike.swift:19` | 0.5 s | keep (median 0.52 s, single secondary source) | physics |
| Fade-out | `LightningStrike.fadeOutDuration`, `:21` | 0.08 s | keep | art |
| Leader steps | `LightningStrike.leaderStepCount`, `:22` | 4 | scale-derived count: 50 m step; about 30 steps for a 300 pt leader at 5 m/pt (pending scale) | physics, pending |
| Stroke count | `LightningStrike.strokeCountRange`, `:20` (1…4); `strokeCount(forUnit:)` | 1 to 4, mean 2.3 | mean about 3.5, single-stroke share about 0.3, cap 6 (pending, section 4.2) | pending |
| Stroke peak | `LightningStrike.swift:68` (peak factor 0.55 to 0.8) | per-stroke factor | log-normal peak current; brightness b = min(1, (I/I_ref)^p); I_ref and p are tuning choices | pending |
| First stroke timing | `LightningStrike.swift:63` | 72 ms | keep | art |
| Inter-stroke interval | `LightningStrike.swift:67` | 28 to 60 ms | 40 to 100 ms, geometric mean about 60 ms (CIGRE) | physics, pending |
| Stroke decay | `LightningStrike.swift:76` | 30 to 50 ms | not representable at this scale (physical 50 to 200 µs); keep as art | art |
| Leader step timing | `LightningStrike.swift:83` | 17 ms | physical pause about 50 µs; compression of about 340 times; document as compression | art |
| Terminus | `LightningStrike.swift:49–50` | 62 to 90% of height, not at ground | ground line for cloud-to-ground strokes (`bounds.maxY`); intra-cloud as a separate dimmer event | pending (4.1) |
| Origin | `LightningStrike.swift:45` | 14 to 86% of width | keep | art |
| Stroke weights | `LightningStrike.swift:102–105` | 25, 35, 25, 15 | keep | art |
| Cloud-light delay | `ThunderFlashOverlay.swift:104` | min(0.07, distance / 6000) | remove, or relabel as a visual sweep with no physical meaning | art, pending |
| Light radius | `ThunderFlashOverlay.swift:79` | width × 0.55 | keep | art |
| Reference width | `ThunderFlashOverlay.swift:77` | 402 pt | keep, but state the layout reference | art |
| Trunk amplitude and roughness | `LightningBolt.swift:37` | 0.12 of length; roughness 0.62 | keep | art |
| Primary branches | `LightningBolt.swift:72`, `:76` | 5 to 9; 55% per slot | keep | art |
| Branch angle | `LightningBolt.swift:80` | 0.35 to 0.8 rad (20° to 46°) | keep; the range matches the unsourced 20° to 46° | art (unverified basis) |
| Strike spacing | `LightningSchedule.swift:6–7` | 6 to 14 s, uniform | keep (spec-defined); clustered intervals would be more realistic (flagged) | art |
| Cloud layers | `ThunderCloudField.swift:35` | 3 | keep | art |
| Noise fade | `ThunderNoise.swift` (`smooth(_:)`) | cubic fade | quintic 6t⁵ − 15t⁴ + 10t³ (Perlin 2002) | physics (verified) |
| Noise gain and lacunarity | `ThunderNoise.swift` (`fbm`) | gain 0.5; lacunarity 2.03 | keep 0.5 for smooth billows; gain about 0.79 is a derived starting point (H about 1/3), not verified | art |
| Cloud base variation | `ThunderCloudField.swift:61–65` | baseVariation 0.03 to 0.04 | flat base for main mass; wobble kept for scud only | physics (flat LCL), pending |
| Billow count and size | `ThunderCloudField.swift` (`makeBillow`) | art | Wood and Field b = 1.66 can guide ratio of large to small billows | physics-informed, pending |

### 3.4 Clouds and wind

| Parameter | Swift name and file | Current | Proposed | Class |
|---|---|---|---|---|
| Cloud drift | `ThunderCloudField.drift(layer:at:)`, `ThunderCloudField.swift:91–93`, amplitudes and periods in `drifts` (`:69`) | bounded sinusoid; spec limit ±6 pt over 9 s (iphone-forecast.md, A8, rain and no-data states) | monotonic advection with wrap plus bounded wobble, or keep the sine (section 4.5) | pending |
| Sand gust period | `SandWind.gustPeriod`, `SandWind.swift:36` | 9 s (range 8 to 12, `:10`) | stochastic detail over fixed envelope (Nubis split), or keep periodic | pending |
| Sand travel | `SandWind.travel(at:)`, `:76` | 0.45 + 0.9 × gust pulse | keep, if periodic | art |
| Grain speed | `SandWind` Grain.speed | not re-checked | log-law ratio 1.66 (z0 = 0.03 m) or power-law 1.39 per decade, only once heights are mapped | pending |
| Gust ratio | none in code | — | 1.3 to 1.5 (Medium-Low) if a mean-plus-gust model is used | pending |
| Overscan | `ThunderCloudField.swift:33` | 28 pt beyond each edge | keep; must hold over wrap | art |

## 4. Open product decisions

Each decision below is pending engineer. The research gives a recommendation; none is adopted.

### 4.1 Strike terminus: ground or intra-cloud

- Current: the bolt stops at 62 to 90% of the view height (`LightningStrike.swift:49–50`), so it is neither a ground strike nor a declared intra-cloud flash.
- Research recommendation: cloud-to-ground strokes end at the ground line (`bounds.maxY`), as a single geometry edit. Intra-cloud flashes may stay as a separate, dimmer event.
- Status: pending engineer.

### 4.2 Stroke-count cap

- Current: 1 to 4 strokes, mean 2.3, single-stroke included.
- Research recommendation: a distribution with mean about 3.5, single-stroke share about 0.3 (CIGRE and Poelman), and cap 6. If the current look is preferred, keep it and document it as stylised.
- Status: pending engineer.

### 4.3 Physical scale

- Research recommendation: keep stylised timing; for any distance claim adopt 1 pt = 5 m (Candidate B: 402 pt about 2 km; a 50 m step is 10 pt).
- Conflict: the rain report converts gravity with 1 pt = 0.3528 mm, which is a point-size definition and not a scene scale. The two reports therefore imply different scales. One project-wide constant must be chosen before any distance claim is made.
- Status: pending engineer.

### 4.4 Location for solar position (privacy decision; not adopted)

- Research: a solar model needs only latitude, longitude, date and timezone, and runs on device with no network. Coarse location (0.1 to 0.5°) is likely enough. Any stored location should stay on device. The research makes no recommendation to adopt location.
- Current state: the clock rule (06:00 and 18:00 device time) is the only day/night input. No location is collected.
- Status: pending engineer. Not adopted.

### 4.5 Cloud advection versus bounded wobble

- Research: no decision. Options are monotonic advection with wrap (Nubis precedent, and what the red-sun clouds already do), bounded wobble (what the thunder clouds do), or a hybrid.
- Constraint: the spec limit in `iphone-forecast.md` (A8) is a horizontal sine of ±6 pt over 9 s, listed for the rain and no-data states. The row does not name the thunderstorm clouds, so whether the limit reaches them is for the engineer to confirm. Monotonic motion in the rain or no-data states would need a spec change.
- Status: pending engineer. The target drift speed and wrap rule are also undecided.

### 4.6 Palette continuity: discrete or blended

- Research recommendation: blend in OKLab across elevation anchors at +10°, 0°, −6°, −12°, −18°, keeping the approved hex values as anchors. This changes the palette rule in `iphone-forecast.md` section 4, so it needs approval.
- Current: two-stop encoded-sRGB gradient per weather; a binary night switch.
- Status: pending engineer. The approved palettes are not changed by this document.

### 4.7 Rain count rule and sky-wash strength

- Count rule: physical N = round(120 (R/50)^0.21) makes light rain busier (about 48 streaks at u = 0.1, against 12 today). The current linear rule is an art choice.
- Sky wash: opacity 1 − exp(−β x). β from 0.24 km⁻¹ (0.5 mm/h) to 4.29 km⁻¹ (50 mm/h); x is a chosen column height that is not sourced.
- Research recommendation: decide the count rule and sky-wash strength together. Heavier rain becomes greyer under the physical optics.
- Status: pending engineer.

### 4.8 Thunder audio

- Research recommendation: out of scope for this pass. If wanted later, it would be a separate feature with distance-based delay c = 331.3 + 0.606 T, a temperature input and a viewer-distance assumption.
- Status: pending engineer (scope decision).

## 5. Known conflicts between sources and their resolution

| Topic | Sources and values | Resolution |
|---|---|---|
| Rayleigh values | Scratchapixel text (5.8, 13.5, 33.1 × 10⁻⁶ m⁻¹) vs code sample (3.8e-6, 13.5e-6, 33.1e-6) vs Bruneton | Text and Bruneton agree; code sample rejected (red value and order wrong). Medium-High |
| Mie scattering | Scratchapixel text 210e-5 m⁻¹ (optical depth near 2.5, fog); code 21e-6; Bruneton-derived 4.0e-6 | Text value rejected as a unit or typo error. Bruneton set used as the reference. Medium |
| Mie phase g | Scratchapixel 0.76; Bruneton 0.8 | Bruneton value used and labelled |
| Rayleigh scale height | Scratchapixel 8 km (text), 7994 m (code); Bruneton 8000 m | 8000 m. Mie 1200 m in both |
| Solar radius | 696,000 km (earlier draft, wrong); IAU 2015 B3 and NASA 695,700 km | 695,700 km. High |
| Perez F2 | round one: four values per row; pvlib: three (columns 3 to 5) | three values. High |
| Air-mass constant | Rozenberg coefficient −11 (secondary) vs −11.6 (from memory); both give 40 at horizon | −11 used with the secondary label; Rozenberg not used in the code path |
| Kasten 1966 vs 1989 | 1966 constants give 36.5 at horizon; 1989 gives about 38 | 1989 used; 1966 **UNVERIFIED**, not used |
| Rayleigh form | Bucholtz table form vs Hansen and Travis vs OCR Bird-Riordan | Bucholtz and Hansen-Travis agree to 0.2%; Bird and Riordan **UNVERIFIED** |
| Lens ghosts | Current chains run to (0, 0) and (1, 1) and do not pass through the frame centre | Physical geometry puts ghosts on c + t(c − s). Proposed; pending |
| Disc set | Code never sets the disc; doc comments say it sinks (`RedSunScene.swift:6`, `RedSunGeometry.swift:3`, `RedSunFade.swift:13`) | Comments are overstated; the sun dims and reaches 47% visible at dimmest. Fix the comments or change the behaviour (pending) |
| Moderate rain lower bound | 2.5 (PacIOOS, AMS); 2.6 (Wikipedia); 2.8 (Britannica) | 2.5 mm/h. Medium |
| Violent rain bound | 50 mm/h (one secondary source) | Low; used only as a label |
| Rain fall speed | Garg and Nayar v = 200 √a overestimates small drops by about 75%; Atlas-type fit (**UNVERIFIED**) | Verified bins and measured means used for 0.5 to 2 mm; 3 and 5 mm **UNVERIFIED** |
| Rain gravity and scale | 1 pt = 0.3528 mm (rain report) vs 1 pt = 5 m (thunder recommendation) | Two scales cannot both stand. Decision 4.3 |
| Rain intensity mapping | Linear count (code) vs R^0.21 (physical) | Decision 4.7 |
| Exposure | Code streak uses 34 ms; typical camera 16 to 30 ms (Garg and Nayar: about 30 ms) | Keep 34 ms as stylised, or change; documented either way |
| Withdrawn rain constant | An earlier "5.5" in exp(−5.5 R^−0.21 D) had no source | Removed; not used |
| Stroke count | CIGRE 3 to 5; Poelman 3.67 (negative downward flashes); NLDN 2.7 (excluding single-stroke); app 2.3 (single-stroke included, cap 4) | Resolved by definition (flash versus ground flash, single-stroke inclusion). The app matches none |
| Interstroke interval | CIGRE geometric mean about 60 ms vs Wikipedia 40 to 50 ms (uncited) | CIGRE used. Medium |
| Peak current sigma | 0.265 (log10, excerpt) vs 0.4 (earlier draft, unsupported) | 0.265 used (about 0.61 natural log). Medium |
| Flash duration | Wikipedia median 0.52 s vs earlier 0.2 s mean (unsupported) | 0.52 s. Medium |
| Leader speed | 4.4e5 m/s (Wikipedia mean), 1.5e5 (Britannica), 2e5 (app planning value) | Not resolved. Use range 1.5e5 to 4.4e5; 2e5 inside the range |
| Flash-to-bang threshold | NWS 30 s vs NSSL 15 s (older) | 30 s (current NWS). High |
| Global flash rate | 44 ± 5 (Christian 2003); 46 (later revision, not checked); 100 (historical 1925) | 44 ± 5 |
| Fractal dimension | 1.1 to 1.3 (2D projection, secondary); 1.4 to 1.6 (leader box-counting, poster) | Viewing-angle dependent. Named value **UNVERIFIED** |
| Henyey-Greenstein for cloud | Nubis e = 0.6 (artistic); Jendersie and d'Eon HG plus Draine (fitted); g = 0.85 as comparison baseline only | Nubis form kept as artistic. The 0.85 value is dropped as a cloud claim. No verified double-HG set |
| Powder term | Nubis in-scatter; Wrenninge multiple-scatter; the earlier 1 − exp(−2τ) (no source) | 1 − exp(−2τ) withdrawn. Nubis structure used |
| Plank 1969 | earlier draft: power law; secondary sources: exponential | Exponential. Wood and Field power law is a different dataset |
| Log-law validity | 100 m vs 100 to 150 m | Not resolved; use with caution |
| Beaufort reference height | 10 m (current WMO basis) vs 6 m (1939) | 10 m |
| Time-offset sign | NOAA PDF: eqtime + 4·lon − 60·tz; jgiesen: eqtime − 4·lon + 60·offset | PDF form adopted. Check the sign with a known sunrise before use |
| Sunrise threshold | −0.833° (centre); 50′ (USNO); 90.833° zenith (NOAA) | All agree. Use 90.833° |
| Declination (Sandia) | Simplified form; labelled "degrees" but yields radians | NOAA series used |
| Hernandez-Andres vs McCamy | McCamy 2856 to 6504 K; Hernandez-Andres 3 to 800 kK | Both kept, with ranges stated |
| Gust factor | Durst 1.40 (2 s to 10 min); hurricanes 1.55; ASCE 1.51 | Working range 1.3 to 1.5 (Medium-Low) |
| Drift limit | Code comment cites ±6 to 8 pt; spec `iphone-forecast.md` A8 says ±6 pt over 9 s | Spec value (±6 pt over 9 s, rain and no-data states) governs |

## 6. Not implemented in this document

- The day/night rule stays a clock rule: `WeatherCondition.isNight(hour:)` with 06:00 and 18:00 device time. No sunrise, sunset or solar elevation is used, and the approved weather mapping is unchanged.
- No location is collected, requested or stored. Decision 4.4 is not adopted.
- No code, tests or assets are changed by this document. Every proposal in section 3 is a candidate for a separate, approved change.
