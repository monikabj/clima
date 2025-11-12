# Lab 1 · Integración segura de una API REST (Flutter)

> **Objetivo:** consumir clima (OpenWeatherMap) **con manejo de secretos** y presentar UI con estados (cargando/error/vacío), validación de entrada, timeouts, _retry_ exponencial y **cache defensiva**. Incluye Postman y guía para evidencias.

## Stack
- Flutter (Material 3)
- `http` para peticiones HTTPS (GET)
- `flutter_dotenv` para leer `.env` (API key) **sin commitear**
- OpenWeatherMap (endpoint `/data/2.5/weather`)
- Buenas prácticas OWASP: no exponer secretos, sanitizar entrada/salida, mensajes de error seguros, timeouts, validación.

---

## 1) Preparación del entorno

1. **Crear proyecto (opcional si usas esta carpeta):**
   ```bash
   flutter create weather_secure
   cd weather_secure
   ```

2. **Dependencias:**
   ```bash
   flutter pub add http flutter_dotenv
   ```

3. **Clonar/copiar este starter y renombrar `.env.example` → `.env`:**
   ```bash
   cp .env.example .env
   # Edita y pega tu API key real
   ```

4. **Llena `.env` (no se commitea):**
   ```env
   OWM_API_KEY=TU_API_KEY_AQUI
   ```

> ✅ Revisa `.gitignore`: incluye `.env` para evitar subirlo al repo.


> **Nota:** Para que `flutter_dotenv` funcione en Flutter, `.env` debe estar listado como **asset** en `pubspec.yaml`:
>
> ```yaml
> flutter:
>   uses-material-design: true
>   assets:
>     - .env
> ```
>
> Esto **incluye** `.env` dentro del APK/IPA (no es ideal para producción). Para este **laboratorio educativo** es suficiente. En producción considera alternativas como **ENVied** o mover la clave al backend.

---

## 2) Ejecución

```bash
flutter pub get
flutter run -d emulator-5554   # emulador Android, ej.
# o conecta tu dispositivo físico (activar depuración USB)
```

La app carga **pantalla vacía**, validas ciudad (ej. `Querétaro,MX`), está el botón **Consultar** y verás los estados:
- **Loading**: indicador circular.
- **Error**: mensaje y botón **Reintentar** (maneja 401/404/429/5xx/timeout).
- **Data**: tarjeta con ciudad, país, descripción, temperatura, sensación y viento.

---

## 3) Seguridad y buenas prácticas (OWASP Cheat Sheet)

- **Secretos en `.env`**, jamás en código ni logs. No subas `.env` al repo.
- **HTTPS**: OpenWeatherMap usa TLS por defecto (`https://api.openweathermap.org`).
- **Timeouts**: `8s` por request para evitar bloqueos.
- **Retry exponencial**: reintentos limitados ante `429` (respeta `Retry-After`) y `5xx`/timeouts.
- **Cache defensiva**: TTL 2 min para reducir llamadas y tolerar fallos intermitentes.
- **Validación + Sanitización**:
  - Entrada: formato `Ciudad` o `Ciudad,PA` (p. ej., `MX`). Se limpia texto (espacios, etiquetas).
  - Salida: no renderizamos HTML crudo; solo texto plano.
- **Errores seguros**: mensajes amigables sin filtrar secrets (p. ej., “No autorizado. Verifica tu API key”).

---

## 4) Postman (o cURL) para probar el endpoint

**GET** `https://api.openweathermap.org/data/2.5/weather`

**Query params:**
- `q`: `Querétaro,MX`
- `appid`: `{{OWM_API_KEY}}`
- `units`: `metric`
- `lang`: `es`

**cURL de ejemplo:**

```bash
curl -G https://api.openweathermap.org/data/2.5/weather   --data-urlencode "q=Querétaro,MX"   --data-urlencode "appid=$OWM_API_KEY"   --data-urlencode "units=metric"   --data-urlencode "lang=es"
```

En Postman, crea una variable de entorno `OWM_API_KEY` y úsala en los params.

---

## 5) Evidencias (emulador y dispositivo)

1. **Emulador Android Studio:**
   - AVD Manager → Pixel (API 34 recomendado) → `Run`.
   - En la app ingresa `Querétaro,MX` → **Consultar clima**.
2. **Dispositivo físico:**
   - Activa **Opciones de desarrollador** → **Depuración USB**.
   - Conecta por USB → `flutter devices` → `flutter run -d <ID>`.
3. **Video corto (screen recording):**
   - Android Studio: `Logcat`/`Device Manager` → **Screen record**.
   - O **AZ Screen Recorder** en el teléfono.
   - Muestra: estado vacío → loading → datos, y un caso de **error** (por ejemplo, `q=ZZZ` o apagar Internet para ver timeout).
4. **Repositorio:**
   - `git init && git add . && git commit -m "lab1 weather secure"`
   - Crear repo en tu GitHub → `git remote add origin ... && git push -u origin main`

> **No subas** el archivo `.env`. Incluye **`.env.example`** con instrucciones.

---

## 6) Estructura principal

```
lib/
  main.dart           # UI + validación + estados
  api_client.dart     # Cliente HTTP, retry/backoff, errores
  models.dart         # Modelo Weather (fromJson)
  cache.dart          # Cache en memoria (TTL 2 min)
.env.example
.gitignore
pubspec.yaml
README.md
```

---

## 7) Alternativa NewsAPI (bonus)
La misma arquitectura aplica cambiando el endpoint a NewsAPI (`/v2/top-headlines` con `apiKey` en `.env`), validando país/categoría y mostrando lista (vacío/error/cargando).

---

## 8) Troubleshooting
- **401**: API key inválida o faltante (ver `.env` y `dotenv.load()` en `main()`).
- **404**: ciudad mal escrita (respeta formato y usa `,PA` si aplica).
- **429**: excediste el rate limit; espera o eleva plan. El cliente reintenta con backoff.
- **CERT/HTTPS**: no uses `http://` ni deshabilites validación TLS.
- **Android release**: define `internet permission` (viene por defecto).

---

## Licencia
MIT – Úsalo libremente para fines educativos.
