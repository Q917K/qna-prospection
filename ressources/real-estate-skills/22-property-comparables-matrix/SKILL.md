---
name: property-comparables-matrix
description: Comparar inmuebles manteniendo diferencias de superficie, estado, ubicación y naturaleza del precio. En IAbot.io, asígnala a un empleado de análisis inmobiliario y aporta inmuebles comparables, fuentes de oferta, fechas y criterios de comparación.
license: MIT
metadata:
  author: IAbot.io
  version: 0.1.0
  sector: Servicios inmobiliarios
---

# Comparativa documentada de inmuebles

## Uso en IAbot.io

Asigna esta skill a **un empleado de análisis inmobiliario** desde la biblioteca Skills de [IAbot.io](https://iabot.io). Aporta inmuebles comparables, fuentes de oferta, fechas y criterios de comparación.

**Ejemplo de encargo:** «Prepara una comparativa de estas ofertas y explica por qué algunas no son directamente equivalentes.»

**Resultado a revisar:** Matriz de comparables con precios, diferencias, fuentes y limitaciones.

## Cuándo usarla y qué necesita

Comparar inmuebles manteniendo diferencias de superficie, estado, ubicación y naturaleza del precio

Trabaja con inmuebles comparables, fuentes de oferta, fechas y criterios de comparación. Usa documentos del inmueble y herramientas de tablas o CRM autorizadas; no sustituye tasaciones, comprobaciones registrales ni asesoramiento profesional.

## Procedimiento

1. Define inmueble objetivo y criterios de comparabilidad antes de seleccionar la muestra.
2. Registra fuente, fecha, unidad y tipo de superficie, moneda y si el precio es oferta, cierre documentado u otra referencia. No etiquetes un cociente como precio por metro cuadrado si la unidad de superficie no está confirmada.
3. Normaliza indicadores solo cuando las bases sean compatibles y marca los datos ausentes.
4. Describe diferencias cualitativas sin aplicar coeficientes de ajuste no justificados.
5. Entrega rangos observados y limitaciones, diferenciando comparativa comercial de tasación profesional.

## Comprobación del resultado

- No se presenta precio anunciado como precio de compraventa.
- La muestra no se reduce arbitrariamente a resultados convenientes.
- Los indicadores por metro cuadrado utilizan el mismo tipo de superficie.

## Entrega

Matriz de comparables con precios, diferencias, fuentes y limitaciones.

Conserva la identidad y revisión de las fuentes utilizadas. Señala los datos pendientes que afecten al resultado; no los sustituyas por valores inventados.

Usa [el registro de trabajo](assets/registro.csv) cuando no exista una plantilla del usuario; adapta sus filas sin perder las referencias.

## Referencias

- [Dirección General del Catastro](https://www.catastro.hacienda.gob.es/)
- [Colegio de Registradores](https://www.registradores.org/)
