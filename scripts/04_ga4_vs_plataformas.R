# 4. Diferencia semanal entre GA4 y lo que reporta cada plataforma de pauta.
source("scripts/00_funciones.R")

e <- leer_eventos()
conv <- e[e$evento %in% c("generate_lead", "purchase") & !marcar_duplicados(e), ]
conv$plataforma <- plataforma_de(normalizar_fuente(conv$source), normalizar_medio(conv$medium))
conv <- conv[conv$plataforma != "Sin pauta", ]

plat <- read.csv("datos/conversiones_plataformas.csv", stringsAsFactors = FALSE)
plat$fecha <- as.Date(plat$fecha)

# Semanas contadas desde el 1 de octubre; la última es parcial.
semana <- function(f) as.Date("2026-10-01") + 7 * ((as.integer(f - as.Date("2026-10-01"))) %/% 7)
conv$semana <- semana(conv$fecha)
plat$semana <- semana(plat$fecha)

ga4 <- aggregate(sesion_id ~ semana + plataforma, data = conv, FUN = length)
names(ga4)[3] <- "ga4"
rep_p <- aggregate(conversiones ~ semana + plataforma, data = plat, FUN = sum)
names(rep_p)[3] <- "plataforma_reporta"

comp <- merge(rep_p, ga4, all.x = TRUE)
comp$ga4[is.na(comp$ga4)] <- 0
comp$diferencia_pct <- round(100 * (comp$plataforma_reporta / comp$ga4 - 1), 1)

# Una diferencia entre GA4 y la plataforma es normal. Lo que se vigila es que una
# semana se salga del nivel del resto del mes más de lo que explica el azar:
# prueba exacta de Fisher (semana vs. demás semanas), corregida por comparaciones
# múltiples con el método de Holm.
comp$p_valor <- NA_real_
comp$revisar <- FALSE
for (p in unique(comp$plataforma)) {
  i <- which(comp$plataforma == p)
  pr <- sapply(i, function(j) {
    resto <- setdiff(i, j)
    fisher.test(matrix(c(comp$plataforma_reporta[j], comp$ga4[j],
                         sum(comp$plataforma_reporta[resto]), sum(comp$ga4[resto])),
                       nrow = 2, byrow = TRUE))$p.value
  })
  comp$p_valor[i] <- signif(p.adjust(pr, "holm"), 2)
  razon <- comp$plataforma_reporta[i] / comp$ga4[i]
  total <- sum(comp$plataforma_reporta[i]) / sum(comp$ga4[i])
  comp$revisar[i] <- comp$p_valor[i] < 0.05 & razon > total
}
comp <- comp[order(comp$plataforma, comp$semana), ]
print(comp, row.names = FALSE)

dir.create("salidas", showWarnings = FALSE)
png("salidas/04_ga4_vs_plataformas.png", width = 1200, height = 520, res = 120)
par(mfrow = c(1, 2), mar = c(4, 4, 3, 1))
for (p in unique(comp$plataforma)) {
  x <- comp[comp$plataforma == p, ]
  m <- t(as.matrix(x[, c("ga4", "plataforma_reporta")]))
  barplot(m, beside = TRUE, names.arg = format(x$semana, "%d/%m"),
          col = c("grey25", "#FF4E1B"), border = NA, main = p,
          xlab = "Semana que inicia", ylab = "Conversiones",
          ylim = c(0, max(m) * 1.25))
  legend("topleft", c("GA4", "Plataforma"), fill = c("grey25", "#FF4E1B"),
         border = NA, bty = "n")
}
invisible(dev.off())

guardar_tabla(comp, "04_ga4_vs_plataformas.csv")
