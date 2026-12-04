# Rally Map, step 1: prepare the shot table.
# Reads the private trajectories export and writes the small public table
# the app uses. Run from shiny/rally-map:  Rscript data-raw/prepare.R
#
# One row per shot. Court coordinates are in feet: x runs 0 to 20 across
# the court, y runs 0 to 44 along it, and the net is at y = 22.

src <- "~/Claude Projects/Pro_pickleball_stats/data/hit_events/trajectories.csv"
raw <- read.csv(src, stringsAsFactors = FALSE, na.strings = c("", "NA"))

# Teams become "Team 1" and "Team 2" in order of first appearance, so no
# names are written to the public file.
team_levels <- unique(na.omit(raw$team))

shots <- data.frame(
  game        = raw$game,
  rally       = raw$rally_id,
  shot_n      = raw$n,
  role        = raw$role,                      # serve, return, third, ...
  team        = paste("Team", match(raw$team, team_levels)),
  from_x      = raw$ax,                        # where the ball was hit
  from_y      = raw$ay,
  to_x        = raw$bx,                        # where it bounced or was hit next
  to_y        = raw$by,
  to_kind     = raw$b_kind,                    # bounce, volley, out, unknown
  from_source = raw$from_src,                  # model or none
  to_source   = raw$to_src,                    # human, model, or none
  flight_s    = round(raw$flight_frames / raw$fps, 3),   # time in the air
  distance_ft = raw$distance_ft,
  speed_mph   = raw$avg_speed_mph,
  to_zone     = raw$b_zone,                    # nvz, transition, back
  to_third    = raw$b_third                    # left, middle, right
)
shots$team[is.na(raw$team)] <- NA

# A point more than 15 ft outside the court is almost surely a tracking
# error. Keep the row, but mark it so the app can leave it off the map.
off <- function(x, y) !is.na(x) & (x < -15 | x > 35 | y < -15 | y > 59)
shots$far_off <- off(shots$from_x, shots$from_y) | off(shots$to_x, shots$to_y)

dir.create("data", showWarnings = FALSE)
write.csv(shots, "data/shots.csv", row.names = FALSE)

# Summary to read before building anything on top of this table.
has_from <- !is.na(shots$from_x)
has_to   <- !is.na(shots$to_x)
cat("Shots:", nrow(shots), " Rallies:", nrow(unique(shots[c("game", "rally")])), "\n")
cat("\nShots per game:\n");               print(table(shots$game))
cat("\nWhere the hit point came from:\n"); print(table(shots$from_source, useNA = "ifany"))
cat("\nWhere the landing point came from:\n"); print(table(shots$to_source, useNA = "ifany"))
cat("\nLanding kind:\n");                 print(table(shots$to_kind, useNA = "ifany"))
cat("\nShots with both ends (drawable as an arrow):", sum(has_from & has_to), "\n")
cat("Shots with a landing point only:", sum(!has_from & has_to), "\n")
cat("Shots with neither end:", sum(!has_from & !has_to), "\n")
cat("Shots marked far off the court:", sum(shots$far_off), "\n")
cat("Rallies where every shot has both ends:",
    sum(tapply(has_from & has_to, paste(shots$game, shots$rally), all)), "\n")
