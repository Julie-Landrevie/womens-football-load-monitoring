# =============================================================================
# 00_config.R — Paramètres du pipeline
# Tous les seuils sont réglables ici : ce sont des points d'attention pour le
# staff, pas des prédicteurs de blessure (cf. README, section Limites).
# =============================================================================

CONFIG <- list(
  # Dossier contenant les données SoccerMon (partie subjective) téléchargées
  # depuis Zenodo (DOI 10.5281/zenodo.10033832). Le chargeur cherche les
  # fichiers récursivement, l'arborescence exacte importe peu.
  data_dir   = Sys.getenv("SOCCERMON_DIR", "data/raw"),
  output_dir = "outputs",

  # Format de date des CSV SoccerMon (colonne "Date", ex. 24.06.2020)
  date_formats = c("%d.%m.%Y", "%Y-%m-%d", "%d/%m/%Y"),

  # Fenêtres de calcul (jours)
  acute_window   = 7,
  chronic_window = 28,

  # ACWR : zone de référence souvent citée (Gabbett 2016). Débattue dans la
  # littérature (Impellizzeri et al. 2020) : on l'utilise comme repère visuel.
  acwr_low  = 0.8,
  acwr_high = 1.5,

  # Monotonie (Foster 1998) : > 2 = peu de variation de charge sur la semaine
  monotony_high = 2,

  # Limiter la "fatigue d'alerte" (un staff qui reçoit trop d'alertes ne les
  # lit plus) :
  #  - persistance : une alerte de charge (ACWR, monotonie) n'est émise
  #    qu'après N jours consécutifs hors zone ;
  #  - écart à l'équipe : l'ACWR de la joueuse doit s'écarter d'au moins
  #    `team_margin` de la médiane de son équipe ce jour-là ;
  #  - les alertes sont comptées en épisodes (jours consécutifs = 1 épisode).
  alert_persistence = 3,
  team_margin       = 0.2,

  # Wellness : z-score individuel (référence glissante propre à la joueuse)
  wellness_baseline_window = 28,
  wellness_baseline_min    = 10,   # nb min de jours pour établir la référence
  wellness_z_alert         = -1.5,

  # Qualité des données : couverture minimale des 28 derniers jours pour
  # considérer l'ACWR comme interprétable
  min_coverage_chronic = 0.7,

  # Valeurs absolues à côté du ratio : un même ACWR peut correspondre à des
  # expositions très différentes. La charge chronique est comparée à la
  # « normale » de la joueuse (médiane de sa charge chronique sur l'année
  # précédente, jours interprétables uniquement).
  base_window   = 365,
  base_min_days = 28,     # nb min de jours pour établir la normale
  base_low      = 0.75,   # base « basse » : chronique < 75 % de sa normale
  base_high     = 1.25,   # base « haute » : chronique > 125 % de sa normale

  # ACWR GPS (haute intensité et sprint, seuils féminins par défaut) : part minimale des jours
  # actifs des 28 derniers jours (charge > 0 ou GPS) qui ont un fichier GPS
  min_coverage_gps = 0.7,

  # Retour au jeu (07_return.R)
  return_min_absence      = 14,  # jours consécutifs sans charge ni GPS = absence
  return_baseline_days    = 28,  # référence : les 28 jours avant l'absence
  return_weeks            = 8,   # semaines suivies après la reprise
  return_min_gps_coverage = 0.6, # part minimale des jours actifs avec GPS (référence et semaine)

  # Retour au jeu par critères (10_return_criteria.R) : jalons au jour près
  return_milestone_window = 7,          # jours de la fenêtre glissante (J7 au plus tôt)
  return_milestone_levels = c(0.9, 1),  # jalons : 90 % puis 100 % de la référence
  return_follow_days      = 56,         # suivi après la reprise (= return_weeks x 7)
  # Vitesse max : référence et nombre minimal de séances GPS dans la fenêtre.
  # Test du 27/10/2026 sur des semaines sans absence (1 935 fenêtres, 61 joueuses) :
  # faux déficit (< 90 %) 12 % avec la médiane des maxima hebdomadaires, 19 % avec
  # la moyenne des 3 meilleures séances (SkillCorner), 27 % avec le maximum sur
  # 28 jours ; avec 1-2 séances dans la fenêtre, 39 % même avec la médiane, contre
  # 6 % à partir de 3 séances.
  # Test du 03/12/2026 (scripts/test_vmax_reference.R, mêmes fenêtres) : la
  # « meilleure moitié des séances » (Repeatable Max Speed, Hudl StatsBomb),
  # comparée de façon symétrique (même calcul sur la fenêtre et la référence,
  # arrondi vers le bas), fait aussi bien que la médiane des maxima
  # hebdomadaires sur les faux déficits (11,7 % contre 11,6 % ; 5,9 % contre
  # 5,8 % à partir de 3 séances), un peu mieux sur la dispersion (82 % des
  # fenêtres à ±10 % contre 80 %) et sur la détection d'un déficit simulé de
  # 15 % (85 % contre 81 %). Gain trop faible pour changer la référence par défaut.
  return_vmax_ref          = "median_weekly",  # ou "top3", ou "best_half"
  return_vmax_half_round   = "floor",  # "best_half", nombre impair de séances : "floor" ou "ceil"
  return_vmax_min_sessions = 3,

  # Effort relatif à l'opportunité (11_opportunity.R)
  opp_min_players = 8,    # joueuses de champ avec GPS le même jour, sinon pas d'indice
  opp_gk_vmax     = 20,   # km/h : vitesse max médiane sous ce seuil = gardienne probable
  opp_group_level = 0.9,  # jalon « sa place dans le groupe » : indice relatif sur 7 jours
                          # >= 90 % de son indice relatif des 28 jours avant l'absence
  opp_min_base_days = 6,  # jours GPS minimum avant l'absence pour établir cet indice

  # Charge perçue et GPS (12_srpe_gps.R) : seuils masculins ou féminins ?
  sg_min_duration = 10,   # minutes GPS minimum pour garder un jour
  sg_rpe_range    = c(1, 10),  # RPE implicite (sRPE / durée GPS) jugée cohérente
  sg_match_min_reports = 3,    # joueuses notant leur performance le même jour = vrai match
  # Jour de match estimé (modules B et C) : médiane d'équipe de la distance
  # totale > 7 km (au moins `opp_min_players` joueuses avec GPS). Vérifié le
  # 18/11/2026 sur les 24 matchs notés avec GPS (game-performance.csv) :
  # 23 retrouvés (96 %), 91 % de vrais matchs parmi les jours marqués
  # d'août à octobre 2021 ; l'ancienne règle « jour le plus chargé de la
  # semaine » n'en retrouvait que 75 % (elle rate les matchs en semaine).
  match_team_km = 7,

  # Profil accélération-vitesse (08_as_profile.R, Morin et al. 2021)
  as_min_speed  = 3,    # m/s : ajustement au-delà de cette vitesse
  as_min_points = 8,    # tranches de 0,2 m/s minimum pour ajuster la droite
  as_min_r2     = 0.6,  # qualité minimale de l'ajustement

  # Bornes plausibles par variable (contrôle qualité). Échelles d'après
  # Midoglu et al. 2024 (Scientific Data), tableau 1.
  valid_ranges = list(
    daily_load     = c(0, 3000),   # UA (sRPE = RPE x minutes, cumul journalier)
    fatigue        = c(1, 5),
    mood           = c(1, 5),
    readiness      = c(0, 10),
    sleep_duration = c(0, 16),     # heures
    sleep_quality  = c(1, 5),
    soreness       = c(1, 5),
    stress         = c(1, 5)
  ),

  # Sens des échelles wellness (TRUE = une valeur haute est favorable).
  # Dans l'application PMSys, 5 = état le plus favorable pour ces items :
  # À VÉRIFIER sur la documentation PMSys avant toute interprétation.
  wellness_higher_is_better = c(
    fatigue = TRUE, mood = TRUE, readiness = TRUE, sleep_quality = TRUE,
    soreness = TRUE, stress = TRUE
  )
)

# Variables journalières (un CSV par variable, colonnes = joueuses)
DAILY_VARS <- c("daily_load", "atl", "weekly_load", "monotony", "strain",
                "acwr", "ctl28", "ctl42",
                "fatigue", "mood", "readiness", "sleep_duration",
                "sleep_quality", "soreness", "stress")

WELLNESS_VARS <- c("fatigue", "mood", "readiness", "sleep_quality",
                   "soreness", "stress")
