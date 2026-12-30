import 'dart:io';
import 'dart:convert';
import 'package:path/path.dart' as path;

/// Клиент для отправки файлов по TCP.
/// Подключается к серверу, отправляет метаданные и файл.
class FileTransferClient {
  /// Отправка файла по IP и порту (полученным из DiscoveryService)
  Future<bool> sendFile(
    String targetIp,
    int targetPort,
    File fileToTransfer,
  ) async {
    Socket? socket;
    try {
      print('Попытка определения адреса для: ${targetIp}');

      InternetAddress? targetAddress = InternetAddress.tryParse(targetIp);

      if (targetAddress == null){
        print('Строка е является прямым IP, пробуем разрешить хост: $targetIp');
        final addresses = await InternetAddress.lookup(targetIp);
        if(addresses.isEmpty){
          throw SocketException('Не удалось разрешить хост $targetIp');
        }
        targetAddress = addresses.firstWhere(
          (addr) => addr.type == InternetAddressType.IPv4,
          orElse: () => addresses.first,
        );
      }
      print('Итоговый адрес для подключения: ${targetAddress.address}');
      // print('Попытка определения адреса для: $targetIp');
      // final addresses = await InternetAddress.lookup(targetIp);
      // if (addresses.isEmpty) {
      //   throw SocketException('Не удалось разрешить хост $targetIp');
      // }
      // final InternetAddress targetAddress = addresses.firstWhere(
      //   (addr) => addr.type == InternetAddressType.IPv4,
      //   orElse: () => addresses.first,
      // );
      // print('Найден адрес: ${targetAddress.address}');
      socket = await Socket.connect(targetAddress, targetPort);
      print('Подключено к ${targetAddress.address}:$targetPort');

      // Получаем имя файла и размер
      String fileName = path.basename(fileToTransfer.path);
      int totalBytes = await fileToTransfer.length();

      // Отправляем метаданные в формате JSON + \n
      Map<String, dynamic> metadata = {'name': fileName, 'size': totalBytes};
      String metadataJson = '${json.encode(metadata)}\n';
      socket.add(utf8.encode(metadataJson));
      await socket.flush();

      // Читаем файл потоком и отправляем
      int bytesSent = 0;
      Stream<List<int>> fileStream = fileToTransfer.openRead();

      await for (var chunk in fileStream) {
        socket.add(chunk);
        bytesSent += chunk.length;
        // Здесь можно обновлять UI (прогресс: bytesSent / totalBytes)
        print(
          'Отправлено: ${(bytesSent / totalBytes * 100).toStringAsFixed(1)}%',
        );
      }

      await socket.flush();
      print('Файл успешно отправлен!');
      return true;
    } catch (e) {
      print('Ошибка при отправке файла: $e');
      return false;
    } finally {
      socket?.close();
    }
  }
}
