import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'dart:async';

/// Сервер для приема файлов по TCP.
/// Прослушивает входящие соединения, читает метаданные и сохраняет файлы.
class FileTransferServer {
  ServerSocket? _serverSocket;
  // Путь к папке, выбранной пользователем; если null — используем временную директорию
  String? _downloadFolder;

  /// Колбэк, который вызывается при успешном приёме файла.
  void Function(String fileName, String filePath, int fileSize)? onFileReceived;

  /// Колбэк при ошибке сервера или обработки входящего файла.
  void Function(String message)? onError;

  /// Запускает TCP-сервер на случайном порту и начинает прослушивание.
  /// Возвращает порт сервера.
  Future<int> startServer() async {
    // Привязываемся ко всем интерфейсам IPv4
    _serverSocket = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    int port = _serverSocket!.port;
    print('Сервер запущен на порту: $port');

    _serverSocket!.listen((Socket client) {
      _handleConnection(client);
    });

    return port; // Возвращаем порт, чтобы передать его в DiscoveryService
  }

  /// Обрабатывает входящее соединение от клиента.
  /// Читает метаданные (имя файла, размер), затем сохраняет файл.
  /// Устанавливает путь к папке для сохранения файлов.
  void setDownloadFolder(String path) {
    _downloadFolder = path;
  }

  void _handleConnection(Socket client) async {
    print('Подключение от: ${client.remoteAddress.address}');
    print('Выбранная папка: $_downloadFolder');

    // Выбираем директорию для сохранения файлов: пользовательская или временная
    Directory targetDir;
    if (_downloadFolder != null && _downloadFolder!.isNotEmpty) {
      print('Используем пользовательскую папку: $_downloadFolder');
      targetDir = Directory(_downloadFolder!);
      try {
        if (!await targetDir.exists()) {
          await targetDir.create(recursive: true);
          print('Папка создана: ${targetDir.path}');
        }
      } catch (e) {
        print('Ошибка при проверке/создании папки: $e');
        onError?.call('Ошибка доступа к папке: $e');
        client.close();
        return;
      }
    } else {
      targetDir = await getTemporaryDirectory();
      print('Используем временную папку: ${targetDir.path}');
    }

    // Накопители для метаданных и файла
    List<int> metadataBytes = [];
    bool metadataRead = false; // Флаг, прочитаны ли метаданные
    String? fileName;
    int? fileSize;
    File? saveFile;
    IOSink? sink; // Поток для записи файла

    StreamSubscription? subscription;

    // Слушаем данные от клиента
    subscription = client.listen(
      (List<int> data) {
        try {
          if (!metadataRead) {
            // Ищем символ \n, разделяющий метаданные и файл
            int newlineIndex = data.indexOf(10); // ASCII код \n
            if (newlineIndex != -1) {
              // Метаданные прочитаны
              metadataBytes.addAll(data.sublist(0, newlineIndex));
              metadataRead = true;
              // Декодируем метаданные из UTF-8
              String metadataJson = utf8.decode(metadataBytes);
              try {
                // Парсим JSON с именем файла и размером
                Map<String, dynamic> metadata = json.decode(metadataJson);
                fileName = metadata['name'];
                fileSize = metadata['size'];
                // Создаем файл с оригинальным именем
                final filePath = '${targetDir.path}/$fileName';
                print('Путь для сохранения: $filePath');
                saveFile = File(filePath);
                sink = saveFile!.openWrite();
                print('Ожидаем файл: $fileName, размер: $fileSize');
              } catch (e, st) {
                print('Ошибка парсинга метаданных или создания файла: $e');
                print('Stack: $st');
                onError?.call(
                  'Ошибка парсинга метаданных или создания файла: $e',
                );
                client.close();
                return;
              }
              // Если после \n есть данные, это начало файла
              if (newlineIndex + 1 < data.length) {
                sink!.add(data.sublist(newlineIndex + 1));
              }
            } else {
              // Продолжаем накапливать метаданные
              metadataBytes.addAll(data);
            }
          } else {
            // Записываем данные файла
            sink!.add(data);
          }
        } catch (e, st) {
          print('Ошибка обработки входящих данных: $e\n$st');
          onError?.call('Ошибка обработки входящих данных: $e');
          client.close();
          subscription?.cancel();
        }
      },
      onDone: () async {
        final currentSaveFile = saveFile;
        if (currentSaveFile != null) {
          final savedPath = currentSaveFile.path;

          print('Файл успешно принят и сохранен: $savedPath');
          onFileReceived?.call(fileName ?? 'unknown', savedPath, fileSize ?? 0);
        } else {
          print('Файл успешно принят, но путь сохранения неизвестен.');
        }
        await sink?.close();
        client.close();
        subscription?.cancel();
      },
      onError: (error) {
        print('Ошибка при приеме файла: $error');
        onError?.call('Ошибка при приеме файла: $error');
        sink?.close();
        client.close();
        subscription?.cancel();
      },
    );
  }

  void stopServer() {
    _serverSocket?.close();
  }
}
