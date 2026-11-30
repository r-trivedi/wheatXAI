.libPaths(c("/scratch/pawsey1157/rtrivedi/Rlibs", .libPaths()))
library(ggplot2)
library(caret)     # only for confusionMatrix(); install into Rlibs if missing

work_dir <- "/scratch/pawsey1157/rtrivedi/bglr_run2"
setwd(work_dir)

# --- Load data and pool the three chains ---
dat    <- readRDS("bglr_input.rds")
y_true <- dat$Y

fits   <- lapply(1:3, function(s) readRDS(paste0("fit_chain", s, ".rds")))
y_pred <- Reduce(`+`, lapply(fits, function(f) f$yHat)) / 3   # posterior-mean predictions, pooled
stopifnot(length(y_true) == length(y_pred))

cat("cor(Y, yHat):", cor(y_true, y_pred), "\n")
cat("Between-chain agreement of yHat:",
    cor(fits[[1]]$yHat, fits[[2]]$yHat), cor(fits[[1]]$yHat, fits[[3]]$yHat), "\n")

# --- Metrics ---
r2    <- function(y, yhat) 1 - sum((y - yhat)^2) / sum((y - mean(y))^2)
rmse  <- function(y, yhat) sqrt(mean((y - yhat)^2))
rmspe <- function(y, yhat) sqrt(mean(((y - yhat) / y)^2, na.rm = TRUE)) * 100

metrics <- data.frame(
  Metric = c("R2", "RMSE", "RMSPE (%)"),
  Value  = c(r2(y_true, y_pred), rmse(y_true, y_pred), rmspe(y_true, y_pred))
)
print(metrics)

# --- Bootstrap CIs ---
set.seed(42)
boot_ci <- function(metric_fun, y, yhat, n_boot = 1000, ci = 0.95) {
  n <- length(y)
  vals <- replicate(n_boot, {
    idx <- sample.int(n, n, replace = TRUE)
    metric_fun(y[idx], yhat[idx])
  })
  vals <- vals[is.finite(vals)]
  q <- quantile(vals, c((1 - ci) / 2, 1 - (1 - ci) / 2))
  data.frame(Mean = mean(vals), Lower = q[[1]], Upper = q[[2]])
}
ci_df <- rbind(
  cbind(Metric = "R2",        boot_ci(r2,    y_true, y_pred)),
  cbind(Metric = "RMSE",      boot_ci(rmse,  y_true, y_pred)),
  cbind(Metric = "RMSPE (%)", boot_ci(rmspe, y_true, y_pred))
)
print(ci_df)

# --- Predicted vs actual with +/-10% lines ---
df_plot <- data.frame(y_true, y_pred)
p1 <- ggplot(df_plot, aes(x = y_true, y = y_pred)) +
  geom_point(alpha = 0.5, color = "#1f77b4") +
  geom_abline(slope = 1,   intercept = 0, linetype = "dashed", color = "red") +
  geom_abline(slope = 1.1, intercept = 0, linetype = "dotted", color = "green") +
  geom_abline(slope = 0.9, intercept = 0, linetype = "dotted", color = "green") +
  labs(title = sprintf("BGLR Predicted vs Actual (R2 = %.3f)", r2(y_true, y_pred)),
       x = "Actual Yield (t/ha)", y = "Predicted Yield (t/ha)") +
  theme_minimal()
ggsave("pred_vs_actual.png", p1, width = 7, height = 6, dpi = 300)

# --- Low / Medium / High bins (cut points from the actual yields) ---
quantiles <- quantile(y_true, probs = c(0.33, 0.66))
print(sprintf("Low: < %.3f | Medium: %.3f - %.3f | High: > %.3f",
              quantiles[1], quantiles[1], quantiles[2], quantiles[2]))

df_plot$YieldBin <- cut(y_true, breaks = c(-Inf, quantiles, Inf),
                        labels = c("Low", "Medium", "High"))
df_plot$PredBin  <- cut(y_pred, breaks = c(-Inf, quantiles, Inf),
                        labels = c("Low", "Medium", "High"))

# --- Residuals by bin ---
p2 <- ggplot(df_plot, aes(x = YieldBin, y = y_pred - y_true, fill = YieldBin)) +
  geom_boxplot(alpha = 0.7) +
  labs(title = "Residuals by Yield Category",
       x = "True Yield Category", y = "Residual (Pred - Actual)") +
  theme_minimal()
ggsave("residuals_by_bin.png", p2, width = 7, height = 5, dpi = 300)

# --- Confusion matrices ---
conf <- table(True = df_plot$YieldBin, Predicted = df_plot$PredBin)
cat("\nCounts:\n");          print(conf)
cat("\nRow percentages:\n"); print(round(prop.table(conf, margin = 1) * 100, 1))
print(confusionMatrix(conf))

# --- Error distribution ---
png("error_boxplot.png", width = 1200, height = 1000, res = 200)
boxplot(y_pred - y_true, main = "Prediction Error Distribution (Pred - Actual)",
        ylab = "Error", col = "lightblue")
dev.off()
