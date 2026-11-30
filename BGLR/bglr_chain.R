.libPaths(c("/scratch/pawsey1157/rtrivedi/Rlibs", .libPaths()))

install.packages("BGLR")

library(BGLR)

args <- commandArgs(trailingOnly = TRUE)
seed <- as.integer(args[1])
if (length(args) < 1 || is.na(seed)) {
  stop("No valid seed supplied. Usage: Rscript bglr_chain.R SEED [NITER] [BURNIN]")
}
nIter  <- if (length(args) >= 2) as.integer(args[2]) else 12000
burnIn <- if (length(args) >= 3) as.integer(args[3]) else 2000
thin   <- 10

work_dir <- "/scratch/pawsey1157/rtrivedi/bglr_run2"

dat <- readRDS(file.path(work_dir, "bglr_input.rds"))
X <- dat$X
Y <- dat$Y

ETA <- list(list(X = X, model = "BL"))

cat("Seed:", seed, " nIter:", nIter, " burnIn:", burnIn, " thin:", thin, "\n")

set.seed(seed)
fit <- BGLR(y = Y, ETA = ETA, response_type = "gaussian",
            nIter = nIter, burnIn = burnIn, thin = thin,
            saveAt = file.path(work_dir, paste0("chain", seed, "_")),
            verbose = TRUE)

# Record the settings for the paper
cat("\n--- Settings used ---\n")
cat("model:", fit$ETA[[1]]$model, "\n")
cat("lambda type:", fit$ETA[[1]]$type, "\n")
cat("shape:", fit$ETA[[1]]$shape, " rate:", fit$ETA[[1]]$rate, " max:", fit$ETA[[1]]$max, "\n")
cat("df0:", fit$df0, " S0:", fit$S0, "\n")
cat("thin:", fit$thin, " nIter:", fit$nIter, " burnIn:", fit$burnIn, "\n")
cat("posterior mean varE:", fit$varE, "\n")
cat("n:", length(Y), " p:", ncol(X), "\n")

saveRDS(fit, file.path(work_dir, paste0("fit_chain", seed, ".rds")))
