# 3. Tráfico directo y pasarelas de pago que se quedan con la atribución.
source("scripts/00_funciones.R")

e <- leer_eventos()
e <- e[!marcar_duplicados(e), ]

sesiones <- e[e$evento == "session_start", ]
cat(sprintf("Sesiones directas: %.1f %%\n", 100 * mean(sesiones$source == "(direct)")))

compras <- e[e$evento == "purchase", ]
compras$origen <- paste(normalizar_fuente(compras$source),
                        normalizar_medio(compras$medium), sep = " / ")
por_origen <- aggregate(valor_usd ~ origen, data = compras, FUN = sum)
por_origen$compras <- as.vector(table(compras$origen)[por_origen$origen])
por_origen$pct_ingresos <- round(100 * por_origen$valor_usd / sum(por_origen$valor_usd), 1)
por_origen <- por_origen[order(-por_origen$valor_usd), ]
cat("\nCompras por fuente / medio (sin repetidos)\n")
print(por_origen, row.names = FALSE)

# Recupera el origen real: la primera sesión antes del salto a la pasarela.
pasarela <- grepl("pasarela", compras$source)
original <- sub("-R$", "", compras$sesion_id[pasarela])
inicio <- sesiones[match(original, sesiones$sesion_id), ]
recuperado <- paste(normalizar_fuente(inicio$source), normalizar_medio(inicio$medium), sep = " / ")

cat(sprintf("\nCompras atribuidas a la pasarela: %d (%.1f %% de las compras)\n",
            sum(pasarela), 100 * mean(pasarela)))
cat("De donde venían en realidad:\n")
print(sort(table(recuperado), decreasing = TRUE))
cat("\nCorrección en GA4: agregar el dominio de la pasarela a la lista de referencias no deseadas.\n")

guardar_tabla(por_origen, "03_compras_por_origen.csv")
