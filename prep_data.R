.libPaths(c("/scratch/pawsey1157/rtrivedi/Rlibs", .libPaths()))

install.packages("vcfR")

library(vcfR)

work_dir <- "/scratch/pawsey1157/rtrivedi/bglr_run2"

## ---- 1. Genotypes ----
wheat_data <- read.vcfR("/scratch/pawsey1157/rtrivedi/dataset/original-data/SNPs_phased.vcf")

gt <- as.data.frame(wheat_data@gt[, -1])
gt <- lapply(gt, as.numeric)
IDs <- wheat_data@fix[, 3]
gt <- as.data.frame(lapply(gt, unlist))
rownames(gt) <- IDs
gt <- t(gt)
X_all <- as.matrix(gt)

## ---- 2. Yield data and outlier removal ----
yield_data <- read.csv("/scratch/pawsey1157/rtrivedi/dataset/GIDs_GRYLD.csv")

## ---- 3. Match yield records to genotypes ----
Y <- yield_data$Yield
GID <- yield_data$GID

matching_idx <- which(GID %in% rownames(X_all))
X <- X_all[GID[matching_idx], ]
Y <- Y[matching_idx]

## ---- 4. Sanity checks (these numbers go in the paper) ----
cat("n records used:", length(Y), "\n")
cat("n unique GIDs:", length(unique(GID[matching_idx])), "\n")
cat("p markers:", ncol(X), "\n")
cat("NAs in X:", sum(is.na(X)), "\n")
cat("NAs in Y:", sum(is.na(Y)), "\n")
cat("Unique X values:", head(sort(unique(as.vector(X))), 10), "\n")
cat("Yield summary:\n"); print(summary(Y))

if (sum(is.na(X)) > 0 || sum(is.na(Y)) > 0) stop("NAs present: fix before running BGLR")

col_means <- colMeans(X)
X <- sweep(X, 2, col_means, "-")     # centre each marker column; no scaling
cat("Markers centred. Mean of column means after centring:", mean(colMeans(X)), "\n")
saveRDS(col_means, file.path(work_dir, "marker_means.rds"))

saveRDS(list(X = X, Y = Y), file.path(work_dir, "bglr_input.rds"))
