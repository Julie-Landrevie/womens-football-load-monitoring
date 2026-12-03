# =============================================================================
# scripts/test_vmax_reference.R — Quelle référence de vitesse max pour juger
# une reprise ? Test sur des semaines SANS absence (GPS seul).
#
# Rscript scripts/test_vmax_reference.R     (depuis la racine du dépôt)
#
# Principe (protocole du 27/10/2026) : une joueuse qui s'entraîne normalement
# devrait être à ~100 % de sa référence. Toute fenêtre sous 90 % est donc un
# « faux déficit ». On compare plusieurs références (28 jours avant la fenêtre) :
#   - médiane des maxima hebdomadaires (référence actuelle de 10_return_criteria.R) ;
#   - moyenne des 3 meilleures séances (SkillCorner), et sa version symétrique ;
#   - maximum sur 28 jours ;
#   - « meilleure moitié des séances » : moyenne de la moitié la plus haute des
#     maxima par séance, d'après la méthode Repeatable Max Speed de Hudl StatsBomb
#     (W. Sparkes, « Hudl Physical Metrics: Introducing Repeatable Max Speed »,
#     11/11/2026). Version asymétrique (fenêtre = maximum) et symétrique (même
#     calcul sur la fenêtre), arrondi vers le bas ou vers le haut si le nombre
#     de séances est impair.
#
# Indicateurs par référence :
#   - faux_deficits_pct : part des fenêtres sous 90 % (à minimiser) ;
#   - ratio_median_pct  : doit rester proche de 100 % (une référence trop basse
#     réduit les faux déficits sans être meilleure) ;
#   - iqr_pct, dans_10pct : dispersion autour de 100 % ;
#   - detecte_deficit15_pct : part des fenêtres sous 90 % quand on simule un
#     vrai déficit de 15 % (fenêtre x 0,85) : sensibilité.
# Puis : par nombre de séances dans la fenêtre, sur 14 jours, et en ne gardant
# que les séances d'au moins 45 ou 60 minutes ; et vitesse max selon la durée
# de la séance (Hudl : environ 0,9 km/h de moins sous 60 minutes, en masculin).
#
# Fenêtres : 7 jours consécutifs, sans chevauchement, à partir du 29e jour de
# données de chaque joueuse ; référence = 28 jours précédents ; aucune
# interruption du GPS de 14 jours ou plus sur les 35 jours ; au moins une
# séance dans la fenêtre et au moins deux semaines de référence avec GPS.
# Joueuses de champ : vitesse max médiane >= opp_gk_vmax (20 km/h).
#
# Sorties : outputs/tables/vmax_reference_test.csv,
#           outputs/tables/vmax_duree_seances.csv
# =============================================================================

source("R/00_config.R")
gps <- read.csv("data/processed/gps_daily.csv", stringsAsFactors = FALSE)
gps$date <- as.Date(gps$date)
gps <- gps[!is.na(gps$vmax_1s_kmh), ]
gps$day <- as.integer(gps$date)
med_player <- tapply(gps$vmax_1s_kmh, gps$player, median)
field <- names(med_player)[med_player >= CONFIG$opp_gk_vmax]
gps <- gps[gps$player %in% field, ]

best_half <- function(x, round = c("floor", "ceil")) {
  round <- match.arg(round)
  n <- length(x)
  if (n == 0) return(NA_real_)
  k <- if (round == "ceil") ceiling(n / 2) else max(1, n %/% 2)
  mean(sort(x, decreasing = TRUE)[seq_len(k)])
}
top_mean <- function(x, k = 3) if (length(x) >= k) mean(sort(x, decreasing = TRUE)[1:k]) else NA_real_

#' Fenêtres sans absence : une ligne par fenêtre, avec les séances de la
#' fenêtre et de la référence
make_windows <- function(g_all, win = 7, base = 28, max_gap = 14, min_duration = 0) {
  out <- list()
  for (p in unique(g_all$player)) {
    g <- g_all[g_all$player == p & g_all$duration_min >= min_duration, ]
    if (nrow(g) == 0) next
    g <- g[order(g$day), ]
    t <- min(g$day) + base
    while (t + win - 1 <= max(g$day)) {
      b0 <- t - base; w1 <- t + win - 1
      seg <- g$day[g$day >= b0 & g$day <= w1]
      ok <- length(seg) > 0 && max(diff(c(b0 - 1, seg, w1 + 1)) - 1) < max_gap
      ib <- g$day >= b0 & g$day < t
      iw <- g$day >= t & g$day <= w1
      if (ok && any(ib) && any(iw)) {
        bd <- g$day[ib]; bv <- g$vmax_1s_kmh[ib]
        wk <- unlist(lapply(0:(base %/% 7 - 1), function(j) {
          s <- bd >= b0 + 7 * j & bd < b0 + 7 * j + 7
          if (any(s)) max(bv[s]) else NULL
        }))
        if (length(wk) >= 2)
          out[[length(out) + 1]] <- list(player = p, start = t, ws = g$vmax_1s_kmh[iw], bs = bv,
                                         med_weekly = median(wk))
      }
      t <- t + win
    }
  }
  out
}

#' Ratio fenêtre / référence pour chaque méthode ; `shrink` simule un déficit
ratios <- function(w, shrink = 1) {
  ws <- w$ws * shrink; bs <- w$bs
  c(`médiane des maxima hebdomadaires (actuelle)` = max(ws) / w$med_weekly,
    `moyenne des 3 meilleures séances`            = max(ws) / top_mean(bs),
    `maximum sur 28 jours`                        = max(ws) / max(bs),
    `3 meilleures séances, symétrique`            = top_mean(ws) / top_mean(bs),
    `meilleure moitié, asymétrique (arrondi haut)` = max(ws) / best_half(bs, "ceil"),
    `meilleure moitié, asymétrique (arrondi bas)`  = max(ws) / best_half(bs, "floor"),
    `meilleure moitié, symétrique (arrondi haut)`  = best_half(ws, "ceil") / best_half(bs, "ceil"),
    `meilleure moitié, symétrique (arrondi bas)`   = best_half(ws, "floor") / best_half(bs, "floor"))
}

summarise_windows <- function(wins, label) {
  if (length(wins) == 0) return(NULL)
  r1 <- do.call(rbind, lapply(wins, ratios))
  r2 <- do.call(rbind, lapply(wins, ratios, shrink = 0.85))
  do.call(rbind, lapply(colnames(r1), function(m) {
    x <- r1[, m]; x <- x[!is.na(x)]; y <- r2[, m]; y <- y[!is.na(y)]
    data.frame(test = label, reference = m, fenetres = length(x),
               faux_deficits_pct = round(100 * mean(x < 0.9), 1),
               ratio_median_pct = round(100 * median(x), 1),
               iqr_pct = round(100 * unname(diff(quantile(x, c(0.25, 0.75)))), 1),
               dans_10pct = round(100 * mean(x >= 0.9 & x <= 1.1), 1),
               detecte_deficit15_pct = round(100 * mean(y < 0.9), 1),
               check.names = FALSE)
  }))
}

n_sessions <- function(wins) vapply(wins, function(w) length(w$ws), integer(1))

w7 <- make_windows(gps)
cat(sprintf("Joueuses de champ : %d · fenêtres de 7 jours sans absence : %d\n", length(field), length(w7)))
res <- rbind(
  summarise_windows(w7, "7 jours"),
  summarise_windows(w7[n_sessions(w7) <= 2], "7 jours, 1-2 séances"),
  summarise_windows(w7[n_sessions(w7) >= 3], "7 jours, 3 séances ou plus"),
  summarise_windows(make_windows(gps, win = 14), "14 jours"),
  summarise_windows(make_windows(gps, min_duration = 45), "7 jours, séances >= 45 min"),
  summarise_windows(make_windows(gps, min_duration = 60), "7 jours, séances >= 60 min"))

# Vitesse max selon la durée de la séance (chaque joueuse comparée à sa médiane)
gps$rel <- gps$vmax_1s_kmh / ave(gps$vmax_1s_kmh, gps$player, FUN = median)
gps$duree <- cut(gps$duration_min, c(0, 30, 45, 60, Inf), right = FALSE,
                 labels = c("< 30 min", "30-45 min", "45-60 min", ">= 60 min"))
dur <- do.call(rbind, lapply(split(gps, gps$duree), function(d)
  data.frame(duree = as.character(d$duree[1]), seances = nrow(d),
             vmax_kmh_mediane = round(median(d$vmax_1s_kmh), 2),
             vmax_relative_mediane_pct = round(100 * median(d$rel), 1))))

dir.create("outputs/tables", recursive = TRUE, showWarnings = FALSE)
write.csv(res, "outputs/tables/vmax_reference_test.csv", row.names = FALSE)
write.csv(dur, "outputs/tables/vmax_duree_seances.csv", row.names = FALSE)

old <- options(width = 200)
cat("\n== Faux déficits (< 90 %) et sensibilité, par référence ==\n")
print(res[res$test %in% c("7 jours", "7 jours, 3 séances ou plus"), ], row.names = FALSE)
cat("\n== Autres découpages : voir outputs/tables/vmax_reference_test.csv ==\n")
cat("\n== Vitesse max selon la durée de la séance ==\n")
print(dur, row.names = FALSE)
options(old)
