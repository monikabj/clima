import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'api_client.dart';
import 'models.dart';

enum ViewState { empty, loading, data, error }

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  assert(dotenv.env['OWM_API_KEY'] != null && dotenv.env['OWM_API_KEY']!.isNotEmpty,
    'OWM_API_KEY no cargada');
debugPrint('OWM key length: ${dotenv.env['OWM_API_KEY']?.length}');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clima Seguro',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
      ),
      home: const WeatherPage(),
    );
  }
}

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  final _controller = TextEditingController(text: 'Querétaro,MX');
  final _formKey = GlobalKey<FormState>();
  final _api = WeatherApi();

  ViewState _state = ViewState.empty;
  String? _error;
  Weather? _weather;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _sanitizeCity(String input) {
    final trimmed = input.trim();
    final collapsed = trimmed.replaceAll(RegExp(r'\s+'), ' ');
    // Remueve caracteres de control y etiquetas simples
    final noCtl = collapsed.replaceAll(RegExp(r'[\u0000-\u001F\u007F]'), '');
    final noTags = noCtl.replaceAll(RegExp(r'<[^>]*>'), '');
    return noTags;
  }

  String? _validateCity(String? value) {
    final v = _sanitizeCity(value ?? '');
    if (v.isEmpty) return 'Ingresa una ciudad (ej. Querétaro o Querétaro,MX)';
    if (v.length > 48) return 'El nombre es demasiado largo';
    // Acepta letras (con acentos), espacios y opcional ",PA" o ",MX" etc.
    final re = RegExp(r'^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ\s]+(?:,[A-Za-z]{2})?$');
    if (!re.hasMatch(v)) {
      return 'Formato inválido. Usa letras y opcional ",PAÍS" (ej. MX)';
    }
    return null;
  }

  Future<void> _search() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _state = ViewState.loading;
      _error = null;
      _weather = null;
    });

    final city = _sanitizeCity(_controller.text);
    try {
      final w = await _api.fetchWeather(city);
      setState(() {
        _state = ViewState.data;
        _weather = w;
      });
    } catch (e) {
      setState(() {
        _state = ViewState.error;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Clima (OpenWeatherMap)'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Form(
                key: _formKey,
                child: TextFormField(
                  controller: _controller,
                  decoration: InputDecoration(
                    labelText: 'Ciudad',
                    hintText: 'Ej. Querétaro o Querétaro,MX',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: () {
                        _controller.clear();
                        setState(() => _state = ViewState.empty);
                      },
                      icon: const Icon(Icons.clear),
                    ),
                  ),
                  textInputAction: TextInputAction.search,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ\s,]")),
                  ],
                  validator: _validateCity,
                  onFieldSubmitted: (_) => _search(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _search,
                icon: const Icon(Icons.search),
                label: const Text('Consultar clima'),
              ),
              const SizedBox(height: 24),
              Expanded(child: _buildState()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildState() {
    switch (_state) {
      case ViewState.empty:
        return const Center(
          child: Text('Ingresa una ciudad para consultar el clima.'),
        );
      case ViewState.loading:
        return const Center(child: CircularProgressIndicator());
      case ViewState.error:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline),
              const SizedBox(height: 8),
              Text(_error ?? 'Ocurrió un error'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _search,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        );
      case ViewState.data:
        final w = _weather!;
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${w.city}, ${w.country}', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(w.description[0].toUpperCase() + w.description.substring(1)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text('${w.temp.toStringAsFixed(1)} °C', style: Theme.of(context).textTheme.displaySmall),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Sensación: ${w.feelsLike.toStringAsFixed(1)} °C'),
                        Text('Viento: ${w.wind.toStringAsFixed(1)} m/s'),
                      ],
                    ),
                  ],
                ),
                const Spacer(),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Text(
                    'Fuente: OpenWeatherMap',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ],
            ),
          ),
        );
    }
  }
}
