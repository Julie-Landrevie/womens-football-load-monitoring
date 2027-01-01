# Load monitoring in elite women's football

An R pipeline that **monitors players' internal load and wellness**, built on the open dataset
[SoccerMon](https://www.nature.com/articles/s41597-024-03386-x)
(two Norwegian top-division women's teams, 2020–2021 seasons).

The aim is to reproduce a sport scientist's daily work:
**check the data → compute the indicators → make them readable for the staff →
ask an applied research question.**

**[Open the interactive dashboard](https://julie-landrevie.github.io/womens-football-load-monitoring/)**: team view, individual monitoring, data quality and research lead, with filters by team and period. Also available [in French](https://julie-landrevie.github.io/womens-football-load-monitoring/fr.html).

The page opens on **today's summary**: how many players to see, and four questions a staff
asks (who is rising too fast, who is back from an absence, who is underloaded, who feels
worse than usual). The team detail comes next, the method last. Any day of the two seasons
can be chosen; the values are those the staff would have had that day. Arrows compare with
7 days earlier and only appear for a strong change (the top third of the changes observed).

![Load monitoring of one player](docs/figures/suivi_joueuse.png)

## Results on SoccerMon (50 players, 2 teams, 2020–2021)

**1. A limit of the dataset identified before any interpretation.**
In SoccerMon, a day with no reported load is worth 0: load is never "missing", and rest
cannot be told apart from a questionnaire left unfilled. The pipeline therefore restricts
each player to her active period and only triggers an alert if at least 70% of the last
28 days are documented (load > 0 or wellness filled in). Over the active period, the median
share of days with a load > 0 is 42%, and the median wellness completeness 48%.

**2. Validated indicators.**
The recomputed ACWR matches the one provided in SoccerMon (correlation 1.00; 98% of the
21,490 player-days within 0.1). This confirms the original method (7-day / 28-day rolling
averages, unreported days counted as 0).

**3. Alerts a staff can actually handle.**
Applied as they are, the usual thresholds triggered an alert on almost one day in five,
about a hundred days per player over two seasons: at that level, a staff stops reading the
alerts ("alert fatigue"). Three rules, added one after the other, bring them back to
individual signals:

1. **Team context.** During a planned break or return, the whole team leaves the ACWR zone
   at the same time. A player is only flagged if she leaves the zone while the median of her
   team stays in it, **with a gap of at least 0.2** to that median. This rule alone takes the
   share of "underload" days from 19% to 13%.
2. **Persistence.** A load alert (ACWR, monotony) only appears on the **3rd consecutive day**
   outside the zone: one-day swings are ignored.
3. **Episodes.** Consecutive alert days form **a single episode**. The dashboard shows the
   number of episodes per player, and the number of days involved on hover.

On the SoccerMon data, the share of "underload" days goes from 13% to
**3% (team A) and 2% (team B)**, monotony from 7% to 3% and from 3% to 2%, and rapid rises
become rare (< 1%). This leaves a median of **11 alert episodes per player per year in team A
and 7 in team B**, about one every five to seven weeks: a volume a staff can review one by one. The parameters
can be set in `R/00_config.R` (`team_margin`, `alert_persistence`).

![Weekly load by player](docs/figures/charge_hebdo_equipe.png)

**4. Research lead: what happens before a reported injury?**
Over 155 episodes, the median ACWR rises slightly in the 21 days before the report
(≈ 0.95 → 1.07) while staying in the reference zone, and composite wellness shows no drop.
**In these data, the wellness questionnaire does not seem to anticipate reported complaints.**
This is a descriptive result, with no control group, on self-reported injuries: it allows no
causal conclusion (see *Limits*).

![Profile before an injury](docs/figures/profil_pre_blessure.png)

**5. External load: what the player did, and how she felt it.**
The 10,075 GPS files (10 Hz, ~99 GB) were aggregated into 9,908 player-days
(86 sessions left out as too short, no unreadable file). Median values per day: ~4.8 km,
~95 m above 19 km/h, 7 to 9 m of sprint above 23 km/h (women's thresholds, see result 8),
top speed held for 1 s ~22.8 km/h. Perceived load (sRPE) and distance are
**moderately correlated (r = 0.52 and 0.46 depending on the team)**: for the same distance,
a session can be felt very differently, which is why both are worth tracking. The scatter
plot also shows horizontal bands around 10–15 km and 700–900 AU, which most likely
correspond to matches (≈ 90 min × RPE 8–10).

![Internal load and external load](docs/figures/interne_externe.png)

**6. Same ACWR, different exposure: reading the ratio with absolute values.**
An ACWR of 0.78 only says that recent load is 22% below the chronic base. It does not say at
what level of exposure this happens. Next to each ratio, the pipeline therefore shows acute
and chronic load in absolute values (AU/day, metres/day) and the **level of the base**:
chronic load compared with the player's normal (median of the previous year).

- For an sRPE ACWR around 0.8 (1,807 player-days between 0.75 and 0.85), acute load ranges
  from **189 to 379 AU per day** (10th–90th percentiles): the same ratio covers exposures
  that can double.
- **71%** of "rapid rise" alert days start from a low base (< 75% of normal): these are
  mostly **returns**, not overloads. **74%** of "underload" alert days occur on a base that
  is already low: **lasting under-exposure** more than a passing dip. Each alert now carries
  this context (`outputs/tables/points_attention.csv`, column `contexte`).
- **ACWR of external load** (high intensity > 19 km/h, sprint > 23 km/h): over the
  5,071 player-days where both ratios can be read (44 players), the sRPE ACWR and the
  high-intensity ACWR are weakly correlated (**r = 0.33**). On **94%** of the days when the
  high-intensity ACWR exceeds 1.5, the sRPE ACWR stays below that threshold: **perceived load
  alone does not see these spikes of high-intensity running.**

In the dashboard: "Ratio and absolute values" table and choice of indicator (sRPE, high
intensity, sprint) in the player view, ratio / base level chart in the team view.

![Ratio and level of the base](docs/figures/ratio_et_base.png)

**7. Return to play: how a player gets her level back after an absence.**
An absence is a period of at least 14 days with neither reported load nor GPS. It is
*individual* if at least half of the team trains during that time (injury, illness,
international duty…), *collective* otherwise (off-season, break). Each week after the return
is compared with the 28 days before the absence, the player's own reference.

- **34 individual absences** (median 27 days, 6 of them with a reported injury) and
  40 collective ones. After an individual absence, perceived load comes back gradually:
  **59% of the reference in week 1, 76% in week 2, previous level in week 3**
  (medians over 26 returns).
- After a collective break, it is the opposite: **148% of the pre-break load from week 1**,
  with top speed already at 100%.
- **ACWR alerts go silent just when they would be most useful.**
  In the 4 weeks after an individual return, the ACWR is hidden on **73% of days** (too few
  documented days over 28 days), while the raw ratio exceeds 1.5 on 38% of days.
  Return-to-play monitoring, compared with the reference before the absence, takes over.
- **A point of method**: comparing the maximum of one week with the maximum of the
  4 reference weeks creates a false deficit (more sessions = higher maximum). The reference
  for top speed is therefore the median of the weekly maxima. Without this correction, speed
  seemed to level off at ~94% after each break; with it, it is at ~100% from week 1.
- **Acceleration-speed profile measured in training** (Morin et al., 2021): from the raw GPS
  files, maximum acceleration reached in each speed bin, then a fitted line → A0 (theoretical
  maximum acceleration) and S0 (theoretical maximum speed), keeping the two highest
  accelerations in each 0.2 m/s bin as in the original method. Method validated on simulated
  sprints with a known profile (A0 and S0 recovered within 4%). On SoccerMon, to be read with
  caution: an acceleration derived from a 10 Hz GPS stays noisy, and training sessions do not
  always contain a maximal effort.

Limits: SoccerMon gives neither the cause of the absences nor a diagnosis (no identifiable ACL
injury). GPS covers only about 60% of sessions: only 5 individual returns have enough GPS data
to follow top speed, too few to conclude on this point.

![Return to play](docs/figures/retour_au_jeu.png)

**8. Women-specific thresholds: what men's thresholds make disappear.**
Physical metrics often reuse thresholds calibrated on men's football (sprint > 25 km/h, high
acceleration > 3 m/s²). The project now uses thresholds calibrated on elite women's football:
running 13–19 km/h, high intensity > 19 km/h, sprint > 23 km/h, high acceleration > 2.7 m/s².

> **Source of the women's thresholds.** They were presented by SkillCorner in the public
> webinar "Women's Football: Dedicated Data, Smarter Decisions" (12 October 2026), whose
> slides were sent to everyone registered. SkillCorner validated them in matches, with video
> tracking, on 13 women's leagues. This project repeats the same check, independently, on the
> SoccerMon GPS data.

SoccerMon covers two teams from the Toppserien (Norway), one of the leagues in that study, but
with GPS and in training as well as in matches. Over 7,879 player-days (46 ranked players):

| | Men's threshold | Women's threshold |
|---|---|---|
| Days with at least one metre of sprint | 44% (> 25 km/h) | **67%** (> 23 km/h) |
| Median sprint distance per day | 0 m | **7.8 m** |
| Days with at least one high acceleration | 43% (> 3 m/s²) | **65%** (> 2.7 m/s²) |
| Median high accelerations per day | 0 | **1** |

- **Coverage: SkillCorner's result is found again.** With the men's thresholds, more than half
  of the days are at 0 for sprints and high accelerations; with the women's thresholds, two
  thirds of the days can be measured.
- **Ranking of players: little difference here.** The ranking by high accelerations is almost
  identical under both thresholds (rank correlation 0.96), and no player moves from the bottom
  quarter to the top half. SkillCorner works match by match, where rare efforts are often at 0;
  here, averages cover dozens of days per player, which smooths this effect.
- **Stability**: even with 20 days per player, the ranking does not repeat from one sample of
  days to another (correlation < 0.8), under either threshold. In training, sprint volume
  depends mostly on the content of the session, more than on the player.

The SoccerMon thresholds (16 and 20 km/h) and the men's thresholds are still computed and
exported for comparison (`outputs/tables/seuils_*.csv`).

![Men's and women's thresholds](docs/figures/seuils_couverture.png)

### Starters and non-starters: who makes up for the match load? (exploratory)

Question: over a full cycle (match day and the days until the next match), does a player who
did not start receive the same load as when she starts? SoccerMon gives neither line-ups nor
minutes played, so roles are inferred from the GPS (rule set before looking at the results):

- match day: at least 8 players of a team above 7 km;
- starter: one of the 11 longest distances of the team that day;
  non-starter: less than 5 km; cases in between are left out;
- comparison **within the same player** (at least 3 cycles in each role):
  37 players, 912 cycles (678 as a starter, 234 as a non-starter);
- 95% intervals by bootstrap over players (2,000 draws).

| Load over the cycle (non-starter / starter) | Ratio | 95% CI |
|---|---|---|
| Sprint | 0.50 | 0.34 – 0.78 |
| High intensity | 0.63 | 0.53 – 0.76 |
| Distance | 0.69 | 0.63 – 0.76 |
| High decelerations | 0.70 | 0.60 – 0.82 |
| High accelerations | 0.85 | 0.71 – 1.02 |

- **The gap is not made up**: on the training days after the match, a non-starter does as much
  as when she started (distance × 1.02; sprint × 0.82, interval 0.42 – 1.64). Over the cycle,
  she ends up with half the sprint distance.
- High accelerations are the least affected, sprints the most.

Limits: roles inferred from the GPS (a substitute who came on early may be classified as a
starter, which is why cases in between are excluded); two teams, one season; no information on
extra work done without GPS.

Script: `scripts/etude_non_titulaires.py` (output in `outputs/tables/non_titulaires_ratios.csv`).

![Starters and non-starters](docs/figures/non_titulaires.png)

## What the pipeline does

| Step | Content | File |
|---|---|---|
| Loading | reads the SoccerMon CSV files (one column per player), converts to long format, detects the teams automatically | `R/01_load.R` |
| Quality control | completeness by player and variable, out-of-range or non-numeric values, duplicates, consistency between the ACWR provided and the ACWR recomputed | `R/02_quality.R` |
| Indicators | sRPE, acute/chronic load (rolling and EWMA), ACWR, monotony, strain, wellness as individual z-scores, points of attention; level of the base (chronic / player's normal), ACWR of fast running and sprinting, context of the alerts | `R/03_load_metrics.R` |
| Visualisation | quality view, team view (weekly load), player view (load + ACWR, wellness), pre-injury profile | `R/04_figures.R` |
| Report | standalone HTML report for the staff | `report/rapport_charge.Rmd` |
| Dashboard | exports the data (`docs/data.js`) for the interactive web page `docs/index.html`, published with GitHub Pages | `R/05_dashboard.R` |
| Return to play | absences of at least 14 days (individual or collective), reference from the previous 28 days, week-by-week return curves (sRPE, high intensity, top speed, A-S profile) | `R/07_return.R` |
| Acceleration-speed profile | maximum acceleration per 0.2 m/s bin from the raw GPS, A0 / S0 fit (Morin et al., 2021) | `R/08_as_profile.R` (run by `run_gps.R`) |
| Men's / women's thresholds | coverage, stability of the ranking of players and hidden profiles by threshold | `R/09_thresholds.R` |
| Perceived load and GPS | share of sRPE explained by the GPS (mixed model with a player effect), day by day and session by session, indicator by indicator, own contribution, women's against men's thresholds; "Perceived load and GPS" block in the Research tab of the dashboard | `R/12_srpe_gps.R` |
| External load (GPS) | reads the ~10,000 GPS files (one per player and per day), total distance, SoccerMon, women's and men's speed bands, top speed held for 1 s, explosiveness (time to 19 km/h), top speed, accelerations and decelerations > 2 m/s² | `R/06_gps.R`, `run_gps.R` |

All thresholds (windows, ACWR zone, monotony, wellness threshold, minimum coverage) can be set
in `R/00_config.R`.

## Method choices

- **Days with no report**: worth 0 in SoccerMon. The analysis is limited to each player's active
  period; a day is "documented" if it has a load > 0 or a completed wellness questionnaire;
  **no alert below 70% of documented days** over 28 days.
- **Team context**: an ACWR alert is only issued if the player leaves the zone while the median
  of her team stays in it, with a gap of at least 0.2 (no alert during a collective break or return).
- **Persistence and episodes**: load alert on the 3rd consecutive day outside the zone, and
  consecutive alert days grouped into one episode, to limit alert fatigue. Wellness remains a
  signal of the day (no persistence required).
- **Suspicious values**: set to NA for the calculation, never corrected silently, and listed in
  `outputs/tables/qc_valeurs_suspectes.csv`.
- **EWMA ACWR** (Williams et al., 2017) rather than rolling averages alone, because it reacts
  less to isolated peaks. Both versions are computed.
- **Individualised wellness**: each item is compared with the player's *previous* 28 days
  (without the current day). A player who always answers 3/5 is not compared with a player who
  always answers 5/5.
- **GPS: one row per instant.** In the SoccerMon files, each GPS instant (10 Hz) is repeated
  ~10 times, because the accelerometer records at 100 Hz on separate rows. Only one row is kept
  per instant, otherwise distances would be multiplied by 10. Distance is integrated with the
  true time step between two measurements; signal gaps of more than one second are not filled,
  and their share is measured. Speeds > 36 km/h are removed, top speed is smoothed over 0.5 s.
- **Ratio and absolute values**: the player's normal is the median of her chronic load over the
  *previous* 365 days (days that can be read, 28 at least). Low base below 75%, high above 125%
  (adjustable).
- **GPS ACWR**: same 7-day / 28-day EWMA, in metres per day. A day with neither GPS nor reported
  load counts as 0 m (rest); a day with no GPS but a load > 0 is missing (session not recorded)
  and does not update the average. The ratio can only be read if at least 70% of the active days
  in the last 28 days have a GPS file: the sensor is worn in only ~60% of reported sessions.
- **Points of attention, not predictions**: the ACWR is debated in the literature
  (Impellizzeri et al., 2020). Here it is used as a marker of load progression.

## Running the project

### 1. Requirements
R ≥ 4.2 and the packages:
```r
install.packages(c("dplyr", "tidyr", "readr", "purrr", "stringr",
                   "ggplot2", "scales", "rmarkdown", "knitr", "jsonlite",
                   "arrow"))   # arrow: reads the GPS files (parquet)
```

### 2. Data
Download **only the subjective part** of SoccerMon (about 10 MB; the GPS part is about 92 GB)
from Zenodo, DOI [10.5281/zenodo.10033832](https://doi.org/10.5281/zenodo.10033832), then unzip
the archive into `data/raw/`. The loader looks for the files (`daily_load.csv`,
`fatigue.csv`, …) in every subfolder.

**GPS (optional).** Download the 4 `objective-*.zip` archives (~99 GB), unzip them into a folder
**outside the repository** (for example `~/Desktop/SoccerMon_GPS`), then run only once:
```bash
Rscript run_gps.R ~/Desktop/SoccerMon_GPS
```
The script reads each file only once, in parallel (10 to 30 min depending on the machine), can be
interrupted and restarted without redoing everything, and writes into `data/processed/`:
- `gps_daily.csv`: one row per player and per day, with the SoccerMon (16 / 20 km/h), women's
  (13 / 19 / 23 km/h, 1.4 / 2.7 m/s²) and men's (25 km/h, 3 m/s²) thresholds, top speed held for
  1 s and explosiveness;
- `as_sessions.csv`: maximum acceleration per speed bin and per session (acceleration-speed
  profile of the "Return to play" module).

These tables are versioned in the repository: the rest of the pipeline no longer needs the 99 GB.

### 3. Run
```bash
Rscript run_pipeline.R
# or with another data folder:
SOCCERMON_DIR=/path/to/soccermon Rscript run_pipeline.R
```
Outputs: `outputs/rapport_charge.html`, `outputs/figures/`, `outputs/tables/`, and the dashboard
in `docs/` (open `docs/index.html` in a browser).

The figures in this README (`docs/figures/`) are produced from `docs/data.js`, with the visual
identity of the portfolio: `python3 scripts/figures_charte.py`
(matplotlib, pandas; the DM Serif Display and Lato fonts are downloaded on first run).

Players appear under short names (A-01, B-01…) given in their order of arrival in the data; the
match with the SoccerMon identifiers is in `outputs/tables/correspondance_joueuses.csv`.

### Testing without the data
```bash
Rscript tests/make_test_data.R            # SYNTHETIC dataset in the SoccerMon format
Rscript tests/make_test_gps.R             # synthetic GPS (≈ 1.5 GB of CSV)
Rscript run_gps.R data/test_gps
SOCCERMON_DIR=data/test Rscript run_pipeline.R
```
Results obtained on this test set have no sporting value. It is only used to check that the code
runs.

## Limits and next steps

- **Self-reported** injuries (minor or major pain), with no medical diagnosis.
- **Descriptive** pre-injury analysis. Next step: compare with windows without injury, using a
  mixed model (random player effect).
- GPS: the heart rate recorded cannot be used (no belt in most sessions); no distinction between
  training and matches in the files.
- GPS ACWR computed, but **no alert yet** on this indicator: thresholds to be defined with the
  staff (risk of multiplying alerts).
- Next step: microcycle context (match day −1, +1) to read the load by day of the week, if match
  dates can be identified.

## References

- SkillCorner (2026). *Women's Football: Dedicated Data, Smarter Decisions*, public webinar of 12 October 2026 (women's speed and acceleration thresholds).
- Morin J.-B. et al. (2021). In situ profiling of acceleration-speed. *Sports Biomechanics*.
- Midoglu C. et al. (2024). *A large-scale multivariate soccer athlete health, performance, and position monitoring dataset.* Scientific Data, 11, 553.
- Foster C. (1998). Monitoring training in athletes with reference to overtraining syndrome. *MSSE*.
- Foster C. et al. (2001). A new approach to monitoring exercise training. *JSCR*.
- Williams S. et al. (2017). Better way to determine the acute:chronic workload ratio? *BJSM*.
- Gabbett T. (2016). The training–injury prevention paradox. *BJSM*.
- Impellizzeri F. et al. (2020). Acute:chronic workload ratio: conceptual issues and fundamental pitfalls. *IJSPP*.

---
Julie Landrevie · [Portfolio](https://bit.ly/julie-landrevie-notion) · [LinkedIn](https://www.linkedin.com/in/julie-landrevie/)
