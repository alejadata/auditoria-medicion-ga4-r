# Auditoría de medición con GA4 en R

Antes de optimizar la pauta hay que saber si se puede confiar en los datos. Este repositorio revisa, con R, cuatro problemas frecuentes de medición: **conversiones repetidas**, **UTMs mal escritas**, **atribución perdida en la pasarela de pago** y **diferencias entre GA4 y las plataformas de pauta**.

Los scripts usan solo R base, sin paquetes adicionales.

## Los datos

> **Importante:** todos los datos son **simulados**. No corresponden a ningún negocio, cliente ni cuenta real. Los genera `datos/generar_datos.R` con semilla fija, e incluyen los errores a propósito para poder encontrarlos.

| Archivo | Qué contiene |
|---|---|
| `datos/eventos_ga4.csv` | Un evento por fila (octubre de 2026): `fecha_hora`, `usuario_id`, `sesion_id`, `evento`, `id_transaccion`, `valor_usd`, `source`, `medium`, `campaign` |
| `datos/conversiones_plataformas.csv` | Conversiones diarias que reportan Google Ads y Meta Ads |

Es un formato simplificado, parecido a una tabla de eventos; no es el esquema exacto de la exportación de GA4 a BigQuery. Para usar tus datos, deja el archivo con esas mismas columnas.

## Cómo usarlo

Desde la carpeta del repositorio (en RStudio: `Session > Set Working Directory`):

```bash
Rscript scripts/01_duplicados.R
Rscript scripts/02_revision_utms.R
Rscript scripts/03_directo_y_referencias.R
Rscript scripts/04_ga4_vs_plataformas.R
```

Las tablas y el gráfico quedan en `salidas/`.

| Script | Qué revisa |
|---|---|
| `00_funciones.R` | Funciones compartidas: lectura, duplicados y normalización de UTMs |
| `01_duplicados.R` | Compras con el mismo ID y leads disparados dos veces |
| `02_revision_utms.R` | Mayúsculas, espacios y alias que parten un canal en varios |
| `03_directo_y_referencias.R` | Tráfico directo y compras atribuidas a la pasarela de pago |
| `04_ga4_vs_plataformas.R` | Semanas en las que una plataforma se aleja de GA4 más de lo habitual |

## Resultados de referencia

- **43.154 eventos** y **12.000** sesiones iniciadas.
- Sobran **78** leads (13,2 % de inflación) y **24** compras (8,7 %). Los ingresos registrados quedan inflados en **8,1 %**.
- **688** sesiones (5,7 %) tienen UTMs fuera de la convención. Al normalizar, las combinaciones fuente / medio pasan de **13 a 6**.
- La pasarela de pago se queda con **53 compras** (19,2 %).
- Meta Ads reporta **127 % más** que GA4 en la semana del 15 de octubre, frente a un 23 % a 33 % en las demás. Es la única semana marcada para revisar.

![Conversiones semanales: GA4 frente a las plataformas](salidas/04_ga4_vs_plataformas.png)

## Cómo leer los resultados

- Que GA4 y una plataforma no coincidan es **esperable**: atribuyen de forma distinta. Lo que conviene investigar es un cambio brusco en la diferencia.
- La última barra del gráfico corresponde a una semana parcial (29 al 31 de octubre).
- La prueba de Fisher compara cada semana con el resto del periodo y corrige por comparaciones múltiples (Holm). Señala dónde mirar, no cuál es la causa.
- La regla de 10 segundos para leads repetidos es un supuesto; ajústala según tu sitio.

## In English

R scripts (base R only) to audit digital measurement: duplicated conversions, inconsistent UTM tagging, payment-gateway self-referrals and gaps between GA4 and ad platforms. All data is simulated.

## Autoría

Material de Alejandra González. Más sobre mi trabajo en analítica de datos: [alejadata.pro](https://alejadata.pro/). Licencia [MIT](LICENSE).
