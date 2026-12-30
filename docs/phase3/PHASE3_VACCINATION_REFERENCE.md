# SEMÁFORO RESPIRATORIO — FASE 3
## Documento de referencia normativa, transcripción fiel y especificación para OpenCode

**Estado:** preparado para revisión del usuario; NO autoriza todavía la implementación.  
**País:** Estado Plurinacional de Bolivia.  
**Fuente normativa base:** Ministerio de Salud y Deportes, *Manual Técnico del Programa Ampliado de Inmunización Familiar y Comunitaria*, 3.ª edición, La Paz, 2022, Serie Documentos Técnico-Normativos N.º 501, R.M. N.º 0042.  
**Ubicación de la fuente:** Tabla N.º 3, páginas impresas 53–56.  
**Ámbito funcional de esta fase:** registro y organización del esquema infantil en perfiles de niños; la tabla fuente completa se conserva en este documento, pero las entradas de adolescentes/adultos no deben convertirse automáticamente en dosis del calendario infantil 0–59 meses.

---

# PARTE A. INSTRUCCIÓN FUNDAMENTAL: FIDELIDAD A LA FUENTE

OpenCode debe conservar la estructura de la Tabla N.º 3 tal como aparece en el manual.

1. **No fusionar vacunas que el manual presenta por separado.**
2. **Antipolio IPV y Antipolio OPV son dos entradas distintas.** Deben existir como vacunas distintas en el modelo, la base de datos, la interfaz, el calendario, los detalles, los filtros y las pruebas.
3. No renumerar, completar ni inferir dosis que no aparecen en una de las dos entradas. La tabla muestra:
   - Antipolio IPV: Primera a los 2 meses; Tercera a los 6 meses.
   - Antipolio OPV: Segunda a los 4 meses; Cuarta a los 18 meses; Quinta a los 4 años.
   - La tabla no presenta una dosis IPV segunda ni una OPV primera. No inventarlas ni “corregir” la secuencia.
4. Mantener Pentavalente como entrada independiente, con sus cinco dosis exactamente como se muestran.
5. Mantener las denominaciones originales: BCG, Pentavalente, Antipolio IPV, Antipolio OPV, Antineumocócica, Antirotavirus, Anti Influenza Pediátrica, Sarampión, Rubeola y Paperas (SRP), Antiamarílica, VPH, dT, Hepatitis B, Anti Influenza adultos, SR y Anti COVID-19.
6. Conservar por separado los campos/columnas de la tabla: **Vacuna**, **Número de dosis**, **Edad**, **Intervalo óptimo entre dosis**, **Consideraciones generales**.
7. No convertir una consideración general en una regla automática de cálculo si la fuente no define claramente cómo aplicarla.
8. No completar vacíos con conocimiento general, guías extranjeras ni suposiciones. Cuando falte una regla necesaria, marcarla como `needs_review` / “Por revisar” y no usarla para declarar atrasos ni generar recuperación automática.
9. No traducir ni reemplazar el significado de la fuente. La UI puede presentar explicaciones sencillas en español, pero debe mantener el nombre oficial de la vacuna y la dosis.
10. El contenido de este documento es una transcripción estructurada de la fuente, no una actualización normativa ni una validación clínica independiente.

---

# PARTE B. TRANSCRIPCIÓN ESTRUCTURADA DE LA TABLA N.º 3

## B1. Tabla N.º 3 — Vacuna, edad, dosis, intervalo óptimo entre dosis

La siguiente tabla conserva las filas, el orden y la separación de vacunas de la fuente. Las celdas vacías se dejan como “—”; no significan que se haya inferido una regla.

| Vacuna (nombre de la fuente) | Número de dosis (texto de la fuente) | Edad (texto de la fuente) | Intervalo óptimo entre dosis (texto de la fuente) | Consideraciones generales (texto de la fuente) |
|---|---|---|---|---|
| BCG | Única | Recién nacido | — | Se la puede administrar, hasta antes de cumplir el año de edad (hasta los 11 meses, 29 días). |
| Pentavalente | Primera | 2 meses | — | Excepcionalmente se puede iniciar o completar dosis hasta los 4 años y 11 meses de edad. Es importante recuperar a niños no vacunados. Se debe aplicar la dosis que corresponde sin reiniciar la vacunación. Cuando existe intervalos largos, entre una y otra dosis, existe memoria inmunológica. |
| Pentavalente | Segunda | 4 meses | A los 2 meses de la 1ra. | (La consideración general continúa en la fila de Pentavalente; véase el texto de la fila anterior.) |
| Pentavalente | Tercera | 6 meses | A los 2 meses de la 2da. | (La consideración general continúa en la fila de Pentavalente.) |
| Pentavalente | Cuarta | De 18 a 23 meses | Al año de la tercera. | (La consideración general continúa en la fila de Pentavalente.) |
| Pentavalente | Quinta | 4 años | A los 2 años y medio de la cuarta. | (La consideración general continúa en la fila de Pentavalente.) |
| Antipolio IPV | Primera | 2 meses | — | En el caso de haber antecedentes de no vacunación previa y si el niño es mayor de un año, se debe iniciar con la vacuna IPV. |
| Antipolio IPV | Tercera | 6 meses | A los 2 meses de la 2da. | (La consideración general continúa en la fila de Antipolio IPV.) |
| Antipolio OPV | Segunda | 4 meses | A los 2 meses de la 1ra. | Excepcionalmente se puede completar esquema hasta los 4 años, 11 meses y 29 días. |
| Antipolio OPV | Cuarta | 18 meses | Al año de la tercera. | (La consideración general continúa en la fila de Antipolio OPV.) |
| Antipolio OPV | Quinta | 4 años | A los 2 años y medio de la cuarta. | (La consideración general continúa en la fila de Antipolio OPV.) |
| Antineumocócica | Primera | 2 meses | — | Hasta los 11 meses y 29 días. No se administran refuerzos. |
| Antineumocócica | Segunda | 4 meses | A los 2 meses de la 1ra. | (La consideración general continúa en la fila de Antineumocócica.) |
| Antineumocócica | Tercera | 6 meses | A los 2 meses de la 2da. | (La consideración general continúa en la fila de Antineumocócica.) |
| Antirotavirus | Primera | 2 meses | — | Excepcionalmente se puede completar esquema hasta los 11 meses y 29 días. Considerar que mientras más oportunamente se administre la 2da. dosis (hasta los 6 meses), mayor será la efectividad para la prevención de la enfermedad. |
| Antirotavirus | Segunda | 4 meses | A los 2 meses de la 1ra. | (La consideración general continúa en la fila de Antirotavirus.) |
| Anti Influenza Pediátrica | Primera | De 6 a 11 meses | — | Es importante que los menores de 1 año tengan las 2 dosis de la vacuna. |
| Anti Influenza Pediátrica | Segunda | 7 meses | Al mes de la 1ra dosis. | (La consideración general continúa en la fila de Anti Influenza Pediátrica.) |
| Anti Influenza Pediátrica | Única | 12 a 23 meses | — | (La tabla presenta esta fila como “Única” para el grupo de 12 a 23 meses.) |
| Sarampión, Rubeola y Paperas (SRP) | Primera | 12 meses | — | En caso de presencia de casos confirmados de sarampión dentro del área, se recomienda que el intervalo entre dosis debe ser de 2 meses. |
| Sarampión, Rubeola y Paperas (SRP) | Segunda | De 18 a 23 meses | A los 6 meses de la 1ra dosis. | (La consideración general continúa en la fila de SRP.) |
| Antiamarílica | Única | De 12 a 23 meses | — | Una sola dosis genera anticuerpos; no necesita revacunarse cada 10 años. Caso de viajeros a lugares endémicos, deben vacunarse 10 días antes del viaje. Excepcionalmente se puede vacunar hasta los 59 años. |
| VPH (Virus Papiloma Humano) | Primera | Niñas de 10 años | Al contacto. | No se administran refuerzos. |
| VPH (Virus Papiloma Humano) | Segunda | Niñas de 10 años | A los 6 meses de la 1ra. | (La consideración general continúa en la fila de VPH.) |
| dT (*) | Primera | 7 a 9 años | Al contacto. | Se debe completar las dosis de dT de acuerdo a dosis pendientes de Pentavalente. |
| dT (*) | Segunda | 7 a 9 años | A los 2 meses de la 1ra | (La consideración general continúa en la fila de dT.) |
| dT (*) | Primera | 10 a 49 años | Al contacto | (La tabla inicia un esquema separado para el grupo de 10 a 49 años.) |
| dT (*) | Segunda | 10 a 49 años | Al mes de la 1ra | (La consideración general continúa en la fila de dT.) |
| dT (*) | Tercera | 10 a 49 años | A los 6 meses de la 2da | (La consideración general continúa en la fila de dT.) |
| Hepatitis B | Primera | Personal de salud y estudiantes de ciencias de la salud de último año y personas de riesgo. | Al contacto. | No se administran refuerzos. |
| Hepatitis B | Segunda | Personal de salud y estudiantes de ciencias de la salud de último año y personas de riesgo. | 1 mes. | (La consideración general continúa en la fila de Hepatitis B.) |
| Hepatitis B | Tercera | Personal de salud y estudiantes de ciencias de la salud de último año y personas de riesgo. | 6 meses. | (La consideración general continúa en la fila de Hepatitis B.) |
| Anti Influenza adultos | Única | Personal de salud, embarazadas, mayores de 60 años y enfermos crónicos. | Al contacto. | — |
| SR | Única | De 5 a 49 años | Al contacto. | — |
| Anti COVID-19 | Dos dosis | De 18 años en adelante. | Dependiendo del tipo de vacuna. | Se priorizan grupos vulnerables. |

### Notas al pie de la Tabla N.º 3 (transcripción)

- “Los intervalos entre dosis se deben respetar, salvo en situación de control de brote.”
- “(*) Se debe completar las dosis de dT de acuerdo a dosis pendientes de Pentavalente.”
- “(**) Es posible que a futuro exista vacunas con una sola dosis y se determine edades diferentes de aplicación.”
- Fuente indicada por el manual: PAI/MSyD.

**Nota de fidelidad:** en el documento impreso algunas consideraciones se extienden visualmente por varias filas de una misma vacuna. La repetición entre paréntesis de arriba solo facilita la lectura de la tabla digital; no crea una consideración nueva para cada dosis.

## B2. Apartado 2.6 — Dosis e intervalo entre dosis (página impresa 53)

La fuente explica:

- El número de dosis es el número de veces que se administra una determinada vacuna.
- El intervalo normado está definido por la mejor respuesta inmunológica de cada vacuna.
- Como ejemplo, la respuesta óptima entre las tres primeras dosis de las vacunas antipolio, pentavalente, antineumocócica y antirotavírica es de 2 meses.
- Los esquemas acortados con intervalo mínimo de 1 mes solo se utilizan en caso de brotes.
- El manual declara: “No existe intervalo máximo entre dosis” y señala que no es necesario reiniciar el esquema por intervalos largos.
- Para Anti COVID-19, el intervalo depende del tipo de vacuna y puede variar desde 21 días a tres meses; se actualiza de acuerdo con recomendaciones de la OMS.

**Restricción de implementación:** no convertir esta explicación general en una calculadora universal de recuperación. La propia Tabla N.º 3 contiene consideraciones específicas por vacuna. La aplicación no debe generar un plan de recuperación automático en esta fase.

## B3. Apartado 2.8 — Interferencia entre vacunas o anticuerpos circulantes (página impresa 56)

El manual indica, entre otros puntos:

- SRP y antiamarílica deben administrarse simultáneamente; si no es posible, se debe esperar cuatro semanas entre una y otra para evitar interferencia.
- Vacunas vivas orales como antipolio y antirotavírica no interfieren con vacunas vivas parenterales como pentavalente y antineumococo; se deben administrar simultáneamente.
- Algunas vacunas vivas pueden verse afectadas por inmunoglobulinas; el manual describe tiempos de espera específicos.
- Las vacunas inactivadas mencionadas en el manual no son afectadas por inmunoglobulinas.

**Restricción de implementación:** mostrar esta información como referencia educativa con su fuente. No convertirla en una alerta personalizada ni en una orden clínica sin reglas oficiales verificadas y aprobación posterior.

---

# PARTE C. REGLAS DE MODELADO DE DATOS: NO DISTORSIONAR EL ESQUEMA

## C1. Identidades separadas obligatorias

Como mínimo, usar entidades distintas para:

- `bcg`
- `pentavalente`
- `antipolio_ipv`
- `antipolio_opv`
- `antineumococica`
- `antirotavirus`
- `anti_influenza_pediatrica`
- `srp`
- `antiamarilica`
- `vph`
- `dt`
- `hepatitis_b`
- `anti_influenza_adultos`
- `sr`
- `anti_covid19`

No usar una entidad genérica `antipolio` que mezcle IPV y OPV. En la UI deben aparecer como dos vacunas diferentes, con sus dosis y filas propias.

## C2. No inferir dosis ausentes

El manual muestra números ordinales no consecutivos dentro de algunas entradas. Deben conservarse literalmente. Por ejemplo:

- `antipolio_ipv`: `Primera` y `Tercera`.
- `antipolio_opv`: `Segunda`, `Cuarta` y `Quinta`.

No generar automáticamente `IPV segunda`, `OPV primera` ni ninguna dosis que no esté expresamente listada en la tabla. No reinterpretar el ordinal como número de dosis de la vacuna específica si la fuente no lo explica.

## C3. Campos sugeridos para dosis del esquema

Cada fila de dosis debe guardar:

- ID estable y código de fila.
- ID de versión del esquema.
- ID de vacuna exacto.
- `dose_label_source` (por ejemplo, `Primera`, `Tercera`, `Única`).
- `dose_order_source` si se puede parsear sin alterar el texto; conservar siempre el rótulo original.
- `age_text_source` exacto.
- `interval_text_source` exacto o NULL.
- `considerations_text_source` exacto.
- página impresa de origen.
- estado de verificación de la regla.
- indicador de si puede intervenir en cálculo automático; por defecto `false` hasta validación explícita.
- notas de interpretación separadas de los campos de fuente.

No reducir `De 18 a 23 meses` a `18 meses` en el dato fuente. Si se crea una fecha recomendada para UI, guardar por separado la regla interpretada y documentar su aprobación. No asumir que una edad de presentación en una campaña equivale a un rango rutinario de calendario.

## C4. Versionado y procedencia

- El esquema 2022 debe guardarse como versión inmutable, por ejemplo `bo-pai-2022-manual-tecnico`.
- Guardar emisor, título, edición, año, R.M. N.º 0042, Tabla N.º 3, páginas impresas 53–56.
- Una futura modificación normativa debe ser una versión nueva; no editar ni sobrescribir la fuente 2022.
- Cada dosis/registro histórico debe conservar referencia a la versión usada.
- Mantener el documento fuente y su transcripción en `docs/phase3/`.
- Los cambios anunciados para 2027 deben quedar como información no vigente y no seleccionable. No insertar dosis de 2027 en el esquema activo hasta disponer de publicación oficial operativa, fecha efectiva y tabla de aplicación.

---

# PARTE D. ESTADO DE VERIFICACIÓN Y LÍMITES DE CÁLCULO

## D1. Lo que queda confirmado directamente por el manual

La Tabla N.º 3 permite transcribir los nombres, rótulos de dosis, edades, intervalos escritos y consideraciones generales mostrados en la Parte B. En particular, quedan confirmadas en la fuente las entradas separadas de Antipolio IPV y Antipolio OPV.

## D2. Lo que el manual NO resuelve por sí solo

No deducir de esta tabla, sin una fuente operativa adicional:

- Cómo completar las dosis que no aparecen en la secuencia IPV/OPV.
- Cómo calcular recuperación individual cuando hay dosis omitidas o combinaciones previas.
- La edad máxima específica por producto para rotavirus.
- Cómo interpretar exactamente los rangos o excepciones cuando se necesita una decisión clínica individual.
- Qué presentación/composición corresponde a cada dosis en la práctica actual.
- Si una publicación/circular posterior modificó la tabla para una fecha concreta.
- La fecha efectiva y las reglas operativas de cualquier cambio anunciado para 2027.

Si una fila necesita una regla no definida, la aplicación puede mostrar el texto oficial y un estado “Por revisar”, pero no debe calcular vencimiento, atraso o recuperación con una regla inventada.

## D3. Estados permitidos en la app

Estados de presentación propuestos:

- `completed`: existe un registro con fecha exacta y coherente, y la regla aplicable está suficientemente verificada.
- `completedNeedsReview`: existe registro, pero la fecha es desconocida/estimada, inconsistente o requiere validación.
- `upcoming`: la edad recomendada todavía no ha llegado, solo si la regla de edad está verificada.
- `due`: se encuentra en la ventana recomendada verificada.
- `overdue`: únicamente si existe una regla oficial verificada que permita afirmar que pasó la ventana aplicable. No usar un umbral arbitrario de 30 días.
- `requiresProfessionalReview`: la fuente/regla no está verificada, hay situación excepcional o hace falta evaluar recuperación.
- `insufficientInformation`: falta fecha de nacimiento, fecha del registro u otro dato indispensable.

No convertir `needs_review` en `overdue`. No usar una ventana de 30 días inventada. No mostrar porcentaje de “protección” ni afirmar que un niño está protegido.

## D4. Fechas desconocidas

Permitir registrar una dosis cuya fecha exacta no se recuerda:

- `administered_on = NULL`
- `date_precision = unknown`
- mantener vacuna y rótulo de dosis identificados si el cuidador puede hacerlo.
- estado resultante `completedNeedsReview`.
- no usar ese registro como fecha base para calcular el intervalo de una dosis posterior.
- permitir añadir foto del carné como respaldo privado, sin afirmar verificación oficial.

Las fechas estimadas también deben quedar identificadas como estimadas y requerir revisión; no tratarlas como exactas.

---

# PARTE E. ESTADO TÉCNICO DEL PROYECTO SEGÚN AUDITORÍA STAGE A

Este resumen procede del informe Stage A de OpenCode y debe revalidarse al iniciar Stage B, porque el repositorio puede haber cambiado desde la auditoría.

- Proyecto Flutter/Dart; Riverpod 3.5; GoRouter 18.2.
- Persistencia `sqflite` 2.4.7 y `shared_preferences`.
- Fotos con `image_picker` 1.2.4 y `path_provider`.
- Localización ARB, español.
- ID Android: `com.semafororespiratorio.app`.
- Base de datos `semaforo_respiratorio.db`, `schemaVersion = 2`.
- Tablas existentes: `guardians`, `children`.
- `children` referencia a `guardians` con `ON DELETE RESTRICT`.
- Migraciones secuenciales; no existe migración destructiva.
- El perfil infantil activo se persiste en `shared_preferences`.
- Fotos de perfil se copian a almacenamiento privado de la app; no se guarda la ruta temporal del selector.
- El módulo Vacunas todavía abre `ModulePreviewScreen` (“En preparación”).
- Diseño: Deep Teal, superficies cálidas, Plus Jakarta Sans, componentes compartidos y soporte claro/oscuro.
- En Stage A se reportaron 62 pruebas aprobadas, `flutter analyze` limpio y APK debug generado.
- Commit reportado: `15c11ce feat: complete Phase 2 family and child profiles`.
- Stage A reportó que no se modificó ningún archivo.

## E1. Propuesta técnica de Stage B

Mantener arquitectura feature-first:

```text
lib/features/vaccination/
  application/
  data/
    models/
    schedule/
  domain/
  presentation/
```

Migración aditiva de SQLite `v2 → v3`; no borrar ni reescribir `guardians` o `children`.

Tablas candidatas del informe Stage A:

- `schedule_versions`
- `vaccines`
- `scheduled_doses`
- `child_vaccination_records`
- `vaccination_card_attachments`
- `vaccination_record_events`

**Ajuste obligatorio respecto a la propuesta inicial de Stage A:** el catálogo de vacunas y las dosis deben reflejar exactamente la Parte B. En particular, `antipolio_ipv` y `antipolio_opv` deben ser IDs separados. No se permite una tabla/entidad combinada que pierda esta distinción.

Además, el esquema de dosis debe conservar los textos fuente exactos, la página, los intervalos y las consideraciones generales. Las reglas calculadas/normalizadas deben estar en campos separados de los datos originales.

## E2. Fotos del carné

- Almacenamiento solo local y privado de la app.
- Carpeta dedicada `vaccination_cards/`.
- Copiar el archivo seleccionado desde el picker a almacenamiento privado.
- Nunca persistir rutas temporales/cache del picker.
- Permitir varias imágenes por niño.
- Al eliminar/reemplazar, comprobar referencias compartidas.
- Al borrar un niño, eliminar sus registros y adjuntos en DB; borrar los archivos después de confirmar la transacción.
- Sin nube, backend, sincronización ni OCR en esta fase.

## E3. Navegación e integración

- El módulo Vacunas del dashboard debe abrir la pantalla real.
- La ficha de un niño debe mostrar un resumen y acceso a sus vacunas.
- Si se abre desde un niño específico, establecer ese niño como perfil activo antes de navegar, manteniendo la regla de perfil activo existente.
- Cambiar el perfil activo debe actualizar la información de vacunas.
- Mantener las otras pestañas y módulos intactos.

## E4. Pantallas previstas

1. Resumen de vacunas del niño activo.
2. Calendario por edades, respetando nombres y grupos del manual.
3. Detalle de vacuna/dosis.
4. Formulario de registro de dosis administrada.
5. Historial cronológico.
6. Fotos del carné físico.
7. Fuentes y versión del esquema.
8. Orientación para acudir a revisión profesional.

No usar una tabla densa en móvil. Usar tarjetas/listas accesibles, conservando la nomenclatura oficial.

---

# PARTE F. CRITERIOS DE SEGURIDAD, PRIVACIDAD Y CALIDAD

- La app organiza registros; no diagnostica, prescribe ni indica autoadministración.
- No marcar un registro del cuidador como verificado oficialmente.
- No calcular ni mostrar “porcentaje de protección”.
- No generar planes automáticos de recuperación en esta fase.
- No declarar atrasada una dosis con reglas no verificadas.
- No asumir que “fecha desconocida” significa que la dosis no fue administrada.
- No mezclar IPV con OPV.
- No activar cambios anunciados para 2027.
- Base local SQLite; sin backend, sincronización, analítica ni transmisión de datos.
- No imprimir nombres, fechas de nacimiento ni información sensible infantil en logs.
- Fotos privadas de la app.
- Accesibilidad: estado con texto e icono, no solo color; objetivos táctiles de al menos 48 dp; lector de pantalla; modo claro/oscuro; tamaños de texto grandes y pantalla pequeña.
- Pruebas de migración desde v1 y v2; preservación de datos familiares/fotos; persistencia tras reinicio; eliminación segura de adjuntos; pruebas unitarias de fechas y motor de estados.

---

# PARTE G. PENDIENTES QUE OPENCode DEBE RESOLVER ANTES DE PROGRAMAR

OpenCode ya no debe solicitar el PDF ni una nueva confirmación de la transcripción de la Tabla N.º 3: este documento contiene la referencia estructurada y el PDF original debe acompañar el proyecto para consulta visual.

Aun así, hay asuntos normativos que no se resuelven únicamente con la Tabla N.º 3:

1. Verificar si existe una resolución, circular, instructivo o esquema oficial posterior que esté vigente a la fecha de implementación.
2. Confirmar la situación operativa real de las modificaciones anunciadas para 2027. Hasta entonces, mantenerlas inactivas.
3. Verificar en fuentes oficiales si existe una tabla operativa complementaria para IPV/OPV; no rellenar las dosis ausentes de la Tabla N.º 3.
4. Verificar límites y reglas de recuperación por producto para rotavirus y BCG antes de cualquier automatización.
5. Verificar si hay disposiciones operativas vigentes para influenza pediátrica que sustituyan o complementen la tabla rutinaria.
6. Verificar el criterio operativo para administrar SRP y antiamarílica simultáneamente, sin convertirlo en una recomendación personalizada.
7. Acordar qué significa “due” en la interfaz. Si el documento no define una ventana diaria exacta, no inventarla.
8. Definir la interpretación de edad para calendario (meses cumplidos, rangos inclusivos) sin modificar el texto fuente. Toda normalización debe estar separada, documentada y marcada como interpretación técnica.
9. Eliminar de la propuesta anterior cualquier suposición no respaldada: por ejemplo, no dar por hecho que la dosis quinta de pentavalente o las dosis IPV/OPV se pueden calcular automáticamente solo por estar listadas.

**Resultado esperado antes de Stage B:** OpenCode debe presentar una matriz de trazabilidad con cada fila del manual, la representación de datos propuesta, su estado de verificación, y qué cálculos se habilitan o quedan bloqueados. No debe escribir código hasta que el usuario apruebe expresamente ese plan revisado.

---

# PARTE H. PROMPT PARA OPENCode — STAGE A2 (REVISIÓN FINAL DEL PLAN, SIN CÓDIGO)

Copia el siguiente prompt en OpenCode después de copiar este documento y el PDF original al proyecto:

> You are continuing the existing **Semáforo Respiratorio** Flutter project. The Phase 2 implementation is complete. Your previous Stage A repository audit is complete, and the user has now supplied the original Bolivia PAI 2022 manual.
>
> **This is Stage A2 only: revise and finalize the Phase 3 plan. DO NOT implement anything.**
>
> Read these project documents:
>
> - `docs/phase3/PHASE3_VACCINATION_REFERENCE.md`
> - `docs/phase3/Manual_Tecnico_Pai_2022.pdf`
> - Your previous Stage A report, if it exists in the repository.
>
> Read the original PDF visually and textually, especially printed pages 53–56, Table No. 3. The structured reference document is a faithful working transcription, but the original PDF is the source of truth.
>
> ## Non-negotiable source fidelity
>
> - Preserve the exact Table No. 3 vaccine names, separate vaccine entries, dose labels, age text, intervals and general considerations.
> - **Antipolio IPV and Antipolio OPV MUST remain separate vaccine entities everywhere**: database, seed data, domain, providers, UI, calendar, history, filters and tests.
> - Do not create a generic combined `antipolio` vaccine.
> - Preserve exactly the listed IPV rows: Primera at 2 months and Tercera at 6 months.
> - Preserve exactly the listed OPV rows: Segunda at 4 months, Cuarta at 18 months and Quinta at 4 years.
> - Do not invent IPV Segunda or OPV Primera. Do not renumber these rows.
> - Preserve Pentavalente as a separate vaccine with the five rows listed in the table.
> - Preserve all original age strings and source text in dedicated fields. Any normalized age calculations must be stored separately and explicitly marked as interpretations.
> - Keep the full source table in the source/reference layer. Do not silently convert adolescent/adult rows into the 0–59-month child calendar.
>
> ## Review the previous Stage A plan
>
> Re-open the repository and verify its current state; do not rely blindly on the earlier audit. Reconcile the prior proposal with the source reference. In particular, correct any previous unresolved row labels or assumptions that conflict with Table No. 3.
>
> Review:
>
> 1. Additive SQLite v2→v3 migration; preserve all Phase 2 data.
> 2. Separate schedule version, vaccine catalog, scheduled-dose rows, child dose records, card attachments and audit events.
> 3. Exact source text, page references and provenance.
> 4. Date-only calendar arithmetic with deterministic tests.
> 5. Unknown/estimated administration dates.
> 6. Safe child deletion and private attachment cleanup.
> 7. Active-child integration and routes.
> 8. Spanish UI, existing design system, accessibility and dark theme.
> 9. All test and Android QA coverage.
>
> ## Medical and regulatory boundaries
>
> - The 2022 manual is the base reference supplied by the user, not proof that no later operational rule exists.
> - Research/verify official Ministry of Health and Sports Bolivia publications and resolutions available as of the implementation date. Clearly distinguish official effective rules from announcements, campaigns, news releases and future plans.
> - Any 2027 changes previously announced must remain informational, inactive and dose-free unless an official operational publication with effective date is found and the user separately approves its inclusion.
> - Do not infer missing IPV/OPV doses from the ordinal labels.
> - Do not invent catch-up rules, product-specific maximum ages, or overdue thresholds.
> - No automated catch-up recommendations in Phase 3.
> - Rows lacking verified calculation rules must be `needs_review` and must not drive `due`/`overdue` calculations.
> - No “protected” percentage, diagnosis, prescription or official-verification claim.
> - Permit a dose record with unknown date, but flag it for review and do not use it to calculate subsequent intervals.
>
> ## Required Stage A2 deliverables
>
> 1. A corrected architecture plan based on the actual repository.
> 2. A complete source-to-data traceability matrix for every row of Table No. 3, including source page, exact vaccine entity, exact dose label, exact age text, exact interval text, considerations, verification state and whether calculation is permitted.
> 3. A list of discrepancies between the earlier Stage A proposal and the manual.
> 4. A regulatory verification table with official URL, issuing body, publication/effective date, exact point confirmed, what remains unknown and whether it changes the active schedule.
> 5. A proposed SQLite schema and migration plan that preserves Phase 2 data.
> 6. A deterministic status/date policy that does not invent windows or catch-up rules.
> 7. Screen/navigation plan, data privacy plan and comprehensive test plan.
> 8. A concise list of decisions still requiring the user's approval.
> 9. A recommended file placement and exact commands for Stage B, but do not execute them.
>
> ## Absolute restrictions
>
> - Do not create, edit, delete or migrate project files.
> - Do not install packages.
> - Do not run code generators that modify files.
> - Do not change Git state or create commits.
> - Do not start Stage B.
>
> Finish with a clear status: **Stage A2 complete — no files modified — awaiting user approval**. Do not ask the user to re-upload the manual; it is now in the project path specified above.
