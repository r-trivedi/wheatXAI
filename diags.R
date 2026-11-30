.libPaths(c("/scratch/pawsey1157/rtrivedi/Rlibs", .libPaths()))
library(coda)
setwd("/scratch/pawsey1157/rtrivedi/bglr_run2")

read_par <- function(seed, f) mcmc(scan(paste0("chain", seed, "_", f), quiet = TRUE))
chains <- function(f) mcmc.list(lapply(1:3, read_par, f = f))

varE   <- chains("varE.dat")
lambda <- chains("ETA_1_lambda.dat")
mu     <- chains("mu.dat")

gelman.diag(varE); gelman.diag(lambda); gelman.diag(mu)
effectiveSize(varE); effectiveSize(lambda); effectiveSize(mu)
geweke.diag(varE); geweke.diag(lambda)

png("trace_lambda.png", width = 1600, height = 800, res = 150)
plot(lambda)
dev.off()
