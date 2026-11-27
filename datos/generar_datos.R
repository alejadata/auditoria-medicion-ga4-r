# Genera datos SIMULADOS con forma de eventos de GA4 para practicar auditorías.
# No corresponden a ningún negocio real. Semilla fija: siempre da los mismos archivos.
# Ejecutar desde la raíz del repositorio:  Rscript datos/generar_datos.R

set.seed(2026)

dias <- seq(as.Date("2026-10-01"), as.Date("2026-10-31"), by = "day")
n_sesiones <- 12000

canales <- data.frame(
  source   = c("google", "google", "facebook", "instagram", "(direct)", "newsletter"),
  medium   = c("cpc", "organic", "paid_social", "paid_social", "(none)", "email"),
  campaign = c("busqueda_marca", "(not set)", "prospeccion_oct", "remarketing_oct",
               "(not set)", "boletin_oct"),
  peso     = c(0.24, 0.24, 0.22, 0.10, 0.14, 0.06),
  p_lead   = c(0.070, 0.040, 0.045, 0.060, 0.030, 0.050),
  p_compra = c(0.035, 0.018, 0.016, 0.030, 0.020, 0.025)
)

evento <- function(momento, usuario, sesion, nombre, source, medium, campaign,
                   transaccion = "", valor = NA) {
  data.frame(fecha_hora = momento, usuario_id = usuario, sesion_id = sesion,
             evento = nombre, id_transaccion = transaccion, valor_usd = valor,
             source = source, medium = medium, campaign = campaign)
}

filas <- vector("list", n_sesiones)
n_transaccion <- 0

for (i in seq_len(n_sesiones)) {
  k <- sample(nrow(canales), 1, prob = canales$peso)
  canal <- canales[k, ]
  inicio <- as.POSIXct(paste(sample(dias, 1), "00:00:00"), tz = "UTC") +
    sample((6 * 3600):(23 * 3600), 1)
  usuario <- sprintf("U%05d", sample(9000, 1))
  sesion <- sprintf("S%06d", i)

  src <- canal$source
  med <- canal$medium
  cam <- canal$campaign

  # Problema 1: UTMs escritas de varias formas
  if (src == "facebook" && runif(1) < 0.18) {
    src <- sample(c("Facebook", "fb"), 1)
    med <- sample(c("Paid_Social", "social pagado", "paid_social"), 1)
    cam <- sample(c("Prospeccion Oct", "prospeccion_oct"), 1)
  }
  if (src == "google" && med == "cpc" && runif(1) < 0.06) med <- "CPC"

  eventos <- list(evento(inicio, usuario, sesion, "session_start", src, med, cam))
  t <- inicio
  for (j in seq_len(sample(1:4, 1))) {
    t <- t + sample(5:90, 1)
    eventos[[length(eventos) + 1]] <- evento(t, usuario, sesion, "page_view", src, med, cam)
  }

  if (runif(1) < canal$p_lead) {
    t <- t + sample(20:120, 1)
    lead <- evento(t, usuario, sesion, "generate_lead", src, med, cam)
    eventos[[length(eventos) + 1]] <- lead
    # Problema 2: la etiqueta de lead se dispara dos veces
    if (runif(1) < 0.10) {
      lead$fecha_hora <- lead$fecha_hora + sample(1:3, 1)
      eventos[[length(eventos) + 1]] <- lead
    }
  }

  if (runif(1) < canal$p_compra) {
    t <- t + sample(60:400, 1)
    n_transaccion <- n_transaccion + 1
    id_t <- sprintf("T%05d", n_transaccion)
    valor <- round(rlnorm(1, log(60), 0.5), 2)
    src_c <- src; med_c <- med; cam_c <- cam; ses_c <- sesion
    # Problema 3: la pasarela de pago "roba" la atribución de la compra
    if (runif(1) < 0.15) {
      src_c <- "pasarela-ejemplo.com"; med_c <- "referral"; cam_c <- "(not set)"
      ses_c <- paste0(sesion, "-R")
    }
    compra <- evento(t, usuario, ses_c, "purchase", src_c, med_c, cam_c, id_t, valor)
    eventos[[length(eventos) + 1]] <- compra
    # Problema 4: la página de gracias se recarga y repite la compra
    if (runif(1) < 0.08) {
      compra$fecha_hora <- compra$fecha_hora + sample(30:600, 1)
      eventos[[length(eventos) + 1]] <- compra
    }
  }
  filas[[i]] <- do.call(rbind, eventos)
}

eventos <- do.call(rbind, filas)
eventos <- eventos[order(eventos$fecha_hora, eventos$sesion_id), ]
eventos$fecha_hora <- format(eventos$fecha_hora, "%Y-%m-%d %H:%M:%S", tz = "UTC")
write.csv(eventos, "datos/eventos_ga4.csv", row.names = FALSE, na = "")

# Conversiones que reportan las plataformas de pauta (también simuladas).
conv <- eventos[eventos$evento %in% c("generate_lead", "purchase"), ]
conv <- conv[!duplicated(conv[, c("sesion_id", "evento")]), ]
conv$fecha <- as.Date(substr(conv$fecha_hora, 1, 10))
fuente <- tolower(conv$source)
conv$plataforma <- ifelse(fuente == "google" & tolower(conv$medium) == "cpc", "Google Ads",
                   ifelse(fuente %in% c("facebook", "fb", "instagram"), "Meta Ads", NA))

reporte <- expand.grid(fecha = dias, plataforma = c("Google Ads", "Meta Ads"),
                       stringsAsFactors = FALSE)
reporte$conversiones <- mapply(function(f, p) {
  base <- sum(conv$fecha == f & conv$plataforma %in% p)
  factor <- if (p == "Google Ads") 1.10 else 1.30
  # Problema 5: una semana con eventos de servidor y navegador sin deduplicar en Meta
  if (p == "Meta Ads" && f >= as.Date("2026-10-15") && f <= as.Date("2026-10-21")) factor <- 2.6
  rpois(1, base * factor)
}, reporte$fecha, reporte$plataforma)
write.csv(reporte, "datos/conversiones_plataformas.csv", row.names = FALSE)

cat("Listo:", nrow(eventos), "eventos y", nrow(reporte), "filas de plataformas.\n")
