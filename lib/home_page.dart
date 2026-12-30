import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as path;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nsd/nsd.dart';
import 'package:permission_handler/permission_handler.dart';

import 'providers/settings_provider.dart';
import 'services/discovery_service.dart';
import 'services/file_transfer_client.dart';
import 'services/file_transfer_server.dart';
import 'services/notification_service.dart';
import 'settings_page.dart';
import 'widgets/glass_container.dart';

/// Главный экран приложения для передачи файлов.
/// Управляет состоянием сервера, сканированием устройств и отправкой файлов.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  static const MethodChannel _folderChannel = MethodChannel('warp_send_second_attempt/folder');

  // Сервисы для обнаружения устройств и передачи файлов
  final DiscoveryService _discoveryService = DiscoveryService();
  final FileTransferServer _server = FileTransferServer();
  final FileTransferClient _client = FileTransferClient();
  String _deviceName = 'MyDevice';

  // Список найденных устройств через mDNS
  final List<Service> _discoveredDevices = [];
  // Флаг, запущен ли сервер
  bool _isServerRunning = false;
  // Порт, на котором работает сервер
  int? _serverPort;
  // Выбранное устройство для отправки файла
  Service? _selectedDevice;
  // Путь к последнему скачанному файлу
  String? _lastDownloadedFilePath;

  @override
  void initState() {
    super.initState();
    _server.onFileReceived = (fileName, filePath, fileSize) {
      if (!mounted) return;
      setState(() {
        _lastDownloadedFilePath = filePath;
      });
      _showMessage(
        'Получен файл "$fileName" (${fileSize.toString()} байт), сохранён в:\n$filePath',
      );
      final isNotificationsEnabled =  ref.read(settingsProvider).notificationsEnabled;
      if(isNotificationsEnabled){
        NotificationService().showFileReceived(fileName, filePath);
      }
      
    };
    _server.onError = (message) {
      if (!mounted) return;
      _showMessage(message);
    };
  }

  @override
  void dispose() {
    // Останавливаем все сервисы при уничтожении виджета
    _discoveryService.stopBroadcasting();
    _discoveryService.stopScanning();
    _server.stopServer();
    super.dispose();
  }

  Future<void> _requestPermissions() async {
    // Request permissions needed for the server
    final List<Permission> permissions = [
      Permission.storage,
      Permission.manageExternalStorage,
    ];
    
    final statuses = await permissions.request();
    
    debugPrint('Permission statuses: $statuses');
  }

  /// Запускает TCP-сервер и регистрирует устройство в mDNS сети.
  void _startServer() async {
    if (!_isServerRunning) {
      await _requestPermissions();
      
      try {
        _serverPort = await _server.startServer();
        
        // Получаем выбранную пользователем папку для сохранения
        final settings = ref.read(settingsProvider);
        if (settings.downloadFolder.isNotEmpty) {
          _server.setDownloadFolder(settings.downloadFolder);
        } else {
          _showMessage('Using temporary folder for file storage');
        }
        
        await _discoveryService.startBroadcasting(settings.deviceName, _serverPort!);
        setState(() {
          _isServerRunning = true;
        });
        _showMessage('Server started on port $_serverPort');
      } catch (e, st) {
        debugPrint('Ошибка запуска сервера: $e\n$st');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Не удалось запустить сервер: $e')),
          );
        }
        return;
      }
    }
  }

  /// Останавливает сервер и отменяет регистрацию в mDNS.
  void _stopServer() {
    _discoveryService.stopBroadcasting();
    _server.stopServer();
    setState(() {
      _isServerRunning = false;
      _serverPort = null;
    });
  }

  /// Открывает папку с последним скачанным файлом.
  Future<void> _openDownloadedFolder() async {
    if (_lastDownloadedFilePath == null) {
      _showMessage('Нет скачанных файлов');
      return;
    }

    final directoryPath = path.dirname(_lastDownloadedFilePath!);
    try {
      final bool success = await _folderChannel.invokeMethod<bool>(
            'openFolder',
            {'path': directoryPath},
          ) ??
          false;

      if (!success) {
        _showMessage('Не удалось открыть папку. Путь: $directoryPath');
      }
    } on PlatformException catch (e) {
      _showMessage('Ошибка при открытии папки: ${e.message}');
    }
  }

  /// Начинает сканирование сети на наличие других устройств.
  void _startScanning() {
    _discoveryService.startScanning((service) {
      setState(() {
        // Добавляем устройство, если его еще нет в списке
        if (!_discoveredDevices.any((s) => s.name == service.name)) {
          _discoveredDevices.add(service);
        }
      });
    });
  }

  /// Останавливает сканирование и очищает список устройств.
  void _stopScanning() {
    _discoveryService.stopScanning();
    setState(() {
      _discoveredDevices.clear();
    });
  }

  /// Выбирает устройство для отправки файла.
  void _selectDevice(Service device) {
    setState(() {
      _selectedDevice = device;
    });
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
    );
  }
  /// Извлекает чистый IPv4 адрес из найденного mDNS сервиса, игнорируя .local имена
  String? _getDeviceIp(Service service) {
    if (service.addresses != null && service.addresses!.isNotEmpty) {
      String? fallbackIpv4;
      for (var addr in service.addresses!) {
        // Ищем именно IPv4
        if (addr.type == InternetAddressType.IPv4) {
          final String ip = addr.address;

          if(ip.startsWith('198.18.')){
            continue;
          }
          if(ip.startsWith('192.168.') || ip.startsWith('10.') || ip.startsWith('172.')){
            return ip;
          }
          fallbackIpv4 = ip;
        }
      }
      // Если IPv4 вдруг нет, берем первый попавшийся адрес
      return fallbackIpv4 ?? service.addresses!.first.address;
    }
    // Фолбэк, если список адресов пуст (что редкость, но бывает)
    return service.host;
  }


  /// Открывает диалог выбора файла и отправляет его на выбранное устройство.
  void _sendFile() async {
    if (_selectedDevice == null) return;

    FilePickerResult? result = await FilePicker.platform.pickFiles();
    if (result != null) {
      String? filePath = result.files.single.path;
      if (filePath != null) {
        final fileName = path.basename(filePath);
        _showMessage('Отправка файла "$fileName"...');

        // ИСПОЛЬЗУЕМ ЧИСТЫЙ IP АДРЕС ВМЕСТО ИМЕНИ ХОСТА
        String targetIp = _getDeviceIp(_selectedDevice!) ?? '';
        
        if (targetIp.isEmpty) {
          _showMessage('Ошибка: Не удалось определить IP-адрес устройства.');
          return;
        }

        bool success = await _client.sendFile(
          targetIp, // Передаем IP (например, 192.168.1.5), а не android.local
          _selectedDevice!.port!,
          File(filePath),
        );
        
        if (success) {
          _showMessage('Файл "$fileName" успешно отправлен.');
        } else {
          _showMessage('Не удалось отправить файл "$fileName".');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<SettingsState>(settingsProvider, (previous, next) {
      if (_isServerRunning) {
        _server.setDownloadFolder(next.downloadFolder);
      }
    });

    final theme = Theme.of(context);
    final statusText = _isServerRunning ? 'Работает на порту $_serverPort' : 'Остановлен';

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text('Warp Send попытка 2', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            tooltip: 'Настройки',
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) =>  SettingsPage(isServerRunning: _isServerRunning,)));
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: theme.brightness == Brightness.dark
                ? const [Color(0xFF110F1F), Color(0xFF161326)]
                : const [Color(0xFFF4F5FF), Color(0xFFE8E6FF)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              GlassContainer(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Локальная передача файлов', style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(
                      'Отправляйте и получайте файлы в одной сети быстро и удобно.',
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.8)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Chip(
                          backgroundColor: theme.colorScheme.primary.withOpacity(0.15),
                          label: Text(_isServerRunning ? 'Сервер запущен' : 'Сервер остановлен', style: theme.textTheme.bodySmall),
                        ),
                        const SizedBox(width: 8),
                        Chip(
                          backgroundColor: theme.colorScheme.primary.withOpacity(0.15),
                          label: Text('Порт: ${_serverPort ?? '-'}', style: theme.textTheme.bodySmall),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassContainer(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Управление', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: 180,
                          child: ElevatedButton(
                            onPressed: _isServerRunning ? _stopServer : _startServer,
                            child: Text(_isServerRunning ? 'Остановить сервер' : 'Запустить сервер'),
                          ),
                        ),
                        SizedBox(
                          width: 180,
                          child: ElevatedButton(
                            onPressed: _startScanning,
                            child: const Text('Сканировать'),
                          ),
                        ),
                        SizedBox(
                          width: 180,
                          child: ElevatedButton(
                            onPressed: _stopScanning,
                            child: const Text('Остановить поиск'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassContainer(

                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Найденные устройства', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(statusText, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 12),
                    _discoveredDevices.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Text(
                              'Устройства не найдены. Нажмите «Сканировать», чтобы начать поиск.',
                              style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
                              textAlign: TextAlign.center,
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _discoveredDevices.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final device = _discoveredDevices[index];
                              final address = '${_getDeviceIp(device) ?? device.host}:${device.port}';
                              return InkWell(
                                onTap: () => _selectDevice(device),
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: _selectedDevice == device
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.onSurface.withOpacity(0.12),
                                    ),
                                    color: theme.cardColor,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(device.name ?? 'Unknown', style: theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
                                            const SizedBox(height: 4),
                                            Text(address, style: theme.textTheme.bodySmall),
                                          ],
                                        ),
                                      ),
                                      if (_selectedDevice == device)
                                        Icon(Icons.check_circle, color: theme.colorScheme.primary),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GlassContainer(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Действия', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _selectedDevice != null ? _sendFile : null,
                      child: const Text('Отправить файл выбранному устройству'),
                    ),
                    if (_lastDownloadedFilePath != null) ...[
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _openDownloadedFolder,
                        child: const Text('Открыть папку загрузки'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}