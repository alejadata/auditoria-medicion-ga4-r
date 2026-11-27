# Funciones compartidas por los demás scripts.

leer_eventos <- function(ruta = "datos/eventos_ga4.csv") {
  e <- read.csv(ruta, stringsAsFactors = FALSE)
  e$momento <- as.POSIXct(e$fecha_hora, tz = "UTC")
  e$fecha <- as.Date(e$momento)
  e[order(e$momento, e$sesion_id), ]
}

# Marca los eventos de conversión repetidos (TRUE = sobra).
#  - purchase: mismo id_transaccion.
#  - generate_lead: misma sesión y menos de `segundos` desde el anterior.
marcar_duplicados <- function(e, segundos = 10) {
  repetido <- rep(FALSE, nrow(e))

  compras <- which(e$evento == "purchase")
  repetido[compras] <- duplicated(e$id_transaccion[compras])

  leads <- which(e$evento == "generate_lead")
  leads <- leads[order(e$sesion_id[leads], e$momento[leads])]
  if (length(leads) > 1) {
    misma_sesion <- diff(match(e$sesion_id[leads], e$sesion_id[leads])) == 0
    seguidos <- diff(as.numeric(e$momento[leads])) <= segundos
    repetido[leads[-1]] <- misma_sesion & seguidos
  }
  repetido
}

normalizar_fuente <- function(x) {
  x <- tolower(trimws(x))
  x[x == "fb"] <- "facebook"
  x[x == "ig"] <- "instagram"
  x
}

normalizar_medio <- function(x) {
  x <- gsub(" +", "_", tolower(trimws(x)))
  x[x == "social_pagado"] <- "paid_social"
  x[x == "ppc"] <- "cpc"
  x
}

# Plataforma de pauta que corresponde a cada fuente y medio ya normalizados.
plataforma_de <- function(source, medium) {
  ifelse(source == "google" & medium == "cpc", "Google Ads",
  ifelse(source %in% c("facebook", "instagram") & medium == "paid_social",
         "Meta Ads", "Sin pauta"))
}

guardar_tabla <- function(tabla, nombre) {
  dir.create("salidas", showWarnings = FALSE)
  write.csv(tabla, file.path("salidas", nombre), row.names = FALSE)
}
