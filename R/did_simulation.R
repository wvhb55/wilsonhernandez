# ==============================================================================
# Difference-in-Differences (DiD) Simulation
# ==============================================================================

library(ggplot2)

set.seed(42)

# --- Parameters ---------------------------------------------------------------
n <- 500            # units per group
periods <- 2        # pre (0) and post (1)
beta_0 <- 5         # baseline outcome (intercept)
beta_treat <- 1     # level difference for treated group
beta_post <- 2      # time trend common to both groups
tau <- 3             # true treatment effect (the DiD estimate should recover this)

# --- Simulate data ------------------------------------------------------------
group <- rep(c(0, 1), each = n * periods)     # 0 = control, 1 = treated
time  <- rep(rep(c(0, 1), each = n), times = 2)  # 0 = pre, 1 = post

y <- beta_0 +
  beta_treat * group +
  beta_post  * time +
  tau * group * time +
  rnorm(length(group), sd = 1)

df <- data.frame(
  unit  = seq_along(y),
  group = factor(group, labels = c("Control", "Treated")),
  time  = factor(time,  labels = c("Pre", "Post")),
  y     = y
)

# --- DiD estimation via OLS ---------------------------------------------------
did_model <- lm(y ~ group * time, data = df)

cat("===== DiD Regression Results =====\n\n")
print(summary(did_model))

cat("\n---------------------------------------------------\n")
cat(sprintf("True treatment effect (tau):      %.1f\n", tau))
cat(sprintf("Estimated DiD coefficient:        %.4f\n", coef(did_model)["groupTreated:timePost"]))
cat(sprintf("Std. error:                       %.4f\n", summary(did_model)$coefficients["groupTreated:timePost", "Std. Error"]))
cat(sprintf("p-value:                          %.2e\n", summary(did_model)$coefficients["groupTreated:timePost", "Pr(>|t|)"]))
cat("---------------------------------------------------\n")

# --- Manual DiD calculation ---------------------------------------------------
means <- tapply(df$y, list(df$group, df$time), mean)
did_manual <- (means["Treated", "Post"] - means["Treated", "Pre"]) -
  (means["Control", "Post"] - means["Control", "Pre"])

cat(sprintf("\nManual DiD (from group means):    %.4f\n", did_manual))

# --- Group means table --------------------------------------------------------
cat("\nGroup means:\n")
print(round(means, 3))

# --- Visualization ------------------------------------------------------------
means_df <- data.frame(
  group = rep(rownames(means), ncol(means)),
  time  = rep(colnames(means), each = nrow(means)),
  y     = as.vector(means)
)
means_df$time <- factor(means_df$time, levels = c("Pre", "Post"))

p <- ggplot(means_df, aes(x = time, y = y, color = group, group = group)) +
  geom_point(size = 4) +
  geom_line(linewidth = 1.2) +
  labs(
    title = "Difference-in-Differences",
    subtitle = sprintf("True effect = %.1f | Estimated effect = %.2f", tau, did_manual),
    x = "Period",
    y = "Outcome (Y)",
    color = "Group"
  ) +
  theme_minimal(base_size = 14)

ggsave("R/did_plot.png", plot = p, width = 7, height = 5, dpi = 150)
cat("\nPlot saved to R/did_plot.png\n")
