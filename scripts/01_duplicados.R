# 1. Cuántas conversiones están repetidas y cuánto inflan las cifras.
source("scripts/00_funciones.R")

e <- leer_eventos()
cat("Eventos:", nrow(e), "| Sesiones:", length(unique(e$sesion_id)), "\n\n")
print(table(e$evento))

e$repetido <- marcar_duplicados(e)

resumen <- do.call(rbind, lapply(c("generate_lead", "purchase"), function(n) {
  x <- e[e$evento == n, ]
  data.frame(evento = n,
             registrados = nrow(x),
             repetidos = sum(x$repetido),
             reales = sum(!x$repetido),
             inflacion_pct = round(100 * sum(x$repetido) / sum(!x$repetido), 1))
}))
cat("\nConversiones repetidas\n")
print(resumen, row.names = FALSE)

compras <- e[e$evento == "purchase", ]
ingreso_bruto <- sum(compras$valor_usd)
ingreso_real <- sum(compras$valor_usd[!compras$repetido])
cat(sprintf("\nIngresos registrados: %.2f USD | sin repetidos: %.2f USD | inflación: %.1f %%\n",
            ingreso_bruto, ingreso_real, 100 * (ingreso_bruto / ingreso_real - 1)))

guardar_tabla(resumen, "01_duplicados.csv")
