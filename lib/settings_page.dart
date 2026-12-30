import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'widgets/glass_container.dart';
import 'providers/settings_provider.dart';

// -------------------------------------------------------------
// SettingsPage – теперь Stateful, чтобы контролировать TextField
// -------------------------------------------------------------
class SettingsPage extends ConsumerStatefulWidget {
  final bool isServerRunning;
  const SettingsPage({super.key, required this.isServerRunning});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late final TextEditingController _deviceNameController;

  @override
  void initState() {
    super.initState();
    // Инициализируем контроллер текущим именем устройства
    final initialName = ref.read(settingsProvider).deviceName;
    _deviceNameController = TextEditingController(text: initialName);
  }

  @override
  void dispose() {
    _deviceNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final theme = Theme.of(context);
    final primaryTextColor = theme.textTheme.bodyLarge?.color ?? Colors.black;
    final secondaryTextColor =
        theme.textTheme.bodyMedium?.color?.withOpacity(0.8) ?? Colors.black54;
    final iconColor =
        theme.iconTheme.color ??
        (theme.brightness == Brightness.dark ? Colors.white : Colors.black87);

    // Синхронизация контроллера, если состояние изменилось извне
    if (_deviceNameController.text != settings.deviceName) {
      _deviceNameController.text = settings.deviceName;
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Настройки',
          style: GoogleFonts.inter(color: primaryTextColor),
        ),
        leading: BackButton(color: iconColor),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: Theme.of(context).brightness == Brightness.dark
                ? const [Color(0xFF1E1E1E), Color(0xFF121212)]
                : const [Color(0xFFF4F5FF), Color(0xFFE8E6FF)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Темная тема
              GlassContainer(
                child: SwitchListTile.adaptive(
                  title: Text(
                    'Темная тема',
                    style: GoogleFonts.inter(color: primaryTextColor),
                  ),
                  value: settings.isDarkMode,
                  onChanged: (v) => notifier.toggleTheme(v),
                ),
              ),
              const SizedBox(height: 12),

              // Размер шрифта
              GlassContainer(
                child: ListTile(
                  title: Text(
                    'Размер шрифта',
                    style: GoogleFonts.inter(color: primaryTextColor),
                  ),
                  subtitle: Slider(
                    min: 12,
                    max: 24,
                    divisions: 6,
                    label: '${settings.fontSize.toInt()} pt',
                    value: settings.fontSize,
                    onChanged: (v) => notifier.updateFontSize(v),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Язык
              GlassContainer(
                child: ListTile(
                  title: Text(
                    'Язык',
                    style: GoogleFonts.inter(color: primaryTextColor),
                  ),
                  trailing: DropdownButton<Locale>(
                    
                    
                    value: settings.locale,
                    items: const [
                        DropdownMenuItem(
                        value: Locale('ru'),
                        child: Text('Русский'),
                      ),
                      DropdownMenuItem(
                        enabled: false,
                        value: Locale('en'),
                        child: Text('English'),
                      ),

                    ],
                    onChanged: (Locale? locale) {
                      if (locale != null) notifier.updateLocale(locale);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Уведомления
              GlassContainer(
                child: SwitchListTile.adaptive(
                  title: Text(
                    'Уведомления',
                    style: GoogleFonts.inter(color: primaryTextColor),
                  ),
                  value: settings.notificationsEnabled,
                  onChanged: (v) => notifier.toggleNotifications(v),
                ),
              ),
              const SizedBox(height: 24),

              // Имя устройства
              GlassContainer(
                child: ListTile(
                  title: Text(
                    'Имя устройства',
                    style: GoogleFonts.inter(color: primaryTextColor),
                  ),
                  subtitle: TextField(
                    enabled: !widget.isServerRunning,
                    controller: _deviceNameController,
                    style: TextStyle(
                        color: widget.isServerRunning ? secondaryTextColor : primaryTextColor,
                      ),
                    decoration: InputDecoration(
                      hintText: 'Введите имя устройства',
                      hintStyle: TextStyle(color: secondaryTextColor),
                      border: InputBorder.none,
                    ),
                    onChanged: (value) => notifier.setDeviceName(value),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Папка загрузки
              GlassContainer(
                child: ListTile(
                  title: Text(
                    'Папка для загрузки',
                    style: GoogleFonts.inter(color: primaryTextColor),
                  ),
                  subtitle: Text(
                    settings.downloadFolder.isEmpty
                        ? 'Не выбрана'
                        : settings.downloadFolder,
                    style: TextStyle(color: secondaryTextColor),
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.folder_open, color: iconColor),
                    onPressed: () async {
                      final path = await FilePicker.platform.getDirectoryPath();
                      if (path != null) notifier.setDownloadFolder(path);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // О приложении
              Center(
                child: ElevatedButton.icon(
                  onPressed: () => _showAbout(context),
                  icon: const Icon(Icons.info_outline),
                  label: const Text('О приложении'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------
  // Модальное окно «О приложении»
  // -------------------------------------------------------------
  void _showAbout(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => GlassContainer(
        borderRadius: BorderRadius.circular(20),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text(
              'Warp Send',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text('Версия 0.0.2'),
            SizedBox(height: 8),
            Text('© 2026 Andrey Manturov'),
          ],
        ),
      ),
    );
  }
}
