# 2. UTMs que no cumplen la convención y que parten un mismo canal en varios.
source("scripts/00_funciones.R")

e <- leer_eventos()
sesiones <- e[e$evento == "session_start", c("sesion_id", "source", "medium", "campaign")]

medios_validos <- c("cpc", "paid_social", "organic", "email", "referral", "(none)")

mal_escrito <- function(x) x != "(not set)" & (x != tolower(x) | grepl(" ", x))

sesiones$problema <- mal_escrito(sesiones$source) |
  mal_escrito(sesiones$medium) |
  mal_escrito(sesiones$campaign) |
  !sesiones$medium %in% medios_validos |
  sesiones$source == "fb"

cat(sprintf("Sesiones con UTMs fuera de la convención: %d de %d (%.1f %%)\n\n",
            sum(sesiones$problema), nrow(sesiones), 100 * mean(sesiones$problema)))

variantes <- aggregate(sesion_id ~ source + medium + campaign,
                       data = sesiones[sesiones$problema, ], FUN = length)
names(variantes)[4] <- "sesiones"
variantes$fuente_correcta <- normalizar_fuente(variantes$source)
variantes$medio_correcto <- normalizar_medio(variantes$medium)
variantes <- variantes[order(-variantes$sesiones), ]
cat("Variantes encontradas y su corrección\n")
print(variantes, row.names = FALSE)

antes <- length(unique(paste(sesiones$source, sesiones$medium)))
despues <- length(unique(paste(normalizar_fuente(sesiones$source),
                               normalizar_medio(sesiones$medium))))
cat("\nCombinaciones fuente / medio: antes", antes, "| después de normalizar", despues, "\n")

guardar_tabla(variantes, "02_variantes_utm.csv")
