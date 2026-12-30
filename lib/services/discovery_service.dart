import 'package:nsd/nsd.dart';
import 'dart:io';
/// Сервис для обнаружения устройств в локальной сети с помощью mDNS.
/// Позволяет регистрировать свое устройство и искать другие.
class DiscoveryService {
  // Тип сервиса для mDNS (должен совпадать у всех устройств)
  final String serviceType = '_myfileshare._tcp';
  // Регистрация текущего устройства
  Registration? _registration;
  // Объект для сканирования сети
  Discovery? _discovery;

  /// Регистрирует устройство в mDNS сети, делая его видимым для других.
  /// deviceName - имя устройства, port - порт TCP-сервера.
  Future<void> startBroadcasting(String deviceName, int port) async {
    try {
      _registration = await register(
        Service(
          name: deviceName,
          type: serviceType,
          port: port, // Порт, на котором работает TCP-сервер
        ),
      );
      print('Устройство $deviceName видимо в сети на порту $port');
    } catch (e) {
      print('Ошибка при регистрации mDNS: $e');
    }
  }

  /// Отменяет регистрацию устройства.
  void stopBroadcasting() {
    if (_registration != null) unregister(_registration!);
  }

  /// Начинает сканирование сети на наличие других устройств.
  /// onDeviceFound - callback, вызываемый при обнаружении нового устройства.
  Future<void> startScanning(Function(Service) onDeviceFound) async {
    try {
      _discovery = await startDiscovery(serviceType);
      // Добавляем слушатель изменений в списке сервисов
      _discovery!.addListener(() {
        for (var service in _discovery!.services) {
          // Вызываем callback для каждого найденного сервиса
          onDeviceFound(service);
        }
      });
    } catch (e) {
      print('Ошибка при поиске mDNS: $e');
    }
  }
  String? getIpFromService(Service service){
    if(service.addresses != null && service.addresses!.isNotEmpty){

      final ipv4Address = service.addresses!.cast<InternetAddress?>().firstWhere(
        (addr) => addr?.type == InternetAddressType.IPv4,
        orElse: () => null,
      );
      return ipv4Address?.address ?? service.addresses!.first.address;
    }
    return service.host;
  }





  /// Останавливает сканирование.
  void stopScanning() {
    if (_discovery != null) stopDiscovery(_discovery!);
  }

}